import Foundation
import UIKit
import Vision

/// Identifies fish species from a photo using:
/// 1. Optional Free Google Gemini Vision API (`gemini-2.5-flash`) if the user adds their free AI Studio key.
/// 2. Always-free, 100% offline Apple Vision (`VNClassifyImageRequest`) + color & water-habitat scoring
///    matched against the 28-species `USFishSpeciesGuide`.
actor FishIdentifierService {
    static let geminiKeyStorage = "usfishmap.optional.geminiApiKey"

    func identifyFish(
        image: UIImage,
        isSaltwater: Bool,
        waterName: String
    ) async -> FishIDResult {
        let apiKey = UserDefaults.standard.string(forKey: Self.geminiKeyStorage)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        if !apiKey.isEmpty,
           let aiResult = await identifyWithGemini(
            image: image,
            apiKey: apiKey,
            isSaltwater: isSaltwater,
            waterName: waterName
           ) {
            return aiResult
        }

        return await identifyOfflineWithAppleVision(image: image, isSaltwater: isSaltwater)
    }

    // MARK: - Mode 1: On-Device Apple Vision (100% Free & Works Offline on the Water)

    private func identifyOfflineWithAppleVision(image: UIImage, isSaltwater: Bool) async -> FishIDResult {
        guard let cgImage = image.cgImage else {
            return FishIDResult(
                candidates: defaultCandidates(isSaltwater: isSaltwater),
                aiSummary: "Could not read image pixels. Pick the matching species below.",
                safetyNote: nil,
                methodLabel: "On-Device Guide"
            )
        }

        let visionLabels = runAppleVisionClassify(cgImage: cgImage)
        let colorKeywords = sampleDominantColors(cgImage: cgImage)

        var scored: [(species: FishSpeciesInfo, score: Double, reason: String)] = []

        for species in USFishSpeciesGuide.all {
            var score: Double = 10.0
            var reasons: [String] = []

            // Habitat match bonus
            if isSaltwater && (species.habitat == .saltwater || species.habitat == .both) {
                score += 22.0
                reasons.append("Saltwater habitat")
            } else if !isSaltwater && (species.habitat == .freshwater || species.habitat == .both) {
                score += 22.0
                reasons.append("Freshwater habitat")
            }

            // Direct Vision label match
            for obs in visionLabels {
                let id = obs.identifier.lowercased()
                for kw in species.matchKeywords where id.contains(kw) {
                    score += Double(obs.confidence) * 85.0
                    reasons.append("Vision saw '\(obs.identifier.replacingOccurrences(of: "_", with: " "))'")
                }
            }

            // Color palette cue bonus
            for colorKw in colorKeywords {
                if species.matchKeywords.contains(colorKw) {
                    score += 12.0
                    reasons.append("\(colorKw.capitalized) coloration")
                }
            }

            let reasonText = reasons.isEmpty
                ? species.keyMarkings
                : Array(Set(reasons)).prefix(2).joined(separator: " • ")
            scored.append((species, score, reasonText))
        }

        let top = scored.sorted { $0.score > $1.score }.prefix(4)
        let maxScore = max(1.0, top.first?.score ?? 1.0)

        let candidates: [FishIDCandidate] = top.enumerated().map { idx, item in
            let normalized = Int(min(94, max(35, (item.score / maxScore) * 86.0 - Double(idx * 6))).rounded())
            return FishIDCandidate(
                species: item.species,
                confidencePercent: normalized,
                reason: item.reason
            )
        }

        let detectedFishLabel = visionLabels.first(where: {
            let id = $0.identifier.lowercased()
            return id.contains("fish") || id.contains("bass") || id.contains("trout") || id.contains("salmon") || id.contains("shark") || id.contains("perch") || id.contains("catfish")
        })?.identifier.replacingOccurrences(of: "_", with: " ")

        let summary: String
        if let label = detectedFishLabel {
            summary = "On-device Apple Vision detected '\(label)'. Compare key markings below to confirm exact species (or add a free Gemini API key for expert AI Vision ID)."
        } else {
            summary = "Offline match ranked by color & \(isSaltwater ? "saltwater" : "freshwater") habitat. Verify markings below or add a free Gemini API key for exact AI photo ID."
        }

        return FishIDResult(
            candidates: candidates,
            aiSummary: summary,
            safetyNote: candidates.first?.species.safetyTip,
            methodLabel: "Apple Vision (Offline Free)"
        )
    }

    private func runAppleVisionClassify(cgImage: CGImage) -> [VNClassificationObservation] {
        let request = VNClassifyImageRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        do {
            try handler.perform([request])
            return (request.results ?? [])
                .filter { $0.confidence >= 0.08 }
                .prefix(15)
                .map { $0 }
        } catch {
            return []
        }
    }

    /// Samples center region of the photo to extract broad fish coloration hints (red, gold, green, silver, brown, blue).
    private func sampleDominantColors(cgImage: CGImage) -> [String] {
        let size = 24
        var raw = [UInt8](repeating: 0, count: size * size * 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: &raw,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: size * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return [] }

        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: size, height: size))

        var rSum = 0.0, gSum = 0.0, bSum = 0.0, count = 0.0
        for y in 6..<18 {
            for x in 4..<20 {
                let offset = (y * size + x) * 4
                rSum += Double(raw[offset])
                gSum += Double(raw[offset + 1])
                bSum += Double(raw[offset + 2])
                count += 1
            }
        }
        guard count > 0 else { return [] }
        let r = rSum / count / 255.0
        let g = gSum / count / 255.0
        let b = bSum / count / 255.0

        var tags: [String] = []
        let spread = max(r, g, b) - min(r, g, b)
        if spread < 0.09 {
            tags.append("silver")
        }
        if r > g + 0.12 && r > b + 0.12 {
            tags.append("red")
            tags.append("pink")
        }
        if r > 0.55 && g > 0.45 && b < 0.35 {
            tags.append("gold")
            tags.append("yellow")
        }
        if g > r + 0.05 && g > b + 0.05 {
            tags.append("green")
        }
        if b > r + 0.08 && b > g + 0.05 {
            tags.append("blue")
        }
        if r > 0.35 && g > 0.25 && b < 0.25 && r > g {
            tags.append("brown")
            tags.append("bronze")
        }
        return tags
    }

    private func defaultCandidates(isSaltwater: Bool) -> [FishIDCandidate] {
        USFishSpeciesGuide.all
            .filter { isSaltwater ? ($0.habitat != .freshwater) : ($0.habitat != .saltwater) }
            .prefix(4)
            .map { FishIDCandidate(species: $0, confidencePercent: 50, reason: $0.keyMarkings) }
    }

    // MARK: - Mode 2: Optional Free Google Gemini Vision API (Expert Species ID)

    private func identifyWithGemini(
        image: UIImage,
        apiKey: String,
        isSaltwater: Bool,
        waterName: String
    ) async -> FishIDResult? {
        guard let resized = resizeForUpload(image: image, maxDimension: 1024),
              let jpegData = resized.jpegData(compressionQuality: 0.78) else { return nil }
        let base64 = jpegData.base64EncodedString()

        let urlString = "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=\(apiKey)"
        guard let url = URL(string: urlString) else { return nil }

        let prompt = """
        You are an expert US fisheries biologist. Identify the fish in this photo caught near "\(waterName)" (\(isSaltwater ? "saltwater/coastal" : "freshwater/lake")).
        Return ONLY valid JSON (no markdown fences) with this exact schema:
        {
          "primaryName": "Common US Fish Name",
          "scientificName": "Latin name",
          "confidencePercent": 92,
          "markingsObserved": "Short sentence describing the exact markings visible in the photo",
          "safetyNote": "Handling/spine/teeth/regulation tip",
          "alternatives": ["Second possible species", "Third possible species"]
        }
        """

        let body: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        ["text": prompt],
                        ["inline_data": ["mime_type": "image/jpeg", "data": base64]]
                    ]
                ]
            ]
        ]

        guard let bodyData = try? JSONSerialization.data(withJSONObject: body) else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 18
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = bodyData

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return nil }
            let envelope = try JSONDecoder().decode(GeminiEnvelope.self, from: data)
            guard var text = envelope.candidates?.first?.content?.parts?.first?.text else { return nil }

            // Strip any accidental ```json fences
            text = text
                .replacingOccurrences(of: "```json", with: "")
                .replacingOccurrences(of: "```", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)

            guard let jsonData = text.data(using: .utf8),
                  let parsed = try? JSONDecoder().decode(GeminiFishPayload.self, from: jsonData) else { return nil }

            var candidates: [FishIDCandidate] = []
            let matchedPrimary = USFishSpeciesGuide.findByName(parsed.primaryName) ?? FishSpeciesInfo(
                id: parsed.primaryName.lowercased().replacingOccurrences(of: " ", with: "-"),
                commonName: parsed.primaryName,
                scientificName: parsed.scientificName ?? "",
                habitat: isSaltwater ? .saltwater : .freshwater,
                keyMarkings: parsed.markingsObserved,
                typicalLengthInches: "Varies",
                safetyTip: parsed.safetyNote,
                weightShapeFactor: 2100,
                matchKeywords: []
            )
            candidates.append(
                FishIDCandidate(
                    species: matchedPrimary,
                    confidencePercent: max(10, min(99, parsed.confidencePercent)),
                    reason: parsed.markingsObserved
                )
            )

            for altName in (parsed.alternatives ?? []).prefix(2) {
                if let known = USFishSpeciesGuide.findByName(altName),
                   known.id != matchedPrimary.id {
                    candidates.append(
                        FishIDCandidate(
                            species: known,
                            confidencePercent: max(15, parsed.confidencePercent - 35),
                            reason: known.keyMarkings
                        )
                    )
                }
            }

            return FishIDResult(
                candidates: candidates,
                aiSummary: parsed.markingsObserved,
                safetyNote: parsed.safetyNote ?? matchedPrimary.safetyTip,
                methodLabel: "Gemini AI Vision"
            )
        } catch {
            return nil
        }
    }

    private func resizeForUpload(image: UIImage, maxDimension: CGFloat) -> UIImage? {
        let size = image.size
        let longest = max(size.width, size.height)
        guard longest > maxDimension else { return image }
        let scale = maxDimension / longest
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        UIGraphicsBeginImageContextWithOptions(newSize, true, 1.0)
        image.draw(in: CGRect(origin: .zero, size: newSize))
        let result = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return result
    }
}

enum CatchPhotoStore {
    private static var folderURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let dir = docs.appendingPathComponent("CatchPhotos", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static func save(_ image: UIImage) -> String? {
        let filename = "\(UUID().uuidString).jpg"
        let url = folderURL.appendingPathComponent(filename)
        guard let data = image.jpegData(compressionQuality: 0.72) else { return nil }
        do {
            try data.write(to: url)
            return filename
        } catch {
            return nil
        }
    }

    static func load(filename: String?) -> UIImage? {
        guard let filename else { return nil }
        let url = folderURL.appendingPathComponent(filename)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }
}

private struct GeminiEnvelope: Decodable {
    let candidates: [GeminiCandidate]?
}

private struct GeminiCandidate: Decodable {
    let content: GeminiContent?
}

private struct GeminiContent: Decodable {
    let parts: [GeminiPart]?
}

private struct GeminiPart: Decodable {
    let text: String?
}

private struct GeminiFishPayload: Decodable {
    let primaryName: String
    let scientificName: String?
    let confidencePercent: Int
    let markingsObserved: String
    let safetyNote: String?
    let alternatives: [String]?
}
