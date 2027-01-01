import Combine
import CoreLocation
import Foundation
import MapKit
import UIKit

@MainActor
final class FishingAppState: NSObject, ObservableObject {
    static let shared = FishingAppState()

    private let locationManager = CLLocationManager()
    private let depthService = WaterDepthService()
    private let nearestCityService = NearestCityService()
    private let marineService = MarineDataService()

    // Live GPS & Boat Telemetry
    @Published var currentLocation: CLLocation?
    @Published var boatSpeedKnots: Double = 0
    @Published var boatSpeedMph: Double = 0
    @Published var headingDegrees: Double = 0
    @Published var isDemoOnWater: Bool = false

    // Active Focus Location (your GPS OR any US Lake/Ocean you inspect!)
    @Published var activeWaterName: String = "Current Water"
    @Published var selectedCatalogWater: USWaterBody?
    @Published var cameraTargetCoordinate: CLLocationCoordinate2D?
    @Published var cameraTargetDistanceMeters: CLLocationDistance = 12_000
    @Published var cameraMoveTrigger: Int = 0

    // Live Depth, Closest City & Marine/Lake Data
    @Published var currentDepth: WaterDepthReading?
    @Published var tappedDepth: WaterDepthReading?
    @Published var isCheckingDepth: Bool = false
    @Published var nearestCity: NearestCityInfo?
    @Published var conditions: MarineConditions = .placeholder
    @Published var usgsGauge: USGSGaugeReading?
    @Published var tideStationName: String?
    @Published var tides: [TideEvent] = []
    @Published var isRefreshing: Bool = false

    // Map Layers
    @Published var showNOAADepthCharts: Bool = true
    @Published var showOpenSeaMap: Bool = true
    @Published var showSatelliteHybrid: Bool = false
    @Published var showStormRadar: Bool = false
    @Published var useMetricDepth: Bool = false

    // Saved Fishing Spots / Catch Log & Emergency Search
    @Published var spotPins: [FishingSpotPin] = []
    @Published var emergencyPlaces: [MarineEmergencyPlace] = []
    @Published var isSearchingEmergency: Bool = false
    @Published var waterSearchResults: [MKMapItem] = []
    @Published var isSearchingWaters: Bool = false

    private let pinsStorageKey = "usfishmap.saved.spots"
    private var lastAutoRefreshLocation: CLLocation?
    private var lastAutoRefreshDate: Date = .distantPast
    private var autoRefreshTimer: Timer?

