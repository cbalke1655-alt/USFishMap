import CoreLocation
import Foundation

/// Fetches 100% free marine & freshwater fishing data:
/// - Open-Meteo Forecast (temp, wind, gusts, barometric pressure + trend, sunrise/sunset)
/// - Open-Meteo Marine (wave height, swell period, sea surface temp for coastal/ocean waters)
/// - National Weather Service Alerts (Small Craft Advisories, Gale/Storm Warnings)
/// - USGS Water Services (real-time US lake & river water temp + gauge level)
/// - NOAA CO-OPS Tides (official US coastal High/Low tide predictions)
actor MarineDataService {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchConditions(at coordinate: CLLocationCoordinate2D) async -> MarineConditions? {
        async let weatherTask = fetchOpenMeteoForecast(coordinate: coordinate)
        async let marineTask = fetchOpenMeteoMarine(coordinate: coordinate)
        async let alertsTask = fetchNWSAlerts(coordinate: coordinate)

        guard let weather = await weatherTask else { return nil }
        let marine = await marineTask
        let alerts = await alertsTask

        let pressureInHg = weather.current.pressureMsl * 0.02953
        let trend = computePressureTrend(hourlyPressures: weather.hourly.pressureMsl)
        let sun = parseSunTimes(weather.daily)

        let dirs = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        let dirIdx = Int((Double(weather.current.windDirection10m) + 22.5) / 45.0) % 8

        return MarineConditions(
            airTempF: weather.current.temperature2m,
            windSpeedMph: weather.current.windSpeed10m,
            windGustsMph: weather.current.windGusts10m,
            windDirectionCardinal: dirs[max(0, min(7, dirIdx))],
            pressureInHg: pressureInHg,
            pressureTrend: trend,
            weatherCode: weather.current.weatherCode,
            conditionText: weatherDescription(for: weather.current.weatherCode),
            symbolName: weatherSymbol(for: weather.current.weatherCode),
            sunrise: sun.sunrise,
            sunset: sun.sunset,
            waveHeightFeet: marine?.current?.waveHeight.map { $0 * 3.28084 },
            swellPeriodSeconds: marine?.current?.wavePeriod,
            seaSurfaceTempF: marine?.current?.seaSurfaceTemperature.map { $0 * 9.0 / 5.0 + 32.0 },
            solunar: SolunarCalculator.calculate(for: Date()),
            alerts: alerts,
            updatedAt: Date()
        )
    }

    /// Queries nearest real-time USGS Water Gauge (within ~0.35° box) for US lake/river water temp & level.
    func fetchNearestUSGSGauge(at coordinate: CLLocationCoordinate2D) async -> USGSGaugeReading? {
        let west = String(format: "%.3f", coordinate.longitude - 0.35)
        let south = String(format: "%.3f", coordinate.latitude - 0.35)
        let east = String(format: "%.3f", coordinate.longitude + 0.35)
        let north = String(format: "%.3f", coordinate.latitude + 0.35)

        let urlString = "https://waterservices.usgs.gov/nwis/iv/?format=json&bBox=\(west),\(south),\(east),\(north)&parameterCd=00065,00010,00060&siteStatus=active"
        guard let url = URL(string: urlString) else { return nil }

        var request = URLRequest(url: url)
        request.timeoutInterval = 10

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return nil }
            let decoded = try JSONDecoder().decode(USGSResponse.self, from: data)

            let origin = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
            var bySite: [String: (name: String, dist: Double, tempF: Double?, heightFt: Double?, cfs: Double?)] = [:]

            for series in decoded.value.timeSeries {
                let site = series.sourceInfo
                let siteCode = site.siteCode.first?.value ?? site.siteName
                let lat = site.geoLocation.geogLocation.latitude
                let lon = site.geoLocation.geogLocation.longitude
                let distMiles = origin.distance(from: CLLocation(latitude: lat, longitude: lon)) / 1609.344

                let paramCode = series.variable.variableCode.first?.value ?? ""
                let rawVal = series.values.first?.value.last?.value ?? ""
                let numeric = Double(rawVal)
                let validNum = (numeric != nil && numeric! > -9999) ? numeric : nil

                var entry = bySite[siteCode] ?? (site.siteName, distMiles, nil, nil, nil)
                if paramCode == "00010", let c = validNum {
                    entry.tempF = c * 9.0 / 5.0 + 32.0
                } else if paramCode == "00065", let ft = validNum {
                    entry.heightFt = ft
                } else if paramCode == "00060", let flow = validNum {
                    entry.cfs = flow
                }
                bySite[siteCode] = entry
            }

            let best = bySite.values
                .filter { $0.tempF != nil || $0.heightFt != nil }
                .min(by: { $0.dist < $1.dist })

            guard let best else { return nil }
            return USGSGaugeReading(
                stationName: best.name,
                waterTempF: best.tempF,
                gaugeHeightFeet: best.heightFt,
                dischargeCfs: best.cfs,
                distanceMiles: best.dist
            )
        } catch {
            return nil
        }
    }

    /// Fetches today's High/Low tides from the nearest official NOAA CO-OPS Tide Station (within 80 mi of coast).
    func fetchNearestNOAATides(at coordinate: CLLocationCoordinate2D) async -> (stationName: String, events: [TideEvent])? {
        let origin = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        // Major US NOAA CO-OPS reference tide stations across Atlantic, Gulf, Pacific, AK & HI
        let stations: [(id: String, name: String, lat: Double, lon: Double)] = [
            ("8418150", "Portland, ME", 43.6567, -70.2467),
            ("8443970", "Boston, MA", 42.3539, -71.0503),
            ("8518750", "The Battery, NY", 40.7006, -74.0142),
            ("8534720", "Atlantic City, NJ", 39.3550, -74.4183),
            ("8574680", "Baltimore, MD", 39.2669, -76.5794),
            ("8638610", "Sewells Point, VA", 36.9467, -76.3300),
            ("8658120", "Wilmington, NC", 34.2275, -77.9536),
            ("8665530", "Charleston, SC", 32.7817, -79.9250),
            ("8720218", "Mayport, FL", 30.3983, -81.4278),
            ("8723214", "Virginia Key / Miami, FL", 25.7314, -80.1619),
            ("8724580", "Key West, FL", 24.5557, -81.8079),
            ("8726520", "St. Petersburg, FL", 27.7606, -82.6269),
            ("8729840", "Pensacola, FL", 30.4044, -87.2112),
            ("8760922", "Pilots Station / Venice, LA", 28.9322, -89.4075),
            ("8771450", "Galveston Pier 21, TX", 29.3100, -94.7933),
            ("8775870", "Corpus Christi, TX", 27.5800, -97.2167),
            ("9410170", "San Diego, CA", 32.7142, -117.1736),
            ("9410660", "Los Angeles, CA", 33.7200, -118.2725),
            ("9414290", "San Francisco, CA", 37.8063, -122.4659),
            ("9439040", "Astoria, OR", 46.2073, -123.7683),
            ("9447130", "Seattle, WA", 47.6026, -122.3393),
            ("9455920", "Anchorage, AK", 61.2375, -149.8905),
            ("1612340", "Honolulu, HI", 21.3067, -157.8670)
        ]

        let closest = stations
            .map { (st: $0, miles: origin.distance(from: CLLocation(latitude: $0.lat, longitude: $0.lon)) / 1609.344) }
            .filter { $0.miles <= 100 }
            .min(by: { $0.miles < $1.miles })

        guard let station = closest?.st else { return nil }

        let urlString = "https://api.tidesandcurrents.noaa.gov/api/prod/datagetter?date=today&station=\(station.id)&product=predictions&datum=MLLW&time_zone=lst_ldt&interval=hilo&units=english&format=json"
        guard let url = URL(string: urlString) else { return nil }

        do {
            let (data, response) = try await session.data(from: url)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return nil }
            let decoded = try JSONDecoder().decode(NOAATideResponse.self, from: data)
            let df = DateFormatter()
            df.dateFormat = "yyyy-MM-dd HH:mm"
            df.locale = Locale(identifier: "en_US_POSIX")

            let events: [TideEvent] = (decoded.predictions ?? []).compactMap { p in
                guard let dt = df.date(from: p.t), let ft = Double(p.v) else { return nil }
                return TideEvent(id: p.t, time: dt, heightFeet: ft, isHigh: p.type == "H")
            }
            return events.isEmpty ? nil : (station.name, events)
        } catch {
            return nil
        }
    }

    // MARK: - Private API Fetchers

    private func fetchOpenMeteoForecast(coordinate: CLLocationCoordinate2D) async -> FishForecastResponse? {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(format: "%.4f", coordinate.latitude)),
            URLQueryItem(name: "longitude", value: String(format: "%.4f", coordinate.longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,weather_code,wind_speed_10m,wind_gusts_10m,wind_direction_10m,pressure_msl"),
            URLQueryItem(name: "hourly", value: "pressure_msl"),
            URLQueryItem(name: "daily", value: "sunrise,sunset"),
            URLQueryItem(name: "temperature_unit", value: "fahrenheit"),
            URLQueryItem(name: "wind_speed_unit", value: "mph"),
            URLQueryItem(name: "forecast_days", value: "1"),
            URLQueryItem(name: "timezone", value: "auto")
        ]
        guard let url = components.url,
              let (data, _) = try? await session.data(from: url) else { return nil }
        return try? JSONDecoder().decode(FishForecastResponse.self, from: data)
    }

    private func fetchOpenMeteoMarine(coordinate: CLLocationCoordinate2D) async -> FishMarineResponse? {
        var components = URLComponents(string: "https://marine-api.open-meteo.com/v1/marine")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(format: "%.4f", coordinate.latitude)),
            URLQueryItem(name: "longitude", value: String(format: "%.4f", coordinate.longitude)),
            URLQueryItem(name: "current", value: "wave_height,wave_period,sea_surface_temperature")
        ]
        guard let url = components.url,
              let (data, response) = try? await session.data(from: url),
              let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return nil }
        return try? JSONDecoder().decode(FishMarineResponse.self, from: data)
    }

    private func fetchNWSAlerts(coordinate: CLLocationCoordinate2D) async -> [MarineAlert] {
        let urlString = String(format: "https://api.weather.gov/alerts/active?point=%.4f,%.4f", coordinate.latitude, coordinate.longitude)
        guard let url = URL(string: urlString) else { return [] }
        var req = URLRequest(url: url)
        req.setValue("(USFishMap, support@usfishmap.local)", forHTTPHeaderField: "User-Agent")
        req.setValue("application/geo+json", forHTTPHeaderField: "Accept")
        req.timeoutInterval = 10

        guard let (data, response) = try? await session.data(for: req),
              let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
              let decoded = try? JSONDecoder().decode(MarineNWSResponse.self, from: data) else { return [] }

        return decoded.features.prefix(5).map { f in
            MarineAlert(
                id: f.id,
                event: f.properties.event ?? "Marine / Weather Alert",
                headline: f.properties.headline ?? f.properties.event ?? "Advisory",
                severity: f.properties.severity ?? "Moderate",
                areaDesc: f.properties.areaDesc ?? ""
            )
        }
    }

    private func computePressureTrend(hourlyPressures: [Double]) -> String {
        let hour = min(max(0, Calendar.current.component(.hour, from: Date())), max(0, hourlyPressures.count - 1))
        let prev = max(0, hour - 3)
        guard hourlyPressures.indices.contains(hour), hourlyPressures.indices.contains(prev) else { return "Steady" }
        let delta = hourlyPressures[hour] - hourlyPressures[prev]
        if delta <= -1.2 { return "Falling (Active Bite!)" }
        if delta >= 1.2 { return "Rising" }
        return "Steady"
    }

    private func parseSunTimes(_ daily: FishDaily?) -> (sunrise: Date?, sunset: Date?) {
        guard let daily else { return (nil, nil) }
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd'T'HH:mm"
        df.locale = Locale(identifier: "en_US_POSIX")
        return (
            daily.sunrise.first.flatMap { df.date(from: $0) },
            daily.sunset.first.flatMap { df.date(from: $0) }
        )
    }

    private func weatherDescription(for code: Int) -> String {
        switch code {
        case 0: return "Clear"
        case 1, 2: return "Partly Cloudy"
        case 3: return "Overcast"
        case 45, 48: return "Fog"
        case 51...57: return "Drizzle"
        case 61...67, 80...82: return "Rain"
        case 71...77, 85, 86: return "Snow"
        case 95...99: return "Thunderstorm"
        default: return "Fair"
        }
    }

    private func weatherSymbol(for code: Int) -> String {
        switch code {
        case 0: return "sun.max.fill"
        case 1, 2: return "cloud.sun.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51...67, 80...82: return "cloud.rain.fill"
        case 71...77, 85, 86: return "cloud.snow.fill"
        case 95...99: return "cloud.bolt.rain.fill"
        default: return "cloud.sun.fill"
        }
    }
}

