import Foundation

enum NameNormalizer {
    static func normalize(_ raw: String) -> String {
        var value = raw.lowercased()
        let replacements: [(String, String)] = [
            ("™", ""), ("®", ""), ("©", ""),
            ("–", "-"), ("—", "-"), ("−", "-"),
            ("’", "'"), ("‘", "'"), ("“", "\""), ("”", "\""),
            ("&", " and "),
            ("~", " "),
            (".", " "),
            (",", " "),
            (":", " "),
            ("!", " "),
            ("?", " "),
            ("/", " "),
            ("-", " "),
            ("\"", " ")
        ]
        for (from, to) in replacements {
            value = value.replacingOccurrences(of: from, with: to)
        }
        let allowed = CharacterSet.alphanumerics.union(.whitespaces)
        value = String(value.unicodeScalars.map { allowed.contains($0) ? Character($0) : " " })
        let collapsed = value
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
        return collapsed
    }

    static func isSingleRiderListing(_ name: String) -> Bool {
        normalize(name).hasSuffix(" single rider")
    }

    static func strippingSingleRider(_ name: String) -> String {
        let normalized = normalize(name)
        if normalized.hasSuffix(" single rider") {
            return String(normalized.dropLast(" single rider".count))
        }
        return normalized
    }
}
