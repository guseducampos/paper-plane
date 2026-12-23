import PaperPlane
import SwiftUI

struct ShowcaseDetailStage: View {
    @ObservedObject var host: ShowcaseHost
    let demo: ShowcaseDemo

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()
            if host.streaming.isStreaming || !host.streaming.status.isEmpty {
                streamingBanner
                Divider()
            }
            stageBody
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .safeAreaInset(edge: .bottom) { approvalPanel }
                .animation(.snappy, value: host.pendingApproval?.id)
                .background(stageBackground)
        }
    }

    @ViewBuilder
    private var approvalPanel: some View {
        if let approval = host.pendingApproval {
            ApprovalPanel(approval: approval)
                .id(approval.id)
                .padding(16)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    private var stageBackground: some View {
        #if canImport(AppKit)
        Color(nsColor: .underPageBackgroundColor)
        #elseif canImport(UIKit)
        Color(uiColor: .systemGroupedBackground)
        #else
        Color.secondary.opacity(0.08)
        #endif
    }

    private var headerBar: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 8) {
                Image(systemName: demo.symbol)
                    .font(.headline)
                    .foregroundStyle(.tint)
                Text(demo.title)
                    .font(.headline)
                    .lineLimit(1)
                Spacer()
                if let timings = host.compileTimings {
                    Label(formatDuration(timings.parse + timings.resolve + timings.emit), systemImage: "bolt.fill")
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(.secondary.opacity(0.1), in: Capsule())
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(demo.badges, id: \.self) { badge in
                        Text(badge)
                            .font(.caption2)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(.secondary.opacity(0.14), in: Capsule())
                    }
                }
            }
            Text(demo.macOSFitNote)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(.bar)
    }

    private var streamingBanner: some View {
        HStack(spacing: 12) {
            if host.streaming.isStreaming {
                ProgressView()
                    .controlSize(.small)
            } else {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(host.streaming.status)
                    .font(.caption)
                    .bold()
                if !host.streaming.declaredNames.isEmpty {
                    Text("Declarations: \(host.streaming.declaredNames.joined(separator: ", "))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer()
            if host.streaming.totalBytes > 0 {
                ProgressView(
                    value: Double(host.streaming.streamedBytes),
                    total: Double(host.streaming.totalBytes)
                )
                .frame(width: 140)
                Text("\(host.streaming.streamedBytes)/\(host.streaming.totalBytes) B")
                    .font(.caption2)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(.blue.opacity(0.07))
    }

    @ViewBuilder
    private var stageBody: some View {
        if !host.diagnostics.isEmpty {
            diagnosticsView
        } else if let failure = host.runtimeFailure {
            runtimeFailureView(failure)
        } else {
            switch host.presentationStyle {
            case .window:
                windowPresentation
            case .chatCard:
                chatCardPresentation
            }
        }
    }

    private var windowPresentation: some View {
        Group {
            if let model = host.model {
                ProgramView(
                    model: model,
                    tokens: host.brandTheme.tokens,
                    cardSizing: .inlineCard,
                    openURL: { host.recordOpenURL($0) }
                )
                .id(model.serial)
                .transition(.opacity)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .background(cardSurface)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(.secondary.opacity(0.18), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.06), radius: 10, y: 3)
                #if os(iOS)
                .padding(10)
                #else
                .padding(18)
                #endif
            } else if !host.streamedSections.isEmpty {
                streamedSectionsView
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .background(cardSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(.secondary.opacity(0.18), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.06), radius: 10, y: 3)
                    #if os(iOS)
                    .padding(10)
                    #else
                    .padding(18)
                    #endif
            } else {
                streamingPlaceholder
            }
        }
    }

    private var chatCardPresentation: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Spacer(minLength: 90)
                    Text(demo.chatPrompt)
                        .font(.body)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 16))
                        .foregroundStyle(.white)
                }

                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "sparkles")
                        .font(.caption)
                        .foregroundStyle(.white)
                        .frame(width: 26, height: 26)
                        .background(Color.accentColor.gradient, in: Circle())

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Paper Plane Assistant • Live Interpreted Card")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        if !host.agentText.isEmpty {
                            Text(host.agentText.trimmingCharacters(in: .whitespacesAndNewlines))
                                .font(.body)
                                .textSelection(.enabled)
                        }

                        Group {
                            if let model = host.model {
                                ProgramView(
                                    model: model,
                                    tokens: host.brandTheme.tokens,
                                    cardSizing: .inlineCard,
                                    openURL: { host.recordOpenURL($0) }
                                )
                                .id(model.serial)
                                .transition(.opacity)
                            } else if !host.streamedSections.isEmpty {
                                streamedSectionsView
                            } else {
                                streamingPlaceholder
                                    .frame(height: 220)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .top)
                        #if os(macOS)
                        .frame(maxWidth: 520, alignment: .top)
                        #endif
                        .frame(minHeight: 260, alignment: .top)
                        .background(cardSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(.secondary.opacity(0.22), lineWidth: 1)
                        )
                        .shadow(color: .black.opacity(0.07), radius: 12, y: 4)
                        .animation(.spring(duration: 0.42, bounce: 0.16), value: host.streamedSections.map(\.id))
                    }
                    Spacer()
                }
                #if os(iOS)
                .padding(.trailing, 4)
                #endif

                ForEach(Array(host.chatFollowUps.enumerated()), id: \.offset) { index, prompt in
                    HStack {
                        Spacer(minLength: 90)
                        VStack(alignment: .trailing, spacing: 3) {
                            Text("Sent via Host.sendPrompt(_:)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Text(prompt)
                                .font(.body)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(Color.accentColor.opacity(0.88), in: RoundedRectangle(cornerRadius: 16))
                                .foregroundStyle(.white)
                        }
                    }
                    if let answer = host.agentAnswers[index] {
                        Text(answer)
                            .font(.body)
                            .textSelection(.enabled)
                            .frame(maxWidth: 520, alignment: .leading)
                            .padding(.leading, 36)
                    }
                }
            }
            #if os(iOS)
            .padding(12)
            #else
            .padding(22)
            #endif
        }
    }

    private var streamedSectionsView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(host.streamedSections) { section in
                    ProgramView(
                        model: section.model,
                        tokens: host.brandTheme.tokens,
                        cardSizing: .intrinsic,
                        openURL: { host.recordOpenURL($0) }
                    )
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .transition(
                        .asymmetric(
                            insertion: .opacity
                                .combined(with: .move(edge: .bottom))
                                .combined(with: .scale(scale: 0.97, anchor: .top)),
                            removal: .opacity
                        )
                    )
                }
                if host.streaming.isStreaming {
                    HStack(spacing: 8) {
                        ProgressView()
                            .controlSize(.small)
                        Text("Streaming next section...")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 2)
                    .transition(.opacity)
                }
            }
            .padding(18)
        }
        .animation(.spring(duration: 0.42, bounce: 0.16), value: host.streamedSections.map(\.id))
    }

    private var streamingPlaceholder: some View {
        VStack(spacing: 12) {
            ProgressView()
            Text(host.streaming.isStreaming ? "Streaming Swift source until ContentView completes..." : "Waiting for ContentView")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var cardSurface: Color {
        #if canImport(AppKit)
        Color(nsColor: .windowBackgroundColor)
        #elseif canImport(UIKit)
        Color(uiColor: .secondarySystemGroupedBackground)
        #else
        Color.white
        #endif
    }

    private var diagnosticsView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Label("Compilation Rejected (\(host.diagnostics.count))", systemImage: "xmark.octagon.fill")
                    .font(.headline)
                    .foregroundStyle(.red)
                ForEach(Array(host.diagnostics.enumerated()), id: \.offset) { _, diag in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("\(diag.file ?? "source"):\(diag.line):\(diag.column)")
                                .font(.caption)
                                .monospaced()
                                .foregroundStyle(.secondary)
                            Text(diag.code.rawValue)
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.red.opacity(0.12), in: Capsule())
                                .foregroundStyle(.red)
                        }
                        Text(diag.item)
                            .font(.subheadline)
                            .bold()
                        if let alternative = diag.alternative {
                            Text("Suggestion: \(alternative)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(cardSurface, in: RoundedRectangle(cornerRadius: 10))
                }
            }
            .padding(20)
        }
    }

    private func runtimeFailureView(_ failure: ProgramFailure) -> some View {
        VStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.largeTitle)
                .foregroundStyle(.orange)
            Text("Runtime Trap")
                .font(.headline)
            Text("\(failure.line):\(failure.column) — \(failure.message)")
                .font(.subheadline)
                .monospaced()
                .foregroundStyle(.secondary)
        }
        .padding(24)
    }

    private func formatDuration(_ duration: Duration) -> String {
        let ms = Double(duration.components.seconds) * 1000.0
            + Double(duration.components.attoseconds) / 1e15
        return String(format: "%.2f ms", ms)
    }
}

