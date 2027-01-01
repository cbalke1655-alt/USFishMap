import CoreLocation
import Foundation
import MapKit
import SwiftUI
import UIKit

enum WaterCategory: String, CaseIterable, Codable, Identifiable {
    case inlandLake = "Inland Lake"
    case greatLake = "Great Lake"
    case ocean = "Ocean Coast"
    case bayAndEstuary = "Bay / Gulf / Sound"
    case river = "River"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .inlandLake: return "water.waves"
        case .greatLake: return "drop.circle.fill"
        case .ocean: return "globe.americas.fill"
        case .bayAndEstuary: return "sailboat.fill"
        case .river: return "wind"
        }
    }

    var color: Color {
        switch self {
        case .inlandLake: return .cyan
        case .greatLake: return .blue
        case .ocean: return .indigo
        case .bayAndEstuary: return .teal
        case .river: return .mint
        }
    }
}

struct USWaterBody: Identifiable, Hashable {
    let id: String
    let name: String
    let stateOrRegion: String
    let category: WaterCategory
    let latitude: Double
    let longitude: Double
    let maxDepthFeet: Int
    let avgDepthFeet: Int
    let areaLabel: String
    let targetSpecies: [String]
    let topTechniques: [String]
    let notes: String

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    func distanceMiles(from location: CLLocation) -> Double {
        let loc = CLLocation(latitude: latitude, longitude: longitude)
        return location.distance(from: loc) / 1609.344
    }
}

struct WaterDepthReading: Equatable {
    let depthFeet: Double?
    let depthMeters: Double?
    let sourceLabel: String
    let waterName: String?
    let latitude: Double
    let longitude: Double
    let isOnLand: Bool
    let fetchedAt: Date

    var formattedFeet: String {
        guard let ft = depthFeet, ft > 0 else {
            return isOnLand ? "Land" : "Chart Only"
        }
        return ft >= 100 ? "\(Int(ft.rounded())) ft" : String(format: "%.1f ft", ft)
    }

    var formattedMeters: String {
        guard let m = depthMeters, m > 0 else {
            return isOnLand ? "Land" : "--"
        }
        return String(format: "%.1f m", m)
    }
}

struct NearestCityInfo: Equatable {
    let cityName: String
    let state: String
    let distanceMiles: Double
    let bearingCardinal: String
    let cityLatitude: Double
    let cityLongitude: Double

    var displayLine: String {
        let place = state.isEmpty ? cityName : "\(cityName), \(state)"
        if distanceMiles < 0.3 {
            return "Near \(place)"
        }
        return "\(String(format: "%.1f", distanceMiles)) mi \(bearingCardinal) of \(place)"
    }
}

struct MarineAlert: Identifiable, Equatable {
    let id: String
    let event: String
    let headline: String
    let severity: String
    let areaDesc: String
}

struct TideEvent: Identifiable, Equatable {
    let id: String
    let time: Date
    let heightFeet: Double
    let isHigh: Bool
}

struct USGSGaugeReading: Equatable {
    let stationName: String
    let waterTempF: Double?
    let gaugeHeightFeet: Double?
    let dischargeCfs: Double?
    let distanceMiles: Double
}

struct SolunarForecast: Equatable {
    let moonPhaseName: String
    let moonIlluminationPercent: Int
    let biteRating: String
    let majorWindows: [String]
    let minorWindows: [String]
}

struct MarineConditions: Equatable {
    let airTempF: Double
    let windSpeedMph: Double
    let windGustsMph: Double
    let windDirectionCardinal: String
    let pressureInHg: Double
    let pressureTrend: String
    let weatherCode: Int
    let conditionText: String
    let symbolName: String
    let sunrise: Date?
    let sunset: Date?
    let waveHeightFeet: Double?
    let swellPeriodSeconds: Double?
    let seaSurfaceTempF: Double?
    let solunar: SolunarForecast
    let alerts: [MarineAlert]
    let updatedAt: Date

    static var placeholder: MarineConditions {
        MarineConditions(
            airTempF: 70,
            windSpeedMph: 8,
            windGustsMph: 13,
            windDirectionCardinal: "SE",
            pressureInHg: 30.02,
            pressureTrend: "Steady",
            weatherCode: 1,
            conditionText: "Mostly Clear",
            symbolName: "sun.max.fill",
            sunrise: nil,
            sunset: nil,
            waveHeightFeet: nil,
            swellPeriodSeconds: nil,
            seaSurfaceTempF: nil,
            solunar: SolunarCalculator.calculate(for: Date()),
            alerts: [],
            updatedAt: Date()
        )
    }
}

