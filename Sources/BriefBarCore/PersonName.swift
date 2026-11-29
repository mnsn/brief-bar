import Foundation

/// People's names, as compact lines show them.
public enum PersonName {
    /// "Sam" from "Sam Rivera", and from "Rivera, Sam"; a GitHub login, such as "priya", as it is.
    public static func first(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        // Names like "Rivera, Sam" put the first name last.
        if let comma = trimmed.firstIndex(of: ",") {
            let rest = trimmed[trimmed.index(after: comma)...].trimmingCharacters(in: .whitespaces)
            if let first = rest.split(separator: " ").first { return String(first) }
        }
        return trimmed.split(separator: " ").first.map(String.init) ?? trimmed
    }
}