struct ApprovalPanel: View {
    let approval: PendingApproval
    @State private var canApprove = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Allow this action?", systemImage: "hand.raised.fill")
                .font(.headline)
            Text(approval.title)
                .font(.subheadline)
            ForEach(approval.details, id: \.name) { detail in
                LabeledContent(detail.name, value: detail.value)
                    .font(.callout)
                    .lineLimit(3)
            }
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { approval.decide(false) }
                    .buttonStyle(.bordered)
                Button("Approve") { approval.approve() }
                    .buttonStyle(.borderedProminent)
                    .disabled(!canApprove)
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

enum InspectorTab: String, CaseIterable, Identifiable {
    case source = "Source"
    case bridge = "Host Bridge"
    case metrics = "Metrics"

    var id: String { rawValue }
}

struct ShowcaseInspectorView: View {
    @ObservedObject var host: ShowcaseHost
    @State private var tab: InspectorTab = .bridge

    var body: some View {
        VStack(spacing: 0) {
            Picker("Inspector", selection: $tab) {
                ForEach(InspectorTab.allCases) { item in
                    Text(item.rawValue).tag(item)
                }
            }
            .pickerStyle(.segmented)
            .padding(10)

            Divider()

            switch tab {
            case .source:
                sourceEditorTab
            case .bridge:
                hostBridgeTab
            case .metrics:
                metricsTab
            }
        }
        #if os(macOS)
        .frame(minWidth: 320)
        #endif
    }

