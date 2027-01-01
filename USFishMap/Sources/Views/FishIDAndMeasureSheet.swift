import SwiftUI

struct FishIDAndMeasureSheet: View {
    @ObservedObject var state: FishingAppState
    @Environment(\.dismiss) private var dismiss

    private let identifier = FishIdentifierService()

    @State private var capturedImage: UIImage? = nil
    @State private var idResult: FishIDResult? = nil
    @State private var selectedSpecies: FishSpeciesInfo? = nil
    @State private var isIdentifying: Bool = false

    @State private var measuredInches: Double? = nil
    @State private var catchNotes: String = ""

    @State private var showCameraPicker: Bool = false
    @State private var showPhotoLibrary: Bool = false
    @State private var showARMeasure: Bool = false
    @State private var showPhotoMeasure: Bool = false
    @State private var showAllSpeciesPicker: Bool = false
    @State private var savedConfirmation: Bool = false

    @State private var geminiKey: String = UserDefaults.standard.string(forKey: FishIdentifierService.geminiKeyStorage) ?? ""

    private var isSaltwaterContext: Bool {
        if let cat = state.selectedCatalogWater?.category {
            return cat == .ocean || cat == .bayAndEstuary
        }
        return !state.tides.isEmpty || state.conditions.waveHeightFeet != nil
    }

