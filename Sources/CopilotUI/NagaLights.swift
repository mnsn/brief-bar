import BriefBarUI
import Combine
import CopilotCore
import Foundation

/// Show Sessions on a Razer Naga: the sessions on a Razer Naga Trinity's lights (`SessionLights`), as they change,
/// while it's on. Only the app itself has a mouse to light: the demo, `--render` and tests have none.
@MainActor
final class NagaLights {
    private let mouse: (any NagaLighting)?
    private let settings: AppSettings
    private let store: SessionStore
    /// What the mouse was told last, while it shows the sessions.
    private var shown: NagaColors?
    private var observers: Set<AnyCancellable> = []

    init(mouse: (any NagaLighting)?, settings: AppSettings, store: SessionStore) {
        self.mouse = mouse
        self.settings = settings
        self.store = store
    }

    func start() {
        guard mouse != nil, observers.isEmpty else { return }
        // After the change: a @Published value emits before it's set.
        store.$sessions.map { _ in () }
            .merge(with: store.$hasLoaded.map { _ in () }, settings.$showOnRazerNaga.map { _ in () })
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in MainActor.assumeIsolated { self?.update() } }
            .store(in: &observers)
    }

    /// Stops, and turns the mouse's lights off if they showed the sessions, before it returns: as Copilot is turned
    /// off, or BriefBar quits.
    func stop() {
        observers.removeAll()
        turnOff()
    }

    private func update() {
        guard let mouse, settings.showOnRazerNaga, store.hasLoaded else { return turnOff() }
        let colors = NagaColors(SessionLights(store.sessions))
        guard colors != shown else { return }
        shown = colors
        mouse.show(colors)
    }

    private func turnOff() {
        guard shown != nil else { return }
        shown = nil
        mouse?.turnOff()
    }
}

extension NagaColors {
    init(_ lights: SessionLights) {
        self.init(
            wheel: lights.wheel.color(onWheel: true), logo: lights.logo.color(onWheel: false),
            side: lights.side.color(onWheel: false)
        )
    }
}

extension SessionLights.Light {
    /// Yellow while a session needs you, blue while one runs, green for one that finished, red for one that stopped, as
    /// they look on the Trinity: with all the green the scroll wheel's yellow takes, the logo's and the side buttons'
    /// look lime, and the blue, only ever on the side buttons, looks purple without a little green.
    func color(onWheel: Bool) -> NagaColors.Color {
        switch self {
        case .off: .off
        case .needsYou: NagaColors.Color(red: 255, green: onWheel ? 255 : 150, blue: 0)
        case .running: NagaColors.Color(red: 0, green: 18, blue: 255)
        case .finished: NagaColors.Color(red: 0, green: 255, blue: 0)
        case .stopped: NagaColors.Color(red: 255, green: 0, blue: 0)
        }
    }
}
