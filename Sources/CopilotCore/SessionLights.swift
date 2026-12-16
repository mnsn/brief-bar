import Foundation

/// What a Razer Naga Trinity's three lights show of the sessions, with Show Sessions on a Razer Naga on: all three that
/// a session needs you, while any does. Otherwise the side buttons show that sessions run, while any does, else how the
/// latest session to end ended; and the scroll wheel, then the logo, how the ones before it ended. A session counts by
/// its latest turn, so one that ended and runs again counts again only once it ends; and one that's idle, once Keep
/// Finished Sessions For has passed or you cleared it, keeps counting until newer ends push it off.
public struct SessionLights: Sendable, Equatable {
    public enum Light: Sendable, Equatable {
        case off
        /// A session asked a question, has a plan for you to review, or waits for your permission.
        case needsYou
        /// A session runs a turn.
        case running
        /// A session's turn ended normally.
        case finished
        /// A session's turn failed, was interrupted, or stopped responding.
        case stopped
    }

    public var wheel: Light
    public var logo: Light
    public var side: Light

    public init(wheel: Light, logo: Light, side: Light) {
        self.wheel = wheel
        self.logo = logo
        self.side = side
    }

    public init(_ sessions: [SessionSnapshot]) {
        guard !sessions.contains(where: { $0.phase == .needsYou }) else {
            self.init(wheel: .needsYou, logo: .needsYou, side: .needsYou)
            return
        }
        let ended = sessions.compactMap { session -> (session: SessionSnapshot, light: Light)? in
            switch session.reason {
            case .finished: (session, .finished)
            case .failed, .interrupted, .unresponsive: (session, .stopped)
            default: nil
            }
        }
        let latestFirst = ended.sorted { lhs, rhs in
            let lhsDate = lhs.session.since ?? .distantPast, rhsDate = rhs.session.since ?? .distantPast
            return lhsDate != rhsDate ? lhsDate > rhsDate : lhs.session.id < rhs.session.id
        }
        var lights = sessions.contains { $0.phase == .running } ? [Light.running] : []
        lights += latestFirst.prefix(3).map(\.light)
        lights += Array(repeating: .off, count: max(3 - lights.count, 0))
        self.init(wheel: lights[1], logo: lights[2], side: lights[0])
    }
}