private struct FishForecastResponse: Decodable {
    let current: FishCurrent
    let hourly: FishHourly
    let daily: FishDaily?
}

private struct FishCurrent: Decodable {
    let temperature2m: Double
    let weatherCode: Int
    let windSpeed10m: Double
    let windGusts10m: Double
    let windDirection10m: Int
    let pressureMsl: Double

    enum CodingKeys: String, CodingKey {
        case temperature2m = "temperature_2m"
        case weatherCode = "weather_code"
        case windSpeed10m = "wind_speed_10m"
        case windGusts10m = "wind_gusts_10m"
        case windDirection10m = "wind_direction_10m"
        case pressureMsl = "pressure_msl"
    }
}

private struct FishHourly: Decodable {
    let pressureMsl: [Double]
    enum CodingKeys: String, CodingKey {
        case pressureMsl = "pressure_msl"
    }
}

private struct FishDaily: Decodable {
    let sunrise: [String]
    let sunset: [String]
}

private struct FishMarineResponse: Decodable {
    let current: FishMarineCurrent?
}

private struct FishMarineCurrent: Decodable {
    let waveHeight: Double?
    let wavePeriod: Double?
    let seaSurfaceTemperature: Double?

    enum CodingKeys: String, CodingKey {
        case waveHeight = "wave_height"
        case wavePeriod = "wave_period"
        case seaSurfaceTemperature = "sea_surface_temperature"
    }
}