enum FishingPinKind: String, CaseIterable, Codable, Identifiable {
    case honeyHole = "Fishing Spot"
    case catchLog = "Catch Log"
    case boatRamp = "Boat Ramp"
    case hazard = "Water Hazard"
    case anchor = "Anchor / Mooring"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .honeyHole: return "fish.fill"
        case .catchLog: return "trophy.fill"
        case .boatRamp: return "ferry.fill"
        case .hazard: return "exclamationmark.triangle.fill"
        case .anchor: return "anchor"
        }
    }

    var uiColor: UIColor {
        switch self {
        case .honeyHole: return .systemCyan
        case .catchLog: return .systemGreen
        case .boatRamp: return .systemBlue
        case .hazard: return .systemOrange
        case .anchor: return .systemIndigo
        }
    }

    var swiftUIColor: Color { Color(uiColor) }
}

struct FishingSpotPin: Identifiable, Codable, Equatable {
    let id: UUID
    var kind: FishingPinKind
    var title: String
    var species: String
    var depthFeet: Double?
    var lengthInches: Double?
    var estimatedWeightLbs: Double?
    var photoFilename: String?
    var notes: String
    var latitude: Double
    var longitude: Double
    var createdAt: Date

    init(
        id: UUID = UUID(),
        kind: FishingPinKind,
        title: String,
        species: String = "",
        depthFeet: Double? = nil,
        lengthInches: Double? = nil,
        estimatedWeightLbs: Double? = nil,
        photoFilename: String? = nil,
        notes: String = "",
        coordinate: CLLocationCoordinate2D,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.species = species
        self.depthFeet = depthFeet
        self.lengthInches = lengthInches
        self.estimatedWeightLbs = estimatedWeightLbs
        self.photoFilename = photoFilename
        self.notes = notes
        self.latitude = coordinate.latitude
        self.longitude = coordinate.longitude
        self.createdAt = createdAt
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

enum MarineEmergencyCategory: String, CaseIterable, Identifiable {
    case coastGuard = "Coast Guard / Marine"
    case hospital = "Hospitals & ER"
    case fireWaterRescue = "Fire / Rescue"
    case boatRampMarina = "Marinas & Ramps"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .coastGuard: return "lifepreserver.fill"
        case .hospital: return "cross.case.fill"
        case .fireWaterRescue: return "flame.fill"
        case .boatRampMarina: return "sailboat.fill"
        }
    }

    var uiColor: UIColor {
        switch self {
        case .coastGuard: return .systemRed
        case .hospital: return .systemRed
        case .fireWaterRescue: return .systemOrange
        case .boatRampMarina: return .systemBlue
        }
    }

    var swiftUIColor: Color { Color(uiColor) }

    var searchQuery: String {
        switch self {
        case .coastGuard: return "coast guard station"
        case .hospital: return "hospital emergency room"
        case .fireWaterRescue: return "fire station"
        case .boatRampMarina: return "boat ramp marina"
        }
    }

    var fallbackQuery: String {
        switch self {
        case .coastGuard: return "harbor patrol marina"
        case .hospital: return "hospital"
        case .fireWaterRescue: return "fire department"
        case .boatRampMarina: return "boat launch"
        }
    }
}

struct MarineEmergencyPlace: Identifiable {
    let id = UUID()
    let category: MarineEmergencyCategory
    let mapItem: MKMapItem
    let distanceMiles: Double
    let bearingCardinal: String

    var name: String { mapItem.name ?? category.rawValue }
    var address: String { mapItem.placemark.title ?? "" }
    var phoneNumber: String? { mapItem.phoneNumber }
}

enum CoordinateFormatter {
    static func decimal(_ coord: CLLocationCoordinate2D) -> String {
        let latDir = coord.latitude >= 0 ? "N" : "S"
        let lonDir = coord.longitude >= 0 ? "E" : "W"
        return String(format: "%.5f° %@, %.5f° %@", abs(coord.latitude), latDir, abs(coord.longitude), lonDir)
    }

