//
//  WeatherService.swift
//  Jarvis
//
//  Finds the phone's location and asks Open-Meteo for the current weather
//  and the forecast. Open-Meteo needs no key.
//

import CoreLocation
import Foundation

struct WeatherSnapshot {
    let place: String?
    let temperature: Double
    let apparent: Double
    let condition: String
    let todayLow: Double
    let todayHigh: Double
    let tomorrowCondition: String?
    let tomorrowLow: Double?
    let tomorrowHigh: Double?
}

/// Английское описание погоды по русскому — для английского языка общения.
func weatherConditionText(_ russian: String) -> String {
    guard Talk.isEnglish else { return russian }
    let map: [String: String] = [
        "ясно": "clear",
        "малооблачно": "mostly clear",
        "переменная облачность": "partly cloudy",
        "пасмурно": "overcast",
        "туман": "fog",
        "морось": "drizzle",
        "ледяная морось": "freezing drizzle",
        "небольшой дождь": "light rain",
        "дождь": "rain",
        "сильный дождь": "heavy rain",
        "ледяной дождь": "freezing rain",
        "небольшой снег": "light snow",
        "снег": "snow",
        "сильный снег": "heavy snow",
        "снежная крупа": "snow grains",
        "ливень": "rain showers",
        "сильный ливень": "heavy rain showers",
        "снегопад": "snow showers",
        "гроза": "thunderstorm",
        "гроза с градом": "thunderstorm with hail",
        "облачно": "cloudy",
    ]
    return map[russian] ?? russian
}

/// Один день прогноза: дата, погода и температуры от и до.
struct WeatherDay: Identifiable, Hashable {
    let date: Date
    let condition: String
    let low: Double
    let high: Double

    var id: Date { date }
}

enum WeatherError: LocalizedError {
    case locationDenied
    case locationFailed
    case badResponse
    case badData

    var errorDescription: String? {
        switch self {
        case .locationDenied: return "нет доступа к геолокации"
        case .locationFailed: return "не удалось определить местоположение"
        case .badResponse: return "служба погоды не ответила"
        case .badData: return "служба погоды вернула непонятные данные"
        }
    }
}

@MainActor
final class WeatherService {

    static let shared = WeatherService()
    private init() {}

    func currentAndForecast() async throws -> WeatherSnapshot {
        let location = try await LocationFetcher.shared.currentLocation()
        let place = await Self.placeName(for: location)

        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(format: "%.4f", location.coordinate.latitude)),
            URLQueryItem(name: "longitude", value: String(format: "%.4f", location.coordinate.longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,apparent_temperature,weather_code"),
            URLQueryItem(name: "daily", value: "weather_code,temperature_2m_max,temperature_2m_min"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "forecast_days", value: "2"),
        ]
        guard let url = components?.url else { throw WeatherError.badResponse }

        var request = URLRequest(url: url)
        request.timeoutInterval = 15

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw WeatherError.badResponse
        }

        let decoded: OpenMeteoResponse
        do {
            decoded = try JSONDecoder().decode(OpenMeteoResponse.self, from: data)
        } catch {
            throw WeatherError.badData
        }

        let daily = decoded.daily
        guard let todayLow = daily.temperature_2m_min.first,
              let todayHigh = daily.temperature_2m_max.first,
              let todayCode = daily.weather_code.first else {
            throw WeatherError.badData
        }

        var tomorrowCondition: String?
        var tomorrowLow: Double?
        var tomorrowHigh: Double?
        if daily.temperature_2m_min.count > 1, daily.temperature_2m_max.count > 1, daily.weather_code.count > 1 {
            tomorrowCondition = Self.condition(for: daily.weather_code[1])
            tomorrowLow = daily.temperature_2m_min[1]
            tomorrowHigh = daily.temperature_2m_max[1]
        }

