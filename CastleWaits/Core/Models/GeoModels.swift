import Foundation

struct GeoCoordinate: Hashable, Codable, Sendable {
    var latitude: Double
    var longitude: Double

    static func isValid(latitude: Double, longitude: Double) -> Bool {
        latitude.isFinite && longitude.isFinite
            && (-90...90).contains(latitude)
            && (-180...180).contains(longitude)
            && !(latitude == 0 && longitude == 0)
    }

    var isValid: Bool {
        Self.isValid(latitude: latitude, longitude: longitude)
    }
}

enum DisneylandResortGeometry {
    /// Approximate centroid of the Disneyland Resort esplanade / park pair.
    static let center = GeoCoordinate(latitude: 33.808666, longitude: -117.918955)
    static let disneylandCenter = GeoCoordinate(latitude: 33.8121, longitude: -117.91895)
    static let californiaAdventureCenter = GeoCoordinate(latitude: 33.8066, longitude: -117.9196)

    /// Guests inside this radius get park-realistic walking times.
    static let nearResortRadiusMeters: Double = 2_400

    static let mainStreetHub = GeoCoordinate(latitude: 33.81205, longitude: -117.91898)
    static let galaxysEdge = GeoCoordinate(latitude: 33.81455, longitude: -117.92185)
    static let buenaVistaStreet = GeoCoordinate(latitude: 33.80772, longitude: -117.91895)
}

struct ThemeParksLocationDTO: Codable, Hashable, Sendable {
    var latitude: Double?
    var longitude: Double?

    var coordinate: GeoCoordinate? {
        guard let latitude, let longitude, GeoCoordinate.isValid(latitude: latitude, longitude: longitude) else {
            return nil
        }
        return GeoCoordinate(latitude: latitude, longitude: longitude)
    }
}
