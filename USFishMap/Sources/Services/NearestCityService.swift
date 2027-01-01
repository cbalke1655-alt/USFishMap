import CoreLocation
import Foundation
import MapKit

/// Finds the closest US city or town to the user's on-water GPS coordinate and computes
/// exact distance (miles) and compass bearing (e.g., "11.4 mi SE of Galveston, TX").
@MainActor
final class NearestCityService {
    private let geocoder = CLGeocoder()

    func findNearestCity(to location: CLLocation) async -> NearestCityInfo {
        // Strategy 1: Reverse geocode (works immediately near shore & on inland lakes)
        if let placemarks = try? await geocoder.reverseGeocodeLocation(location),
           let place = placemarks.first,
           let city = place.locality ?? place.subAdministrativeArea {
            let state = place.administrativeArea ?? ""
            let query = state.isEmpty ? city : "\(city), \(state)"

            // Find the city's actual center so we can compute exact distance from town to your boat
            if let cityCoord = await geocodeCityCenter(query: query, near: location.coordinate) {
                let cityLoc = CLLocation(latitude: cityCoord.latitude, longitude: cityCoord.longitude)
                let miles = location.distance(from: cityLoc) / 1609.344
                let bearing = CoordinateFormatter.cardinalBearing(from: cityCoord, to: location.coordinate)
                return NearestCityInfo(
                    cityName: city,
                    state: state,
                    distanceMiles: miles,
                    bearingCardinal: bearing,
                    cityLatitude: cityCoord.latitude,
                    cityLongitude: cityCoord.longitude
                )
            }
        }

        // Strategy 2: Offshore on ocean/Great Lakes where reverseGeocode has no locality —
        // search Apple MapKit for the nearest city/town hall or harbor town!
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = "city hall"
        request.region = MKCoordinateRegion(
            center: location.coordinate,
            latitudinalMeters: 160_000,
            longitudinalMeters: 160_000
        )

        if let response = try? await MKLocalSearch(request: request).start() {
            let best = response.mapItems
                .compactMap { item -> (city: String, state: String, coord: CLLocationCoordinate2D, miles: Double)? in
                    guard let city = item.placemark.locality else { return nil }
                    let coord = item.placemark.coordinate
                    let miles = location.distance(from: CLLocation(latitude: coord.latitude, longitude: coord.longitude)) / 1609.344
                    return (city, item.placemark.administrativeArea ?? "", coord, miles)
                }
                .min(by: { $0.miles < $1.miles })

            if let best {
                let bearing = CoordinateFormatter.cardinalBearing(from: best.coord, to: location.coordinate)
                return NearestCityInfo(
                    cityName: best.city,
                    state: best.state,
                    distanceMiles: best.miles,
                    bearingCardinal: bearing,
                    cityLatitude: best.coord.latitude,
                    cityLongitude: best.coord.longitude
                )
            }
        }

        // Strategy 3: Offline-safe fallback against major US coastal & inland cities
        return nearestFallbackCity(to: location)
    }

    private func geocodeCityCenter(query: String, near coord: CLLocationCoordinate2D) async -> CLLocationCoordinate2D? {
        let req = MKLocalSearch.Request()
        req.naturalLanguageQuery = query
        req.region = MKCoordinateRegion(center: coord, latitudinalMeters: 100_000, longitudinalMeters: 100_000)
        if let resp = try? await MKLocalSearch(request: req).start(),
           let first = resp.mapItems.first {
            return first.placemark.coordinate
        }
        return nil
    }

    private func nearestFallbackCity(to location: CLLocation) -> NearestCityInfo {
        let cities: [(String, String, Double, Double)] = [
            ("Miami", "FL", 25.7617, -80.1918),
            ("Key West", "FL", 24.5551, -81.7800),
            ("Tampa", "FL", 27.9506, -82.4572),
            ("Destin", "FL", 30.3935, -86.4958),
            ("New Orleans", "LA", 29.9511, -90.0715),
            ("Galveston", "TX", 29.3013, -94.7977),
            ("Corpus Christi", "TX", 27.8006, -97.3964),
            ("Charleston", "SC", 32.7765, -79.9311),
            ("Virginia Beach", "VA", 36.8529, -75.9780),
            ("New York", "NY", 40.7128, -74.0060),
            ("Boston", "MA", 42.3601, -71.0589),
            ("Chicago", "IL", 41.8781, -87.6298),
            ("Cleveland", "OH", 41.4993, -81.6944),
            ("Duluth", "MN", 46.7867, -92.1005),
            ("Minneapolis", "MN", 44.9778, -93.2650),
            ("Kansas City", "MO", 39.0997, -94.5786),
            ("Dallas", "TX", 32.7767, -96.7970),
            ("Denver", "CO", 39.7392, -104.9903),
            ("Las Vegas", "NV", 36.1699, -115.1398),
            ("San Diego", "CA", 32.7157, -117.1611),
            ("Los Angeles", "CA", 34.0522, -118.2437),
            ("San Francisco", "CA", 37.7749, -122.4194),
            ("Seattle", "WA", 47.6062, -122.3321),
            ("Anchorage", "AK", 61.2181, -149.9003),
            ("Honolulu", "HI", 21.3069, -157.8583)
        ]

        var best: (String, String, Double, Double, Double) = ("United States", "", 0, 0, .greatestFiniteMagnitude)
        for c in cities {
            let miles = location.distance(from: CLLocation(latitude: c.2, longitude: c.3)) / 1609.344
            if miles < best.4 {
                best = (c.0, c.1, c.2, c.3, miles)
            }
        }
        let cityCoord = CLLocationCoordinate2D(latitude: best.2, longitude: best.3)
        let bearing = CoordinateFormatter.cardinalBearing(from: cityCoord, to: location.coordinate)
        return NearestCityInfo(
            cityName: best.0,
            state: best.1,
            distanceMiles: best.4,
            bearingCardinal: bearing,
            cityLatitude: best.2,
            cityLongitude: best.3
        )
    }
}