    private override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = kCLDistanceFilterNone
        loadPins()
        startAutoRefreshTimer()
    }

    func start() {
        switch locationManager.authorizationStatus {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            locationManager.startUpdatingLocation()
        default:
            break
        }
    }

    var activeCoordinate: CLLocationCoordinate2D {
        if let loc = currentLocation {
            return loc.coordinate
        }
        if let target = cameraTargetCoordinate {
            return target
        }
        // Default initial US coastal view (Galveston Bay / Gulf) until GPS locks
        return CLLocationCoordinate2D(latitude: 29.2200, longitude: -94.7500)
    }

    func toggleDemoOnWater() {
        isDemoOnWater.toggle()
        if isDemoOnWater {
            // Simulate boating on Galveston Bay / Gulf of Mexico (real NOAA depth chart + tides + city distance!)
            let demoLoc = CLLocation(
                coordinate: CLLocationCoordinate2D(latitude: 29.2350, longitude: -94.7150),
                altitude: 0,
                horizontalAccuracy: 5,
                verticalAccuracy: 5,
                course: 135,
                speed: 4.5,
                timestamp: Date()
            )
            currentLocation = demoLoc
            boatSpeedMph = 10.1
            boatSpeedKnots = 8.7
            headingDegrees = 135
            flyTo(coordinate: demoLoc.coordinate, distanceMeters: 10_000, title: "Galveston Bay / Gulf")
            refreshAllData(for: demoLoc.coordinate, force: true)
        } else {
            currentLocation = nil
            locationManager.startUpdatingLocation()
        }
    }

    func flyToWaterBody(_ water: USWaterBody) {
        selectedCatalogWater = water
        let dist: CLLocationDistance = (water.category == .ocean || water.category == .greatLake) ? 45_000 : 18_000
        flyTo(coordinate: water.coordinate, distanceMeters: dist, title: water.name)
        refreshAllData(for: water.coordinate, force: true)
    }

    func flyToMapItem(_ item: MKMapItem) {
        selectedCatalogWater = nil
        flyTo(coordinate: item.placemark.coordinate, distanceMeters: 14_000, title: item.name ?? "Selected Water")
        refreshAllData(for: item.placemark.coordinate, force: true)
    }

    func flyTo(coordinate: CLLocationCoordinate2D, distanceMeters: CLLocationDistance = 12_000, title: String? = nil) {
        if let title { activeWaterName = title }
        cameraTargetCoordinate = coordinate
        cameraTargetDistanceMeters = distanceMeters
        cameraMoveTrigger += 1
    }

    func recenterOnBoat() {
        guard let loc = currentLocation else {
            start()
            return
        }
        flyTo(coordinate: loc.coordinate, distanceMeters: 8_000)
        refreshAllData(for: loc.coordinate, force: true)
    }

    /// Triggered when the angler taps anywhere on the water map to sound the depth at that exact point.
    func inspectDepthAtTappedCoordinate(_ coordinate: CLLocationCoordinate2D) {
        isCheckingDepth = true
        Task {
            async let depthTask = depthService.fetchDepth(at: coordinate)
            async let cityTask = nearestCityService.findNearestCity(
                to: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
            )
            let reading = await depthTask
            let city = await cityTask
            self.tappedDepth = reading
            if let waterName = reading.waterName, !waterName.isEmpty {
                self.activeWaterName = waterName
            }
            if self.nearestCity == nil {
                self.nearestCity = city
            }
            self.isCheckingDepth = false
        }
    }

    func clearTappedDepth() {
        tappedDepth = nil
    }

    func refreshAllData(for coordinate: CLLocationCoordinate2D? = nil, force: Bool = false) {
        let coord = coordinate ?? activeCoordinate
        let loc = CLLocation(latitude: coord.latitude, longitude: coord.longitude)

        if !force {
            let moved = lastAutoRefreshLocation.map { loc.distance(from: $0) > 1500 } ?? true
            let stale = Date().timeIntervalSince(lastAutoRefreshDate) > 180
            guard moved || stale else { return }
        }

        lastAutoRefreshLocation = loc
        lastAutoRefreshDate = Date()
        isRefreshing = true

        Task {
            async let depthTask = depthService.fetchDepth(at: coord)
            async let cityTask = nearestCityService.findNearestCity(to: loc)
            async let condTask = marineService.fetchConditions(at: coord)
            async let usgsTask = marineService.fetchNearestUSGSGauge(at: coord)
            async let tideTask = marineService.fetchNearestNOAATides(at: coord)

            let depth = await depthTask
            let city = await cityTask
            let cond = await condTask
            let usgs = await usgsTask
            let tideInfo = await tideTask

            self.currentDepth = depth
            self.nearestCity = city
            if let cond { self.conditions = cond }
            self.usgsGauge = usgs
            self.tideStationName = tideInfo?.stationName
            self.tides = tideInfo?.events ?? []

            if let waterName = depth.waterName, !waterName.isEmpty {
                self.activeWaterName = waterName
            } else if let nearbyCatalog = USWatersCatalog.nearestFeaturedWater(to: loc, maxMiles: 25) {
                self.selectedCatalogWater = nearbyCatalog
                self.activeWaterName = nearbyCatalog.name
            }
            self.isRefreshing = false
        }
    }

    // MARK: - Search Any Lake, River, Bay, or Ocean Across All 50 US States

    func searchUSWaters(query: String) async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            waterSearchResults = []
            return
        }
        isSearchingWaters = true
        defer { isSearchingWaters = false }

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = trimmed
        // Continental US bounding box so any US lake, reservoir, river, bay, or ocean beach comes back cleanly
        request.region = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 39.8283, longitude: -98.5795),
            span: MKCoordinateSpan(latitudeDelta: 30, longitudeDelta: 55)
        )
        if let response = try? await MKLocalSearch(request: request).start() {
            waterSearchResults = Array(response.mapItems.prefix(12))
        } else {
            waterSearchResults = []
        }
    }

    // MARK: - On-Water Emergency Search (Coast Guard, Hospitals, Fire/Rescue, Boat Ramps)

    func searchEmergencyServices(_ category: MarineEmergencyCategory) async {
        let coord = activeCoordinate
        let origin = CLLocation(latitude: coord.latitude, longitude: coord.longitude)
        isSearchingEmergency = true
        defer { isSearchingEmergency = false }

        var items = await runEmergencyMapKitSearch(query: category.searchQuery, near: coord)
        if items.isEmpty {
            items = await runEmergencyMapKitSearch(query: category.fallbackQuery, near: coord)
        }

        emergencyPlaces = items
            .map { item in
                let target = item.placemark.coordinate
                let dist = origin.distance(from: CLLocation(latitude: target.latitude, longitude: target.longitude)) / 1609.344
                let bearing = CoordinateFormatter.cardinalBearing(from: coord, to: target)
                return MarineEmergencyPlace(
                    category: category,
                    mapItem: item,
                    distanceMiles: dist,
                    bearingCardinal: bearing
                )
            }
            .sorted { $0.distanceMiles < $1.distanceMiles }
            .prefix(10)
            .map { $0 }
    }

    func clearEmergencyPins() {
        emergencyPlaces = []
    }

    var emergencyShareMessage: String {
        let coord = activeCoordinate
        let dec = CoordinateFormatter.decimal(coord)
        let dms = CoordinateFormatter.dms(coord)
        let cityLine = nearestCity?.displayLine ?? "Locating closest city..."
        let appleMaps = String(format: "https://maps.apple.com/?ll=%.5f,%.5f", coord.latitude, coord.longitude)
        let googleMaps = String(format: "https://maps.google.com/?q=%.5f,%.5f", coord.latitude, coord.longitude)

        var lines = [
            "🚨 ON-WATER EMERGENCY LOCATION (US FishMap)",
            "📍 Closest City: \(cityLine)",
            "🧭 GPS (DMS): \(dms)",
            "🧭 GPS (Decimal): \(dec)"
        ]
        if let depth = currentDepth, depth.depthFeet != nil {
            lines.append("🌊 Water Depth: \(depth.formattedFeet)")
        }
        lines.append("Apple Maps: \(appleMaps)")
        lines.append("Google Maps: \(googleMaps)")
        return lines.joined(separator: "\n")
    }

    // MARK: - Fishing Waypoints & Catch Log Persistence

    func addSpotPin(
        kind: FishingPinKind,
        title: String,
        species: String,
        notes: String,
        lengthInches: Double? = nil,
        estimatedWeightLbs: Double? = nil,
        photo: UIImage? = nil,
        at coordinate: CLLocationCoordinate2D? = nil
    ) {
        let coord = coordinate ?? tappedDepth.map { CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude) } ?? activeCoordinate
        let depthFt = tappedDepth?.depthFeet ?? currentDepth?.depthFeet
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let savedPhoto = photo.flatMap { CatchPhotoStore.save($0) }
        let pin = FishingSpotPin(
            kind: kind,
            title: cleanTitle.isEmpty ? kind.rawValue : cleanTitle,
            species: species.trimmingCharacters(in: .whitespacesAndNewlines),
            depthFeet: depthFt,
            lengthInches: lengthInches,
            estimatedWeightLbs: estimatedWeightLbs,
            photoFilename: savedPhoto,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            coordinate: coord
        )
        spotPins.insert(pin, at: 0)
        savePins()
    }

    func removeSpotPin(_ pin: FishingSpotPin) {
        spotPins.removeAll { $0.id == pin.id }
        savePins()
    }

    private func savePins() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(spotPins) {
            UserDefaults.standard.set(data, forKey: pinsStorageKey)
        }
    }

    private func loadPins() {
        guard let data = UserDefaults.standard.data(forKey: pinsStorageKey) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let decoded = try? decoder.decode([FishingSpotPin].self, from: data) {
            spotPins = decoded
        }
    }

    private func runEmergencyMapKitSearch(query: String, near coord: CLLocationCoordinate2D) async -> [MKMapItem] {
        let req = MKLocalSearch.Request()
        req.naturalLanguageQuery = query
        req.region = MKCoordinateRegion(center: coord, latitudinalMeters: 90_000, longitudinalMeters: 90_000)
        if let resp = try? await MKLocalSearch(request: req).start() {
            return resp.mapItems
        }
        return []
    }

    private func startAutoRefreshTimer() {
        autoRefreshTimer?.invalidate()
        autoRefreshTimer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refreshAllData(force: true)
            }
        }
    }
}

extension FishingAppState: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor [weak self] in
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                manager.startUpdatingLocation()
            }
            self?.refreshAllData(force: true)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last else { return }
        Task { @MainActor [weak self] in
            guard let self, !self.isDemoOnWater else { return }
            let firstFix = (self.currentLocation == nil)
            self.currentLocation = latest
            if latest.speed >= 0 {
                self.boatSpeedMph = latest.speed * 2.23694
                self.boatSpeedKnots = latest.speed * 1.94384
            }
            if latest.course >= 0 {
                self.headingDegrees = latest.course
            }
            if firstFix {
                self.flyTo(coordinate: latest.coordinate, distanceMeters: 10_000)
            }
            self.refreshAllData(for: latest.coordinate, force: firstFix)
        }
    }
}
