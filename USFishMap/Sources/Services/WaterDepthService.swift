import CoreLocation
import Foundation

/// Queries real bathymetric water depth (feet & meters) using:
/// 1. NOAA NCEI National Bathymetry DEM (`DEM_all/ImageServer/identify`) — 100% free official US ocean,
///    bay, coastal, and Great Lakes depth soundings.
/// 2. OpenStreetMap Overpass lake/water depth metadata for inland US lakes.
actor WaterDepthService {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchDepth(at coordinate: CLLocationCoordinate2D) async -> WaterDepthReading {
        // 1. Query NOAA NCEI Bathymetric DEM (free, covers US coasts, oceans, Great Lakes, charted basins)
        if let noaaReading = await queryNOAABathymetry(at: coordinate) {
            return noaaReading
        }

        // 2. Fallback: Check OpenStreetMap waterbody / depth tags for inland lakes
        if let osmReading = await queryOSMInlandDepth(at: coordinate) {
            return osmReading
        }

        // 3. Fallback: Check if near a known catalog US lake/ocean
        let loc = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        if let known = USWatersCatalog.nearestFeaturedWater(to: loc, maxMiles: 25) {
            let avgMeters = Double(known.avgDepthFeet) * 0.3048
            return WaterDepthReading(
                depthFeet: Double(known.avgDepthFeet),
                depthMeters: avgMeters,
                sourceLabel: "Avg Depth (\(known.name))",
                waterName: known.name,
                latitude: coordinate.latitude,
                longitude: coordinate.longitude,
                isOnLand: false,
                fetchedAt: Date()
            )
        }

        return WaterDepthReading(
            depthFeet: nil,
            depthMeters: nil,
            sourceLabel: "Use NOAA Chart Layer",
            waterName: nil,
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            isOnLand: false,
            fetchedAt: Date()
        )
    }

    private func queryNOAABathymetry(at coordinate: CLLocationCoordinate2D) async -> WaterDepthReading? {
        let geometry = "{\"x\":\(String(format: "%.5f", coordinate.longitude)),\"y\":\(String(format: "%.5f", coordinate.latitude)),\"spatialReference\":{\"wkid\":4326}}"
        var components = URLComponents(
            string: "https://gis.ngdc.noaa.gov/arcgis/rest/services/DEM_mosaics/DEM_all/ImageServer/identify"
        )!
        components.queryItems = [
            URLQueryItem(name: "geometry", value: geometry),
            URLQueryItem(name: "geometryType", value: "esriGeometryPoint"),
            URLQueryItem(name: "returnGeometry", value: "false"),
            URLQueryItem(name: "returnCatalogItems", value: "false"),
            URLQueryItem(name: "f", value: "json")
        ]

        guard let url = components.url else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 8

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                return nil
            }
            let decoded = try JSONDecoder().decode(NOAAIdentifyResponse.self, from: data)
            guard let rawValue = decoded.value,
                  let elevationMeters = Double(rawValue.trimmingCharacters(in: .whitespacesAndNewlines)) else {
                return nil
            }

            // Negative elevation below sea level/datum = water depth!
            if elevationMeters < -0.1 {
                let depthM = abs(elevationMeters)
                let depthFt = depthM * 3.28084
                return WaterDepthReading(
                    depthFeet: depthFt,
                    depthMeters: depthM,
                    sourceLabel: "NOAA Bathymetry",
                    waterName: nil,
                    latitude: coordinate.latitude,
                    longitude: coordinate.longitude,
                    isOnLand: false,
                    fetchedAt: Date()
                )
            }
            // Positive elevation above sea level: could be an inland lake (above sea level!) so let OSM check next
            return nil
        } catch {
            return nil
        }
    }

    private func queryOSMInlandDepth(at coordinate: CLLocationCoordinate2D) async -> WaterDepthReading? {
        let lat = String(format: "%.5f", coordinate.latitude)
        let lon = String(format: "%.5f", coordinate.longitude)
        let query = """
        [out:json][timeout:6];
        is_in(\(lat),\(lon))->.a;
        (
          way(pivot.a)["natural"="water"];
          relation(pivot.a)["natural"="water"];
        );
        out tags 3;
        """
        guard let url = URL(string: "https://overpass-api.de/api/interpreter") else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 7
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue("USFishMap/1.0 (iOS Fishing Depth)", forHTTPHeaderField: "User-Agent")
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        request.httpBody = "data=\(encoded)".data(using: .utf8)

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return nil }
            let decoded = try JSONDecoder().decode(OSMWaterResponse.self, from: data)
            guard let first = decoded.elements.first else { return nil }

            let name = first.tags?["name"]
            let rawDepth = first.tags?["depth"] ?? first.tags?["max_depth"] ?? first.tags?["ele:bottom"]
            if let rawDepth, let meters = parseDepthMeters(rawDepth) {
                return WaterDepthReading(
                    depthFeet: meters * 3.28084,
                    depthMeters: meters,
                    sourceLabel: "OSM Lake Depth",
                    waterName: name,
                    latitude: coordinate.latitude,
                    longitude: coordinate.longitude,
                    isOnLand: false,
                    fetchedAt: Date()
                )
            }
            if let name {
                return WaterDepthReading(
                    depthFeet: nil,
                    depthMeters: nil,
                    sourceLabel: "Inland Lake (Check USGS Level)",
                    waterName: name,
                    latitude: coordinate.latitude,
                    longitude: coordinate.longitude,
                    isOnLand: false,
                    fetchedAt: Date()
                )
            }
            return nil
        } catch {
            return nil
        }
    }

    private func parseDepthMeters(_ raw: String) -> Double? {
        let lower = raw.lowercased()
        let numStr = lower.filter { $0.isNumber || $0 == "." }
        guard let val = Double(numStr), val > 0 else { return nil }
        if lower.contains("ft") || lower.contains("'") {
            return val * 0.3048
        }
        return val
    }
}

private struct NOAAIdentifyResponse: Decodable {
    let value: String?
}

private struct OSMWaterResponse: Decodable {
    let elements: [OSMWaterElement]
}

private struct OSMWaterElement: Decodable {
    let tags: [String: String]?
}
