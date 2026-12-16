import Foundation
import Testing
@testable import CopilotCore

@Suite struct SessionLightsTests {
    private func session(
        _ id: String, _ phase: DisplayPhase, _ reason: StatusReason, at seconds: TimeInterval
    ) -> SessionSnapshot {
        SessionSnapshot(
            id: id, name: id, isChat: false, phase: phase, reason: reason, headline: reason.headline, choices: [],
            since: t(seconds)
        )
    }

    /// As each session ends, how it ended shows on the side buttons, and the ones before it move to the scroll wheel,
    /// then the logo, till a newer end pushes them off: one that's idle now, as you cleared it, still counts by when it
    /// ended.
    @Test func eachEndMovesTheOnesBeforeItToTheWheelThenTheLogo() {
        let a = session("a", .stopped, .failed, at: 10)
        #expect(SessionLights([a]) == SessionLights(wheel: .off, logo: .off, side: .stopped))
        let b = session("b", .done, .finished, at: 20)
        #expect(SessionLights([b, a]) == SessionLights(wheel: .stopped, logo: .off, side: .finished))
        let c = session("c", .stopped, .failed, at: 30)
        #expect(SessionLights([a, c, b]) == SessionLights(wheel: .finished, logo: .stopped, side: .stopped))
        let d = session("d", .idle, .finished, at: 40)
        #expect(SessionLights([a, b, c, d]) == SessionLights(wheel: .stopped, logo: .finished, side: .finished))
    }

    /// While a session runs, the side buttons say so, and the scroll wheel and the logo show the last two to end; one
    /// that was interrupted or stopped responding counts as stopped.
    @Test func whileOneRunsTheWheelAndTheLogoShowTheLastTwoToEnd() {
        let sessions = [
            session("a", .done, .finished, at: 10), session("b", .stopped, .interrupted, at: 20),
            session("c", .stopped, .unresponsive, at: 30), session("d", .running, .working, at: 40),
        ]
        #expect(SessionLights(sessions) == SessionLights(wheel: .stopped, logo: .stopped, side: .running))
    }

    /// A session that needs you lights all three, whatever the others do; and with no sessions, nothing's lit.
    @Test func aSessionThatNeedsYouLightsAllThree() {
        let sessions = [
            session("a", .done, .finished, at: 10), session("b", .running, .working, at: 20),
            session("c", .needsYou, .question, at: 30),
        ]
        #expect(SessionLights(sessions) == SessionLights(wheel: .needsYou, logo: .needsYou, side: .needsYou))
        #expect(SessionLights([]) == SessionLights(wheel: .off, logo: .off, side: .off))
    }
}