    private var sourceEditorTab: some View {
        VStack(spacing: 0) {
            if host.editableFiles.count > 1 {
                Picker("File", selection: $host.selectedFileIndex) {
                    ForEach(Array(host.editableFiles.enumerated()), id: \.offset) { index, file in
                        Text(file.name).tag(index)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 10)
                .padding(.top, 8)
            }

            if host.editableFiles.indices.contains(host.selectedFileIndex) {
                let index = host.selectedFileIndex
                TextEditor(text: Binding(
                    get: {
                        host.editableFiles.indices.contains(index) ? host.editableFiles[index].content : ""
                    },
                    set: { newValue in
                        host.updateFileContent(newValue, at: index)
                    }
                ))
                .font(.system(size: 11.5, design: .monospaced))
                .scrollContentBackground(.hidden)
                .padding(8)
            }

            Divider()

            HStack {
                Text("\(host.editableFiles.count) \(host.editableFiles.count == 1 ? "file" : "files")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Revert") {
                    host.resetSession()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button("Compile & Run") {
                    host.recompileEditedFiles()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .keyboardShortcut("r", modifiers: .command)
            }
            .padding(10)
        }
    }

    private var hostBridgeTab: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Sandbox Capabilities")
                    .font(.caption)
                    .bold()
                    .foregroundStyle(.secondary)

                Toggle("Grant HostData (read-only)", isOn: $host.grantHostData)
                    .onChange(of: host.grantHostData) { _, _ in
                        host.applyCapabilityToggles()
                    }
                Toggle("Grant Host Actions (prompt/emit/copy)", isOn: $host.grantHostActions)
                    .onChange(of: host.grantHostActions) { _, _ in
                        host.applyCapabilityToggles()
                    }
                Toggle("Grant Location (fixture)", isOn: $host.grantLocation)
                    .onChange(of: host.grantLocation) { _, _ in
                        host.applyCapabilityToggles()
                    }
                Toggle("Grant Network (allowlisted HTTPS)", isOn: $host.grantNetwork)
                    .onChange(of: host.grantNetwork) { _, _ in
                        host.applyCapabilityToggles()
                    }
                if let hosts = host.currentDemo?.allowedNetworkHosts, !hosts.isEmpty {
                    Text("Allowlist: \(hosts.joined(separator: ", "))")
                        .font(.caption2)
                        .monospaced()
                        .foregroundStyle(.secondary)
                }
            }
            .font(.subheadline)
            .padding(12)

            Divider()

            HStack {
                Text("Host Events (\(host.events.count))")
                    .font(.caption)
                    .bold()
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Clear") {
                    host.clearEvents()
                }
                .buttonStyle(.plain)
                .font(.caption)
                .foregroundStyle(.tint)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            List {
                ForEach(host.events) { event in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(event.kind.rawValue)
                                .font(.caption2)
                                .bold()
                                .foregroundStyle(color(for: event.kind))
                            Spacer()
                            Text(event.timestamp, format: .dateTime.hour().minute().second())
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                        Text(event.detail)
                            .font(.caption)
                            .textSelection(.enabled)
                    }
                    .padding(.vertical, 2)
                }
            }
            .listStyle(.plain)

            if !host.stdoutLines.isEmpty {
                Divider()
                VStack(alignment: .leading, spacing: 4) {
                    Text("Program stdout")
                        .font(.caption)
                        .bold()
                        .foregroundStyle(.secondary)
                    ScrollView {
                        Text(host.stdoutLines.joined(separator: "\n"))
                            .font(.system(size: 11, design: .monospaced))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: 90)
                }
                .padding(10)
            }
        }
    }

