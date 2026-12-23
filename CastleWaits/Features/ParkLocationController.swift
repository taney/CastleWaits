import Combine
import CoreLocation
import Foundation
import SwiftUI

@MainActor
final class ParkLocationController: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var gpsCoordinate: GeoCoordinate?
    @Published private(set) var headingDegrees: Double?
    @Published private(set) var authorization: CLAuthorizationStatus
    @Published var simulatedAnchor: SimulatedParkAnchor = .off
    @Published private(set) var isNavigating = false

    private let manager = CLLocationManager()

    override init() {
        authorization = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 4
        manager.headingFilter = 8
        manager.pausesLocationUpdatesAutomatically = true
        if let raw = UserDefaults.standard.string(forKey: SettingsKeys.simulatedParkAnchor),
           let stored = SimulatedParkAnchor(rawValue: raw) {
            simulatedAnchor = stored
        }
    }

    var effectiveFix: LocationFix? {
        LocationContext.effectiveFix(
            gps: gpsCoordinate,
            headingDegrees: headingDegrees,
            simulated: simulatedAnchor
        )
    }

    var isOffSite: Bool {
        LocationContext.isOffSite(gps: gpsCoordinate)
    }

    var shouldOfferSimulation: Bool {
        LocationContext.shouldOfferSimulation(gps: gpsCoordinate, simulated: simulatedAnchor)
    }

    func start() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            manager.startUpdatingLocation()
            manager.startUpdatingHeading()
        default:
            break
        }
    }

    func setNavigating(_ navigating: Bool) {
        isNavigating = navigating
        manager.desiredAccuracy = navigating ? kCLLocationAccuracyBestForNavigation : kCLLocationAccuracyBest
        manager.distanceFilter = navigating ? 2 : 4
        if navigating {
            manager.startUpdatingLocation()
            manager.startUpdatingHeading()
        }
    }

    func setSimulatedAnchor(_ anchor: SimulatedParkAnchor) {
        simulatedAnchor = anchor
        UserDefaults.standard.set(anchor.rawValue, forKey: SettingsKeys.simulatedParkAnchor)
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            self.authorization = manager.authorizationStatus
            if manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways {
                manager.startUpdatingLocation()
                manager.startUpdatingHeading()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last, location.horizontalAccuracy >= 0 else { return }
        let coordinate = GeoCoordinate(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
        Task { @MainActor in
            self.gpsCoordinate = coordinate
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let heading = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        Task { @MainActor in
            self.headingDegrees = heading
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Keep the last known fix; the UI falls back to simulation when needed.
    }
}
