import Engine
import SwiftUI

struct PendingApproval: Identifiable {
    static let readingTime = Duration.milliseconds(600)

    let id: UUID
    let shownAt = ContinuousClock.now
    let title: String
    let call: HostCall
    private let readingTime: Duration
    let decide: @MainActor (Bool) -> Void

    init(
        id: UUID, title: String, call: HostCall, readingTime: Duration = Self.readingTime,
        decide: @escaping @MainActor (Bool) -> Void
    ) {
        self.id = id
        self.title = title
        self.call = call
        self.readingTime = readingTime
        self.decide = decide
    }

    var canBeApprovedAt: ContinuousClock.Instant { shownAt + readingTime }

    @MainActor
    func approve(at time: ContinuousClock.Instant = .now) {
        guard time >= canBeApprovedAt else { return }
        decide(true)
    }

    var details: [(name: String, value: String)] {
        guard let members = call.input.object else { return [("input", shownText(call.input))] }
        return members.sorted { $0.key < $1.key }.map { ($0.key, shownText($0.value)) }
    }

    private func shownText(_ value: JSONValue) -> String {
        guard let text = value.string, !text.isEmpty, !text.contains(where: \.isNewline) else { return value.text() }
        return text
    }
}

@MainActor
@Observable
final class ApprovalDesk {
    private(set) var pending: PendingApproval?

    init() {}

    func ask(about call: HostCall, title: String) async -> Bool {
        let id = UUID()
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                pending?.decide(false)
                guard !Task.isCancelled else {
                    continuation.resume(returning: false)
                    return
                }
                pending = PendingApproval(id: id, title: title, call: call) { [weak self] decision in
                    guard let self, pending?.id == id else { return }
                    pending = nil
                    continuation.resume(returning: decision)
                }
            }
        } onCancel: {
            Task { @MainActor in
                guard let pending, pending.id == id else { return }
                pending.decide(false)
            }
        }
    }

    func declinePending() {
        pending?.decide(false)
    }
}

private let maximumDetailsHeight: CGFloat = 200

struct ApprovalPanel: View {
    private let approval: PendingApproval
    @State private var canApprove = false
    @State private var detailsHeight: CGFloat = 1
    @State private var hasSeenTheEnd = false

    init(approval: PendingApproval) {
        self.approval = approval
    }

    private var needsScrolling: Bool { detailsHeight > maximumDetailsHeight }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Allow this action?", systemImage: "hand.raised.fill")
                .font(.headline)
            Text(approval.title)
                .font(.subheadline)
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(approval.details, id: \.name) { detail in
                        LabeledContent(detail.name, value: detail.value)
                            .font(.callout)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { detailsHeight = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: min(max(detailsHeight, 1), maximumDetailsHeight))
            .onScrollGeometryChange(for: Bool.self) { $0.visibleRect.maxY >= $0.contentSize.height - 1 } action: { _, isAtTheEnd in
                hasSeenTheEnd = hasSeenTheEnd || isAtTheEnd
            }
            if needsScrolling, !hasSeenTheEnd {
                Label("Scroll to the end to approve", systemImage: "arrow.down")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { approval.decide(false) }
                    .buttonStyle(.bordered)
                Button("Approve") { approval.approve() }
                    .buttonStyle(.borderedProminent)
                    .disabled(!canApprove || needsScrolling && !hasSeenTheEnd)
            }
        }
        .padding(16)
        .frame(maxWidth: 420)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(.secondary.opacity(0.25), lineWidth: 1))
        .shadow(color: .black.opacity(0.15), radius: 16, y: 6)
        .task {
            try? await Task.sleep(until: approval.canBeApprovedAt, clock: .continuous)
            canApprove = true
        }
    }
}
