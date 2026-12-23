import Foundation

enum ParkID: String, Codable, CaseIterable, Hashable, Sendable {
    case disneyland = "DL"
    case californiaAdventure = "DCA"

    var displayName: String {
        switch self {
        case .disneyland: return "Disneyland Park"
        case .californiaAdventure: return "Disney California Adventure"
        }
    }

    var shortName: String {
        switch self {
        case .disneyland: return "Disneyland"
        case .californiaAdventure: return "DCA"
        }
    }

    var themeParksEntityID: String {
        switch self {
        case .disneyland: return ThemeParksIDs.disneylandPark
        case .californiaAdventure: return ThemeParksIDs.californiaAdventure
        }
    }

    var queueTimesParkID: Int {
        switch self {
        case .disneyland: return 16
        case .californiaAdventure: return 17
        }
    }

    static func fromThemeParksParkID(_ id: String?) -> ParkID? {
        switch id {
        case ThemeParksIDs.disneylandPark: return .disneyland
        case ThemeParksIDs.californiaAdventure: return .californiaAdventure
        default: return nil
        }
    }
}

enum ThemeParksIDs {
    static let resortDestination = "bfc89fd6-314d-44b4-b89e-df1a89cf991e"
    static let disneylandPark = "7340550b-c14d-4def-80bb-acdb51d49a66"
    static let californiaAdventure = "832fcd51-ea19-4e77-85c7-75d5843b127c"
}

enum RideStatus: String, Codable, CaseIterable, Hashable, Sendable {
    case operating = "OPERATING"
    case down = "DOWN"
    case closed = "CLOSED"
    case refurbishment = "REFURBISHMENT"
    case unknown = "UNKNOWN"

    var displayName: String {
        switch self {
        case .operating: return "Operating"
        case .down: return "Down"
        case .closed: return "Closed"
        case .refurbishment: return "Refurbishment"
        case .unknown: return "Unknown"
        }
    }

    /// Operating first, then Down, Closed, Refurbishment.
    var sortRank: Int {
        switch self {
        case .operating: return 0
        case .down: return 1
        case .closed: return 2
        case .refurbishment: return 3
        case .unknown: return 4
        }
    }

    var isOpenLike: Bool { self == .operating }
}

enum DataSource: String, Codable, Hashable, Sendable {
    case themeParksWiki = "ThemeParks.wiki"
    case queueTimes = "Queue-Times.com"
    case merged = "Merged"
    case sample = "Sample"
}

enum WaitBand: String, Hashable, Sendable {
    case short, medium, long, unknown

    static func band(for minutes: Int?) -> WaitBand {
        guard let minutes else { return .unknown }
        if minutes <= 20 { return .short }
        if minutes <= 45 { return .medium }
        return .long
    }
}

struct LightningLaneInfo: Hashable, Codable, Sendable {
    var kind: Kind
    var state: String?
    var returnStart: Date?
    var returnEnd: Date?
    var priceFormatted: String?

    enum Kind: String, Codable, Hashable, Sendable {
        case multiPass
        case individual
    }

    var isAvailable: Bool {
        (state ?? "").uppercased() == "AVAILABLE"
    }
}

struct HeightRequirement: Hashable, Codable, Sendable {
    /// Minimum inches required. `nil` means any height.
    var minimumInches: Int?
    var centimeters: Int?
    var badge: String
    var groupTitle: String
    var notes: String?

    static let any = HeightRequirement(
        minimumInches: nil,
        centimeters: nil,
        badge: "Any",
        groupTitle: "Any Height",
        notes: nil
    )

    var sortInches: Int { minimumInches ?? 0 }

    func riderMeets(_ riderInches: Int?) -> Bool {
        guard let riderInches else { return true }
        guard let minimumInches else { return true }
        return riderInches >= minimumInches
    }
}

struct Ride: Identifiable, Hashable, Sendable {
    var id: String
    var name: String
    var park: ParkID
    var land: String
    var status: RideStatus
    var standbyWaitMinutes: Int?
    var singleRiderWaitMinutes: Int?
    var hasSingleRider: Bool
    var lightningLane: LightningLaneInfo?
    var height: HeightRequirement
    var lastUpdated: Date?
    var themeParksLastUpdated: Date?
    var queueTimesLastUpdated: Date?
    var themeParksStatus: RideStatus?
    var queueTimesIsOpen: Bool?
    var themeParksWaitMinutes: Int?
    var queueTimesWaitMinutes: Int?
    var winningSource: DataSource
    var wikipediaTitle: String?
    var fallbackImageURL: URL?
    var isFavorite: Bool = false
    var latitude: Double? = nil
    var longitude: Double? = nil

