//
//  CityLocator.swift
//  Jarvis
//
//  Определение ближайшего города по геолокации для автонастройки времени намаза.
//

import CoreLocation
import Foundation

@MainActor
final class CityLocator: NSObject, ObservableObject, CLLocationManagerDelegate {

    static let shared = CityLocator()
    static let autoCityKey = "auto_city"

    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<PrayerCity?, Never>?
    private var pendingAutoSelect = false

    override private init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func requestNearestCity() async -> PrayerCity? {
        if continuation != nil { return nil }
        return await withCheckedContinuation { continuation in
            self.continuation = continuation
            switch manager.authorizationStatus {
            case .notDetermined:
                manager.requestWhenInUseAuthorization()
            case .denied, .restricted:
                finish(nil)
            default:
                manager.requestLocation()
            }
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 15_000_000_000)
                if self.continuation != nil {
                    self.finish(nil)
                }
            }
        }
    }

    func autoSelectIfNeeded() async {
        guard UserDefaults.standard.bool(forKey: Self.autoCityKey) else { return }
        let status = manager.authorizationStatus
        guard status == .authorizedWhenInUse || status == .authorizedAlways else { return }
        guard let city = await requestNearestCity() else { return }
        if city.id != PrayerTimesService.shared.city.id {
            await PrayerTimesService.shared.select(city)
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else {
            finish(nil)
            return
        }
        finish(closestCity(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude))
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        finish(nil)
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            if continuation != nil {
                manager.requestLocation()
            }
        case .denied, .restricted:
            finish(nil)
        default:
            break
        }
    }

    private func finish(_ city: PrayerCity?) {
        let cont = continuation
        continuation = nil
        cont?.resume(returning: city)
    }

    private func closestCity(latitude: Double, longitude: Double) -> PrayerCity? {
        PrayerCity.all.min { a, b in
            distance(latitude, longitude, a.latitude, a.longitude) <
                distance(latitude, longitude, b.latitude, b.longitude)
        }
    }

    private func distance(_ lat1: Double, _ lon1: Double, _ lat2: Double, _ lon2: Double) -> Double {
        let r = 6371.0
        let dLat = (lat2 - lat1) * .pi / 180
        let dLon = (lon2 - lon1) * .pi / 180
        let a = sin(dLat / 2) * sin(dLat / 2) +
            cos(lat1 * .pi / 180) * cos(lat2 * .pi / 180) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * r * atan2(sqrt(a), sqrt(1 - a))
    }
}