        return WeatherSnapshot(
            place: place,
            temperature: decoded.current.temperature_2m,
            apparent: decoded.current.apparent_temperature,
            condition: Self.condition(for: decoded.current.weather_code),
            todayLow: todayLow,
            todayHigh: todayHigh,
            tomorrowCondition: tomorrowCondition,
            tomorrowLow: tomorrowLow,
            tomorrowHigh: tomorrowHigh
        )
    }

    // MARK: - Named city weather

    /// Текущая погода и прогноз на завтра для города из списка.
    func currentWeather(for city: PrayerCity) async throws -> WeatherSnapshot {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(format: "%.4f", city.latitude)),
            URLQueryItem(name: "longitude", value: String(format: "%.4f", city.longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,apparent_temperature,weather_code"),
            URLQueryItem(name: "daily", value: "weather_code,temperature_2m_max,temperature_2m_min"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "forecast_days", value: "2"),
        ]
        guard let url = components?.url else { throw WeatherError.badResponse }

        var request = URLRequest(url: url)
        request.timeoutInterval = 15

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw WeatherError.badResponse
        }

        let decoded: OpenMeteoResponse
        do {
            decoded = try JSONDecoder().decode(OpenMeteoResponse.self, from: data)
        } catch {
            throw WeatherError.badData
        }

        let daily = decoded.daily
        guard let todayLow = daily.temperature_2m_min.first,
              let todayHigh = daily.temperature_2m_max.first else {
            throw WeatherError.badData
        }

        var tomorrowCondition: String?
        var tomorrowLow: Double?
        var tomorrowHigh: Double?
        if daily.temperature_2m_min.count > 1, daily.temperature_2m_max.count > 1, daily.weather_code.count > 1 {
            tomorrowCondition = Self.condition(for: daily.weather_code[1])
            tomorrowLow = daily.temperature_2m_min[1]
            tomorrowHigh = daily.temperature_2m_max[1]
        }

        return WeatherSnapshot(
            place: city.name,
            temperature: decoded.current.temperature_2m,
            apparent: decoded.current.apparent_temperature,
            condition: Self.condition(for: decoded.current.weather_code),
            todayLow: todayLow,
            todayHigh: todayHigh,
            tomorrowCondition: tomorrowCondition,
            tomorrowLow: tomorrowLow,
            tomorrowHigh: tomorrowHigh
        )
    }

    // MARK: - Week forecast

    /// Прогноз на 7 дней для выбранного города.
    func weekForecast(for city: PrayerCity) async throws -> [WeatherDay] {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(format: "%.4f", city.latitude)),
            URLQueryItem(name: "longitude", value: String(format: "%.4f", city.longitude)),
            URLQueryItem(name: "daily", value: "weather_code,temperature_2m_max,temperature_2m_min"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "forecast_days", value: "7"),
        ]
        guard let url = components?.url else { throw WeatherError.badResponse }

        var request = URLRequest(url: url)
        request.timeoutInterval = 15

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw WeatherError.badResponse
        }

        let decoded: WeekResponse
        do {
            decoded = try JSONDecoder().decode(WeekResponse.self, from: data)
        } catch {
            throw WeatherError.badData
        }

        let daily = decoded.daily
        let count = min(daily.time.count, daily.weather_code.count, daily.temperature_2m_max.count, daily.temperature_2m_min.count)

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = city.timeZone

        var days: [WeatherDay] = []
        for index in 0..<max(count, 0) {
            let dayParts = daily.time[index].split(separator: "-").compactMap { Int($0) }
            guard dayParts.count == 3 else { continue }
            var components = DateComponents()
            components.year = dayParts[0]
            components.month = dayParts[1]
            components.day = dayParts[2]
            components.hour = 12
            components.timeZone = city.timeZone
            guard let date = calendar.date(from: components) else { continue }

            days.append(WeatherDay(
                date: date,
                condition: Self.condition(for: daily.weather_code[index]),
                low: daily.temperature_2m_min[index],
                high: daily.temperature_2m_max[index]
            ))
        }

        guard !days.isEmpty else { throw WeatherError.badData }
        return days
    }

    private struct WeekResponse: Decodable {
        struct Daily: Decodable {
            let time: [String]
            let weather_code: [Int]
            let temperature_2m_max: [Double]
            let temperature_2m_min: [Double]
        }
        let daily: Daily
    }

    // MARK: - Place name

    private static func placeName(for location: CLLocation) async -> String? {
        let geocoder = CLGeocoder()
        guard let placemark = try? await geocoder.reverseGeocodeLocation(location).first else {
            return nil
        }
        return placemark.locality ?? placemark.subAdministrativeArea ?? placemark.administrativeArea
    }

    // MARK: - WMO weather codes

    static func condition(for code: Int) -> String {
        switch code {
        case 0: return "ясно"
        case 1: return "малооблачно"
        case 2: return "переменная облачность"
        case 3: return "пасмурно"
        case 45, 48: return "туман"
        case 51, 53, 55: return "морось"
        case 56, 57: return "ледяная морось"
        case 61: return "небольшой дождь"
        case 63: return "дождь"
        case 65: return "сильный дождь"
        case 66, 67: return "ледяной дождь"
        case 71: return "небольшой снег"
        case 73: return "снег"
        case 75: return "сильный снег"
        case 77: return "снежная крупа"
        case 80, 81: return "ливень"
        case 82: return "сильный ливень"
        case 85, 86: return "снегопад"
        case 95: return "гроза"
        case 96, 99: return "гроза с градом"
        default: return "облачно"
        }
    }

    private struct OpenMeteoResponse: Decodable {
        struct Current: Decodable {
            let temperature_2m: Double
            let apparent_temperature: Double
            let weather_code: Int
        }

        struct Daily: Decodable {
            let weather_code: [Int]
            let temperature_2m_max: [Double]
            let temperature_2m_min: [Double]
        }

        let current: Current
        let daily: Daily
    }
}

// MARK: - Location

@MainActor
final class LocationFetcher: NSObject, CLLocationManagerDelegate {

    static let shared = LocationFetcher()

    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<CLLocation, Error>?

    private override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func currentLocation() async throws -> CLLocation {
        if let continuation {
            continuation.resume(throwing: WeatherError.locationFailed)
            self.continuation = nil
        }
        return try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            switch manager.authorizationStatus {
            case .denied, .restricted:
                finish(.failure(WeatherError.locationDenied))
            case .notDetermined:
                manager.requestWhenInUseAuthorization()
            default:
                manager.requestLocation()
            }
        }
    }

    private func finish(_ result: Result<CLLocation, Error>) {
        guard let continuation else { return }
        self.continuation = nil
        continuation.resume(with: result)
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .denied, .restricted:
            finish(.failure(WeatherError.locationDenied))
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let location = locations.last {
            finish(.success(location))
        } else {
            finish(.failure(WeatherError.locationFailed))
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        finish(.failure(WeatherError.locationFailed))
    }
}
