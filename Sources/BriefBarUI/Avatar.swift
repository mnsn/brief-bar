import BriefBarCore
import SwiftUI

/// A person's initials on a circle of a color that's always the same for them; a dashed circle for nobody.
package struct Avatar: View {
    let name: String?
    var size: CGFloat = 20
    /// Rings the avatar in the accent color: it's you.
    var isMe = false
    @Environment(\.textScale) private var textScale

    package init(name: String?, size: CGFloat = 20, isMe: Bool = false) {
        self.name = name
        self.size = size
        self.isMe = isMe
    }

    private static let palette: [Color] = [
        Color(red: 0.36, green: 0.55, blue: 0.98), Color(red: 0.62, green: 0.42, blue: 0.95), Color(red: 0.93, green: 0.40, blue: 0.62),
        Color(red: 0.97, green: 0.56, blue: 0.27), Color(red: 0.20, green: 0.70, blue: 0.68), Color(red: 0.35, green: 0.70, blue: 0.40),
        Color(red: 0.48, green: 0.50, blue: 0.85), Color(red: 0.80, green: 0.50, blue: 0.30),
    ]

    package var body: some View {
        ZStack {
            if let name, !name.isEmpty {
                Circle().fill(Self.color(for: name).gradient)
                Text(Self.initials(name))
                    .font(size: size * 0.42, weight: .semibold, design: .rounded)
                    .foregroundStyle(.white)
            } else {
                Circle()
                    .strokeBorder(Color.secondary.opacity(0.6), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
                Image(systemName: "person.fill")
                    .font(size: size * 0.45)
                    .foregroundStyle(.secondary)
            }
        }
        // As big as its initials, which follow the text size.
        .frame(width: size * textScale, height: size * textScale)
        .overlay {
            if isMe {
                Circle().strokeBorder(Color.accentColor, lineWidth: 1.5).padding(-2.5)
            }
        }
        .help(name ?? "Unassigned")
        .accessibilityLabel(name ?? "Unassigned")
    }

    /// "SR" for "Sam Rivera" and "Rivera, Sam"; parts that aren't words, such as "(Contractor)", don't count. A name
    /// with no words, such as the GitHub login "123dev", counts its parts that start with a digit: "1".
    package static func initials(_ name: String) -> String {
        let parts: [Substring]
        if let comma = name.firstIndex(of: ",") {
            parts = name[name.index(after: comma)...].split(separator: " ") + name[..<comma].split(separator: " ")
        } else {
            parts = name.split(separator: " ")
        }
        let words = parts.filter { $0.first?.isLetter == true }
        let counted = words.isEmpty ? parts.filter { $0.first?.isNumber == true } : words
        let letters = [counted.first, counted.count > 1 ? counted.last : nil].compactMap { $0?.first }
        return String(letters).uppercased()
    }

    /// The same color for the same name, every time (Swift's `hashValue` changes between launches).
    package static func color(for name: String) -> Color {
        let sum = name.unicodeScalars.reduce(UInt32(7)) { ($0 &* 31) &+ $1.value }
        return palette[Int(sum % UInt32(palette.count))]
    }
}

/// Whose a pull request that isn't yours is, where it shows with yours: its author's avatar and first name, "Jordan", with
/// their whole name in the avatar's tooltip. Its row or card says "By Jordan Lee" with the rest of what it says to VoiceOver
/// and in its tooltip (`spoken`).
package struct AuthorTag: View {
    let name: String
    /// Its first name's size; the avatar is a little bigger.
    var size: CGFloat = 11.5
    /// Its first name beside the avatar: off where there's room for the avatar alone.
    var showsName = true
    @Environment(\.textScale) private var textScale

    package init(_ name: String, size: CGFloat = 11.5, showsName: Bool = true) {
        self.name = name
        self.size = size
        self.showsName = showsName
    }

    private var avatarSize: CGFloat { size + 2 }

    package var body: some View {
        Group {
            if showsName {
                // The first name's baselines are the tag's, so it lines up with the words beside it.
                Text(PersonName.first(name))
                    .font(size: size)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .padding(.leading, (avatarSize + 3) * textScale)
                    .overlay(alignment: .leading) { Avatar(name: name, size: avatarSize) }
            } else {
                Avatar(name: name, size: avatarSize)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.spoken(name))
    }

    /// Whose it is, for VoiceOver and tooltips: "By Jordan Lee".
    package static func spoken(_ name: String) -> String { "By \(name)" }
}