    /// US Coast Guard standard Degrees-Minutes-Seconds format for VHF Channel 16 / SAR calls.
    static func dms(_ coord: CLLocationCoordinate2D) -> String {
        "\(formatDMS(coord.latitude, pos: "N", neg: "S")), \(formatDMS(coord.longitude, pos: "E", neg: "W"))"
    }

    private static func formatDMS(_ value: Double, pos: String, neg: String) -> String {
        let dir = value >= 0 ? pos : neg
        let absVal = abs(value)
        let deg = Int(absVal)
        let minFloat = (absVal - Double(deg)) * 60.0
        let min = Int(minFloat)
        let sec = Int(((minFloat - Double(min)) * 60.0).rounded())
        return "\(deg)° \(String(format: "%02d", min))' \(String(format: "%02d", sec))\" \(dir)"
    }

    /// Compass bearing FROM `origin` TO `destination` (e.g., from city to your boat -> "SE").
    static func cardinalBearing(from origin: CLLocationCoordinate2D, to destination: CLLocationCoordinate2D) -> String {
        let lat1 = origin.latitude * .pi / 180.0
        let lat2 = destination.latitude * .pi / 180.0
        let dLon = (destination.longitude - origin.longitude) * .pi / 180.0
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        var deg = atan2(y, x) * 180.0 / .pi
        deg = (deg + 360.0).truncatingRemainder(dividingBy: 360.0)
        let dirs = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        let idx = Int((deg + 22.5) / 45.0) % 8
        return dirs[max(0, min(7, idx))]
    }
}

enum SolunarCalculator {
    static func calculate(for date: Date) -> SolunarForecast {
        // Known New Moon reference: Jan 11, 2024 11:57 UTC
        let synodicMonth = 29.53058867
        let ref = Date(timeIntervalSince1970: 1704974220)
        let days = date.timeIntervalSince(ref) / 86400.0
        let cycle = ((days.truncatingRemainder(dividingBy: synodicMonth)) + synodicMonth).truncatingRemainder(dividingBy: synodicMonth)
        let frac = cycle / synodicMonth
        let illum = Int(((1.0 - cos(frac * 2.0 * .pi)) / 2.0 * 100.0).rounded())

        let phaseName: String
        switch frac {
        case 0.0..<0.04, 0.96...1.0: phaseName = "New Moon"
        case 0.04..<0.22: phaseName = "Waxing Crescent"
        case 0.22..<0.28: phaseName = "First Quarter"
        case 0.28..<0.46: phaseName = "Waxing Gibbous"
        case 0.46..<0.54: phaseName = "Full Moon"
        case 0.54..<0.72: phaseName = "Waning Gibbous"
        case 0.72..<0.78: phaseName = "Last Quarter"
        default: phaseName = "Waning Crescent"
        }

        let rating: String
        if frac < 0.08 || frac > 0.92 || (frac > 0.42 && frac < 0.58) {
            rating = "Prime Bite"
        } else if (frac > 0.20 && frac < 0.30) || (frac > 0.70 && frac < 0.80) {
            rating = "Fair Bite"
        } else {
            rating = "Good Bite"
        }

        // Approximate lunar transit hours shifting ~50 min/day
        let transitHour = Int((12.0 + frac * 24.0).truncatingRemainder(dividingBy: 24.0))
        let oppositeHour = (transitHour + 12) % 24
        let minor1 = (transitHour + 6) % 24
        let minor2 = (transitHour + 18) % 24

        return SolunarForecast(
            moonPhaseName: phaseName,
            moonIlluminationPercent: illum,
            biteRating: rating,
            majorWindows: [formatWindow(startHour: transitHour, hours: 2), formatWindow(startHour: oppositeHour, hours: 2)],
            minorWindows: [formatWindow(startHour: minor1, hours: 1), formatWindow(startHour: minor2, hours: 1)]
        )
    }

    private static func formatWindow(startHour: Int, hours: Int) -> String {
        let end = (startHour + hours) % 24
        return "\(formatHour(startHour)) – \(formatHour(end))"
    }

    private static func formatHour(_ h: Int) -> String {
        let suffix = h >= 12 ? "PM" : "AM"
        let hr12 = h % 12 == 0 ? 12 : h % 12
        return "\(hr12):00 \(suffix)"
    }
}
