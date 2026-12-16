import AzureDevOpsUI
import BriefBarCore
import BriefBarUI
import CopilotUI
import GitHubUI
import TeamsUI

/// Every source BriefBar has, in the order Settings lists them. Creating one reads nothing: a source
/// starts only while it's on.
@MainActor
enum SourceCatalog {
    /// - Parameters:
    ///   - chats: how Azure DevOps reads Notification Center for pull requests sent in chats: only the app itself
    ///     passes it, never `--render` or the demo.
    ///   - mouse: the Razer Naga Trinity whose lights Copilot's sessions show, with Show Sessions on a Razer Naga on:
    ///     only the app itself passes it, too.
    static func sources(
        services: AppServices, chats: ChatReading = .inert, mouse: (any NagaLighting)? = nil
    ) -> [any BriefBarSource] {
        [
            TeamsSource(services: services), AzureDevOpsSource(services: services, chats: chats),
            CopilotSource(services: services, mouse: mouse), GitHubSource(services: services),
        ]
    }

    /// Each source's command-line modes.
    static let commandLines: [any SourceCommandLine.Type] = [
        TeamsCommandLine.self, AzureDevOpsCommandLine.self, CopilotCommandLine.self, GitHubCommandLine.self,
    ]
}