private struct MarineNWSResponse: Decodable {
    let features: [MarineNWSFeature]
}

private struct MarineNWSFeature: Decodable {
    let id: String
    let properties: MarineNWSProps
}

private struct MarineNWSProps: Decodable {
    let event: String?
    let headline: String?
    let severity: String?
    let areaDesc: String?
}

private struct USGSResponse: Decodable {
    let value: USGSValue
}

private struct USGSValue: Decodable {
    let timeSeries: [USGSTimeSeries]
}

private struct USGSTimeSeries: Decodable {
    let sourceInfo: USGSSourceInfo
    let variable: USGSVariable
    let values: [USGSValuesArray]
}

private struct USGSSourceInfo: Decodable {
    let siteName: String
    let siteCode: [USGSSiteCode]
    let geoLocation: USGSGeoLocation
}

private struct USGSSiteCode: Decodable {
    let value: String
}

private struct USGSGeoLocation: Decodable {
    let geogLocation: USGSGeogLocation
}

private struct USGSGeogLocation: Decodable {
    let latitude: Double
    let longitude: Double
}

private struct USGSVariable: Decodable {
    let variableCode: [USGSSiteCode]
}

private struct USGSValuesArray: Decodable {
    let value: [USGSDataPoint]
}

private struct USGSDataPoint: Decodable {
    let value: String
}

private struct NOAATideResponse: Decodable {
    let predictions: [NOAATidePrediction]?
}

private struct NOAATidePrediction: Decodable {
    let t: String
    let v: String
    let type: String
}
