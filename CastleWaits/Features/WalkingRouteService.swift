import Foundation
import MapKit

enum WalkingRouteService {
    static func plan(
        from origin: GeoCoordinate,
        to destination: GeoCoordinate,
        rideName: String,
        land: String
    ) async -> WalkingRoutePlan {
        let fallback = WalkingRouteFallback.plan(
            from: origin,
            to: destination,
            rideName: rideName,
            land: land
        )
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: origin.clCoordinate))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: destination.clCoordinate))
        request.transportType = .walking
        request.requestsAlternateRoutes = false

        do {
            let response = try await MKDirections(request: request).calculate()
            guard let route = response.routes.first, route.distance > 0 else {
                return fallback
            }
            let coords = route.polyline.coordinates.map {
                GeoCoordinate(latitude: $0.latitude, longitude: $0.longitude)
            }
            let steps = route.steps.enumerated().compactMap { index, step -> WalkingStep? in
                let instruction = step.instructions.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !instruction.isEmpty else { return nil }
                return WalkingStep(
                    id: "mk-\(index)",
                    instruction: instruction,
                    distanceMeters: step.distance
                )
            }
            return WalkingRoutePlan(
                coordinates: coords.isEmpty ? fallback.coordinates : coords,
                distanceMeters: route.distance,
                expectedTravelTime: route.expectedTravelTime,
                steps: steps.isEmpty ? fallback.steps : steps,
                isFallback: false
            )
        } catch {
            return fallback
        }
    }
}

extension GeoCoordinate {
    var clCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

extension MKPolyline {
    var coordinates: [CLLocationCoordinate2D] {
        var coords = Array(repeating: kCLLocationCoordinate2DInvalid, count: pointCount)
        getCoordinates(&coords, range: NSRange(location: 0, length: pointCount))
        return coords
    }
}
