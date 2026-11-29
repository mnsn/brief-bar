import Testing
@testable import BriefBarUI

/// An avatar's initials, from a person's name or a GitHub login.
@MainActor
struct AvatarTests {
    /// Words make the initials, whatever else a name has; a GitHub login with none, such as "123dev", shows its first
    /// digit rather than an empty circle.
    @Test(arguments: [("Sam Rivera 2", "SR"), ("Rivera, Sam (Contractor)", "SR"), ("123dev", "1")])
    func initials(_ name: String, _ expected: String) {
        #expect(Avatar.initials(name) == expected)
    }
}
