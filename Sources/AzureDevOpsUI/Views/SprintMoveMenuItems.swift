import AzureDevOpsCore
import SwiftUI

/// What moves a work item of yours to another sprint, in its menus on My Work and the Sprint page (`SprintMoves`): Undo,
/// while it's the one you moved last; then Move to the sprint going on, and to the next, but for one in it already, as
/// BriefBar read it within the hour, which ask you to confirm first. Nothing for one that can't move.
struct SprintMoveMenuItems: View {
    let item: WorkItem
    /// Asks you to confirm a move, in the window you chose it in.
    let propose: (SprintMoves.Proposal) -> Void

    @EnvironmentObject private var moves: SprintMoves

    var body: some View {
        if let undo = moves.undoable, undo.key == item.key {
            Button("Undo: Move Back to \(SprintMoveText.menuPlace(undo.fromName))") { Task { await moves.undo() } }
                .disabled(moves.isBusy)
        }
        if moves.canMove(item) {
            if let current = moves.currentSprint {
                Button("Move to \(current)…") {
                    if let proposal = moves.propose(item) { propose(proposal) }
                }
                .disabled(moves.isBusy)
            }
            if !moves.isInNextSprint(item) {
                // Asks you once your team's next sprint is known, which is read now unless it was within the hour.
                Button("Move to Next Sprint…") {
                    Task {
                        if let found = await moves.proposeNext(item) { propose(found) }
                    }
                }
                .disabled(moves.isBusy)
            }
        }
    }
}