    var coordinate: GeoCoordinate? {
        CoordinateCatalog.coordinate(for: self)
    }

    var matchKey: String {
        "\(park.rawValue)|\(NameNormalizer.normalize(name))"
    }
}

struct ParkHours: Hashable, Codable, Sendable {
    var park: ParkID
    var date: String
    var openingTime: Date?
    var closingTime: Date?
    var scheduleType: String?

    var isOperatingDay: Bool {
        (scheduleType ?? "OPERATING").uppercased() == "OPERATING"
    }
}

struct SourceTimestamps: Hashable, Sendable {
    var themeParksWiki: Date?
    var queueTimes: Date?
}

struct ParkSnapshot: Hashable, Sendable {
    var rides: [Ride]
    var hours: [ParkHours]
    var fetchedAt: Date
    var sourceTimestamps: SourceTimestamps
    var themeParksAvailable: Bool
    var queueTimesAvailable: Bool
    var isOfflineSample: Bool
    var lastError: String?
}

enum ParkFilter: String, CaseIterable, Identifiable, Hashable, Sendable {
    case both, disneyland, californiaAdventure

    var id: String { rawValue }

    var title: String {
        switch self {
        case .both: return "Both Parks"
        case .disneyland: return "Disneyland"
        case .californiaAdventure: return "DCA"
        }
    }

    func matches(_ park: ParkID) -> Bool {
        switch self {
        case .both: return true
        case .disneyland: return park == .disneyland
        case .californiaAdventure: return park == .californiaAdventure
        }
    }
}

enum RideSort: String, CaseIterable, Identifiable, Hashable, Sendable {
    case waitAscending
    case waitDescending
    case nameAscending
    case walkTimeAscending
    case status

    var id: String { rawValue }

    var title: String {
        switch self {
        case .waitAscending: return "Wait Time (Shortest → Longest)"
        case .waitDescending: return "Wait Time (Longest → Shortest)"
        case .nameAscending: return "Name (A → Z)"
        case .walkTimeAscending: return "Nearest / Walk Time"
        case .status: return "Status (Operating first)"
        }
    }
}

enum RideGrouping: String, CaseIterable, Identifiable, Hashable, Sendable {
    case none
    case height
    case park
    case status

    var id: String { rawValue }

    var title: String {
        switch self {
        case .none: return "None"
        case .height: return "Height Requirement"
        case .park: return "Park"
        case .status: return "Status"
        }
    }
}

enum StatusFilter: String, CaseIterable, Identifiable, Hashable, Sendable {
    case all
    case openOnly
    case downAndClosed
    case refurbishment

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "All"
        case .openOnly: return "Open Only"
        case .downAndClosed: return "Down & Closed"
        case .refurbishment: return "Refurbishment"
        }
    }

    func matches(_ status: RideStatus) -> Bool {
        switch self {
        case .all: return true
        case .openOnly: return status == .operating
        case .downAndClosed: return status == .down || status == .closed
        case .refurbishment: return status == .refurbishment
        }
    }
}

enum RiderHeightFilter: String, CaseIterable, Identifiable, Hashable, Sendable {
    case all
    case anyHeightOnly
    case upTo32
    case upTo35
    case upTo38
    case upTo40
    case upTo42
    case upTo46
    case inches48Plus

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "All"
        case .anyHeightOnly: return "Any Height Only"
        case .upTo32: return "Up to 32\""
        case .upTo35: return "Up to 35\""
        case .upTo38: return "Up to 38\""
        case .upTo40: return "Up to 40\""
        case .upTo42: return "Up to 42\""
        case .upTo46: return "Up to 46\""
        case .inches48Plus: return "48\"+"
        }
    }

    /// Maximum ride minimum a child of this selection can board.
    /// `nil` rider cap means no filtering; `0` means any-height only.
    var maximumRideMinimumInches: Int? {
        switch self {
        case .all: return nil
        case .anyHeightOnly: return 0
        case .upTo32: return 32
        case .upTo35: return 35
        case .upTo38: return 38
        case .upTo40: return 40
        case .upTo42: return 42
        case .upTo46: return 46
        case .inches48Plus: return 48
        }
    }

    func matches(_ height: HeightRequirement) -> Bool {
        guard let cap = maximumRideMinimumInches else { return true }
        if cap == 0 { return height.minimumInches == nil }
        if self == .inches48Plus { return true }
        return height.sortInches <= cap
    }
}

struct RideSection: Identifiable, Hashable, Sendable {
    var id: String
    var title: String
    var rides: [Ride]
}
