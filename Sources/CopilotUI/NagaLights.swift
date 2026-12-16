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
        // After the change: a @Published value emits before it's set. Each session as it stands itself, so that how the
        // list nests them doesn't change the lights.
        store.$unnestedSessions.map { _ in () }
            .merge(
                with: store.$hasLoaded.map { _ in () }, settings.$showOnRazerNaga.map { _ in () },
                settings.$nagaPalette.map { _ in () }
            )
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
        let colors = NagaColors(SessionLights(store.unnestedSessions), palette: settings.nagaPalette)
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

/// The color each state shows in on the mouse, as you choose them for Show Sessions on a Razer Naga: yellow while a
/// session needs you, blue while one runs, green for one that finished and red for one that stopped, unless you chose
/// others.
struct NagaPalette: Equatable {
    var needsYou = NagaColors.Color(red: 255, green: 255, blue: 0)
    var running = NagaColors.Color(red: 0, green: 0, blue: 255)
    var finished = NagaColors.Color(red: 0, green: 255, blue: 0)
    var stopped = NagaColors.Color(red: 255, green: 0, blue: 0)

    subscript(light: SessionLights.Light) -> NagaColors.Color {
        switch light {
        case .off: .off
        case .needsYou: needsYou
        case .running: running
        case .finished: finished
        case .stopped: stopped
        }
    }

    /// From the preferences, where each color is six hex digits by its state's name: one that's missing, or can't be
    /// read, is its state's own.
    init(saved: [String: String] = [:]) {
        func color(_ name: String) -> NagaColors.Color? {
            guard let hex = saved[name], hex.count == 6, hex.allSatisfy(\.isHexDigit), let value = UInt32(hex, radix: 16)
            else { return nil }
            return NagaColors.Color(red: UInt8(value >> 16 & 0xFF), green: UInt8(value >> 8 & 0xFF), blue: UInt8(value & 0xFF))
        }
        needsYou = color("needsYou") ?? needsYou
        running = color("running") ?? running
        finished = color("finished") ?? finished
        stopped = color("stopped") ?? stopped
    }

    /// As the preferences keep it: only the colors you chose, for the states whose color isn't their own.
    var saved: [String: String] {
        let own = NagaPalette()
        let colors = [
            ("needsYou", needsYou, own.needsYou), ("running", running, own.running), ("finished", finished, own.finished),
            ("stopped", stopped, own.stopped),
        ]
        var saved: [String: String] = [:]
        for (name, color, ownColor) in colors where color != ownColor {
            saved[name] = String(format: "%02X%02X%02X", color.red, color.green, color.blue)
        }
        return saved
    }
}

extension NagaColors {
    init(_ lights: SessionLights, palette: NagaPalette) {
        self.init(wheel: palette[lights.wheel], logo: palette[lights.logo], side: palette[lights.side])
    }
}
