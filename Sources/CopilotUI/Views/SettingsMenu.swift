import BriefBarCore
import BriefBarUI
import CopilotCore
import SwiftUI

/// The gear menu in the popover.
struct SettingsMenuContent: View {
    var body: some View {
        SourceMenuContent()
        Divider()
        AppMenuItems(source: .copilot)
    }
}

/// A way to open Copilot, when it's on this Mac: in the gear menu, and in a widget's context menu. Its settings are in
/// Settings.
struct SourceMenuContent: View {
    @EnvironmentObject private var store: SessionStore

    var body: some View {
        if store.appInstalled {
            Button("Open GitHub Copilot") { CopilotApp.activate() }
        }
    }
}

/// Copilot's own settings, on its page in Settings, each with what it does for you.
struct CopilotSettings: View {
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        Picker(selection: $settings.keepEndedMinutes) {
            ForEach(AppSettings.keepEndedChoices, id: \.minutes) { Text($0.title).tag($0.minutes) }
        } label: {
            Text("Keep Finished Sessions For")
            Text("How long finished and stopped sessions stay listed, unless you clear them.")
        }
        .pickerStyle(.menu)

        SettingToggle(
            "Move Viewed Sessions to Idle",
            caption: "Moves a finished or stopped session to Idle once you've opened it.",
            info: "Hide finished and stopped sessions after you open them or view them in Copilot. Off keeps them until Clear or the retention time expires.",
            isOn: $settings.moveViewedToIdle
        )
        SettingToggle(
            "Show Relayed Questions Once",
            caption: "Shows a question one session relays for another once, where you answer it.",
            info: "When a session that coordinates another asks you that session's question or plan, show it once, on the coordinating session, where you answer it. Off shows both.",
            isOn: $settings.showRelayedQuestionsOnce
        )
        SettingToggle(
            "Nest Sessions Under Their Parents",
            caption: "Shows a session that another one started under it, as Copilot's sidebar does.",
            info: "Show a session that another session started under it, indented, as the Copilot app's sidebar does, when both are in the same group. Elsewhere, a ↳ tag names the session that started it and opens it. Off lists each session on its own.",
            isOn: $settings.nestSessions
        )
        SettingToggle(
            "Show Context Usage", caption: "Shows how full each session's context window is.", isOn: $settings.showContextUsage
        )
        SettingToggle(
            "Show Sessions on a Razer Naga",
            caption: "Lights a Razer Naga Trinity by what your sessions do.",
            info: "While BriefBar runs, sets a Razer Naga Trinity's lights: all of them in Needs You's color, yellow at first, while a session needs you. Otherwise the side buttons show Running's, blue, while a session runs, else Finished's or Stopped's, green or red, for how the latest session to end ended, and the ones that ended before it move to the scroll wheel, then the logo. It needs no permission, does nothing without the mouse, and turns the lights off when you turn this off or quit: unplug the mouse and plug it in again for its own lighting.",
            isOn: $settings.showOnRazerNaga
        )
        if settings.showOnRazerNaga {
            NagaColorRow(
                title: "Needs You", caption: "All three lights, while a session needs you.",
                color: $settings.nagaPalette.needsYou
            )
            NagaColorRow(
                title: "Running", caption: "The side buttons, while a session runs.", color: $settings.nagaPalette.running
            )
            NagaColorRow(
                title: "Finished", caption: "A session that finished, on the side buttons, then the scroll wheel, then the logo.",
                color: $settings.nagaPalette.finished
            )
            NagaColorRow(
                title: "Stopped", caption: "A session that failed, was interrupted or stopped responding, the same way.",
                color: $settings.nagaPalette.stopped
            )
            if settings.nagaPalette != NagaPalette() {
                Button("Reset Colors") { settings.nagaPalette = NagaPalette() }
            }
        }
    }
}

/// A color the Razer Naga shows a state in, from the Mac's color panel.
private struct NagaColorRow: View {
    let title: String
    let caption: String
    @Binding var color: NagaColors.Color

    var body: some View {
        SettingRow(title, caption: caption) {
            ColorPicker(title, selection: picked, supportsOpacity: false)
                .labelsHidden()
        }
    }

    private var picked: Binding<Color> {
        Binding {
            Color(.sRGB, red: Double(color.red) / 255, green: Double(color.green) / 255, blue: Double(color.blue) / 255)
        } set: { picked in
            guard let rgb = NSColor(picked).usingColorSpace(.sRGB) else { return }
            func byte(_ component: CGFloat) -> UInt8 { UInt8((min(max(component, 0), 1) * 255).rounded()) }
            color = NagaColors.Color(
                red: byte(rgb.redComponent), green: byte(rgb.greenComponent), blue: byte(rgb.blueComponent)
            )
        }
    }
}