    private var estimatedWeightLbs: Double? {
        guard let inches = measuredInches, inches > 1 else { return nil }
        let factor = selectedSpecies?.weightShapeFactor ?? 2000.0
        return pow(inches, 3.0) / factor
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // 1. Capture & AR Measure Action Buttons
                    HStack(spacing: 10) {
                        actionTile(title: "Take Photo", icon: "camera.fill", color: .cyan) {
                            showCameraPicker = true
                        }
                        actionTile(title: "AR Measure", icon: "ruler.fill", color: .green) {
                            showARMeasure = true
                        }
                        actionTile(title: "Photos", icon: "photo.on.rectangle", color: .blue) {
                            showPhotoLibrary = true
                        }
                    }

                    // 2. Photo Preview + Measure on Photo Button
                    if let image = capturedImage {
                        VStack(spacing: 10) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFit()
                                .frame(maxHeight: 240)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                .frame(maxWidth: .infinity)
                                .background(Color.black.opacity(0.4))
                                .clipShape(RoundedRectangle(cornerRadius: 16))

                            HStack(spacing: 10) {
                                Button {
                                    showPhotoMeasure = true
                                } label: {
                                    Label("Measure on Photo", systemImage: "ruler")
                                        .font(.subheadline.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(Color.green.opacity(0.22))
                                        .foregroundStyle(.green)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                }

                                Button {
                                    runIdentification(for: image)
                                } label: {
                                    Label("Re-Identify", systemImage: "sparkles")
                                        .font(.subheadline.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(Color.cyan.opacity(0.22))
                                        .foregroundStyle(.cyan)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                            }
                        }
                    } else {
                        VStack(spacing: 8) {
                            Image(systemName: "fish.circle.fill")
                                .font(.system(size: 48))
                                .foregroundStyle(.cyan)
                            Text("Snap a Fish Photo or Launch AR Tape Measure")
                                .font(.headline)
                                .multilineTextAlignment(.center)
                            Text("Use AR Measure to measure nose-to-tail live with your iPhone camera, or take a photo next to a can, dollar bill, or ruler to measure & identify the species.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(20)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }

                    // 3. Measured Length & Estimated Weight Card
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label("Length & Estimated Weight", systemImage: "ruler.fill")
                                .font(.headline)
                            Spacer()
                            if let inches = measuredInches {
                                Text(String(format: "%.1f in (%.1f cm)", inches, inches * 2.54))
                                    .font(.headline.monospacedDigit())
                                    .foregroundStyle(.green)
                            } else {
                                Text("Not measured")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        if let weight = estimatedWeightLbs {
                            let wholeLbs = Int(weight)
                            let oz = Int(((weight - Double(wholeLbs)) * 16.0).rounded())
                            HStack {
                                Text("Estimated Weight (\(selectedSpecies?.commonName ?? "Standard"))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text(String(format: "%.2f lbs (%d lb %d oz)", weight, wholeLbs, oz))
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.yellow)
                            }
                        }

                        // Manual Fine-Tune Slider (great if measured on a boat bump board)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Fine-Tune Length (inches)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Slider(
                                value: Binding(
                                    get: { measuredInches ?? 14.0 },
                                    set: { measuredInches = $0 }
                                ),
                                in: 4.0...72.0,
                                step: 0.25
                            )
                            .tint(.green)
                        }
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    // 4. Fish Species Identification Results
                    if isIdentifying {
                        HStack(spacing: 12) {
                            ProgressView()
                            Text("Identifying fish species...")
                                .font(.subheadline.bold())
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    } else if let result = idResult {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Possible Species Matches")
                                    .font(.headline)
                                Spacer()
                                Text(result.methodLabel)
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Color.cyan.opacity(0.2))
                                    .foregroundStyle(.cyan)
                                    .clipShape(Capsule())
                            }

                            if let summary = result.aiSummary {
                                Text(summary)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            if let safety = selectedSpecies?.safetyTip ?? result.safetyNote {
                                Label(safety, systemImage: "exclamationmark.shield.fill")
                                    .font(.caption.bold())
                                    .foregroundStyle(.orange)
                                    .padding(10)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Color.orange.opacity(0.14))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }

                            ForEach(result.candidates) { cand in
                                let isChosen = (selectedSpecies?.id == cand.species.id)
                                Button {
                                    selectedSpecies = cand.species
                                } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack {
                                            Image(systemName: isChosen ? "checkmark.circle.fill" : "circle")
                                                .foregroundStyle(isChosen ? .green : .secondary)
                                            Text(cand.species.commonName)
                                                .font(.subheadline.bold())
                                                .foregroundStyle(.primary)
                                            Spacer()
                                            Text("\(cand.confidencePercent)%")
                                                .font(.caption.bold())
                                                .foregroundStyle(.cyan)
                                        }
                                        Text(cand.species.keyMarkings)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                            .multilineTextAlignment(.leading)
                                    }
                                    .padding(10)
                                    .background(isChosen ? Color.green.opacity(0.16) : Color(.tertiarySystemFill))
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                            }
                        }
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }

                    // Manual Species Picker + Save Catch to Map
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Selected Species")
                                .font(.subheadline.bold())
                            Spacer()
                            Button(selectedSpecies?.commonName ?? "Choose from 28 US Fish") {
                                showAllSpeciesPicker = true
                            }
                            .font(.subheadline.bold())
                            .foregroundStyle(.cyan)
                        }

                        TextField("Catch notes (lure, bait, structure)...", text: $catchNotes)
                            .textFieldStyle(.roundedBorder)

                        Button {
                            let speciesName = selectedSpecies?.commonName ?? "Fish Catch"
                            let lengthTag = measuredInches.map { String(format: "%.1f\" ", $0) } ?? ""
                            state.addSpotPin(
                                kind: .catchLog,
                                title: "\(lengthTag)\(speciesName)",
                                species: speciesName,
                                notes: catchNotes,
                                lengthInches: measuredInches,
                                estimatedWeightLbs: estimatedWeightLbs,
                                photo: capturedImage
                            )
                            savedConfirmation = true
                        } label: {
                            Label("Save Catch Photo & Length to Water Map", systemImage: "trophy.fill")
                                .font(.headline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color.green)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    // Optional Free Gemini AI Vision Upgrade
                    DisclosureGroup("Optional: Boost Fish ID with Free Gemini AI Key") {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Offline Apple Vision works free out of the box. For expert AI species ID, paste a free Google AI Studio key (aistudio.google.com) below:")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            SecureField("Gemini API Key (optional)", text: $geminiKey)
                                .textFieldStyle(.roundedBorder)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                            Button("Save API Key") {
                                UserDefaults.standard.set(geminiKey.trimmingCharacters(in: .whitespacesAndNewlines), forKey: FishIdentifierService.geminiKeyStorage)
                                if let img = capturedImage {
                                    runIdentification(for: img)
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.cyan)
                        }
                        .padding(.top, 6)
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding()
            }
            .navigationTitle("Fish ID & Measure")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .fullScreenCover(isPresented: $showCameraPicker) {
                CameraImagePicker(sourceType: .camera) { image in
                    capturedImage = image
                    runIdentification(for: image)
                }
                .ignoresSafeArea()
            }
            .sheet(isPresented: $showPhotoLibrary) {
                CameraImagePicker(sourceType: .photoLibrary) { image in
                    capturedImage = image
                    runIdentification(for: image)
                }
            }
            .fullScreenCover(isPresented: $showARMeasure) {
                ARFishMeasureView { inches, snapshot in
                    measuredInches = inches
                    if let snapshot {
                        capturedImage = snapshot
                        runIdentification(for: snapshot)
                    }
                }
            }
            .sheet(isPresented: $showPhotoMeasure) {
                if let img = capturedImage {
                    PhotoMeasureView(image: img) { inches in
                        measuredInches = inches
                    }
                }
            }
            .sheet(isPresented: $showAllSpeciesPicker) {
                NavigationStack {
                    List(USFishSpeciesGuide.all) { sp in
                        Button {
                            selectedSpecies = sp
                            showAllSpeciesPicker = false
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Text(sp.commonName)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Text(sp.habitat.rawValue)
                                        .font(.caption2)
                                        .foregroundStyle(.cyan)
                                }
                                Text(sp.keyMarkings)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .navigationTitle("US Fish Species")
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Close") { showAllSpeciesPicker = false }
                        }
                    }
                }
            }
            .alert("Catch Saved!", isPresented: $savedConfirmation) {
                Button("OK") { dismiss() }
            } message: {
                Text("Your fish photo, species, and measurement were pinned to your current water location.")
            }
        }
    }

    private func actionTile(title: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.title2.bold())
                Text(title)
                    .font(.caption.bold())
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(color)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    private func runIdentification(for image: UIImage) {
        isIdentifying = true
        let salt = isSaltwaterContext
        let water = state.activeWaterName
        Task {
            let res = await identifier.identifyFish(image: image, isSaltwater: salt, waterName: water)
            await MainActor.run {
                self.idResult = res
                if self.selectedSpecies == nil {
                    self.selectedSpecies = res.candidates.first?.species
                }
                self.isIdentifying = false
            }
        }
    }
}
