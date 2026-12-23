import Foundation

enum AppVersion {
    static let fallbackShortVersion = "1.1.0"
    static let fallbackBuild = "11"

    static func display(shortVersion: String?, build: String?) -> String {
        let version = sanitized(shortVersion) ?? fallbackShortVersion
        let buildNumber = sanitized(build) ?? fallbackBuild
        return "v\(version) (\(buildNumber))"
    }

    static func fromBundle(_ bundle: Bundle = .main) -> String {
        display(
            shortVersion: bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
                ?? bundle.infoDictionary?["CFBundleShortVersionString"] as? String,
            build: bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String
                ?? bundle.infoDictionary?["CFBundleVersion"] as? String
        )
    }

    private static func sanitized(_ value: String?) -> String? {
        guard let value else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