    private var metricsTab: some View {
        List {
            Section("Compilation Pipeline") {
                if let timings = host.compileTimings {
                    LabeledContent("Parse", value: formatDuration(timings.parse))
                    LabeledContent("Resolve", value: formatDuration(timings.resolve))
                    LabeledContent("Emit Bytecode", value: formatDuration(timings.emit))
                    LabeledContent("Total", value: formatDuration(timings.parse + timings.resolve + timings.emit))
                        .bold()
                } else {
                    Text("No compilation yet")
                        .foregroundStyle(.secondary)
                }
            }

            Section("Runtime Session") {
                LabeledContent("Source Files", value: "\(host.editableFiles.count)")
                LabeledContent("Navigation Chrome", value: "Contained")
                LabeledContent("Lazy Rows", value: "On-Demand")
                LabeledContent("Card Sizing", value: host.presentationStyle.rawValue)
                LabeledContent("Brand Theme", value: host.brandTheme.rawValue)
                LabeledContent("Live Tasks", value: "\(host.liveTaskCount)")
            }

            Section("Security Sandbox") {
                LabeledContent(
                    "Network Policy",
                    value: host.activeAllowedHosts.isEmpty
                        ? "Denied"
                        : host.activeAllowedHosts.joined(separator: ", ")
                )
                LabeledContent("Host Resources", value: "Isolated Empty Bundle")
                LabeledContent("Open URLs", value: "Intercepted by Host")
            }
        }
        .listStyle(.inset)
    }

    private func color(for kind: HostEventEntry.Kind) -> Color {
        switch kind {
        case .prompt: .blue
        case .call: .pink
        case .agent: .indigo
        case .emit: .purple
        case .copy: .green
        case .refusal: .orange
        case .networkRefusal: .red
        case .link: .teal
        case .stream: .indigo
        case .system: .secondary
        }
    }

    private func formatDuration(_ duration: Duration) -> String {
        let ms = Double(duration.components.seconds) * 1000.0
            + Double(duration.components.attoseconds) / 1e15
        return String(format: "%.2f ms", ms)
    }
}
