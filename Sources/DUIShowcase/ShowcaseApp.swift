import Engine
import SwiftUI
#if canImport(AppKit)
import AppKit
#endif

@main
struct DUIShowcaseApp: App {
    @StateObject private var host = ShowcaseHost()
    private let demos = DemoCatalog.allDemos()

    init() {
        if CommandLine.arguments.contains("--verify") {
            let status = DemoVerifier.verifyAll(DemoCatalog.allDemos())
            Foundation.exit(status)
        }
        #if canImport(AppKit)
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
        #endif
    }

    var body: some Scene {
        WindowGroup("Dynamic UI Showcase") {
            ShowcaseRootView(host: host, demos: demos)
                .frame(minWidth: 980, minHeight: 640)
        }
        .defaultSize(width: 1320, height: 840)
    }
}

struct ShowcaseRootView: View {
    @ObservedObject var host: ShowcaseHost
    let demos: [ShowcaseDemo]
    @State private var selectedID: String?
    @State private var searchText = ""
    @State private var showInspector = true

    private var filteredDemos: [ShowcaseDemo] {
        guard !searchText.isEmpty else { return demos }
        return demos.filter { demo in
            demo.title.localizedCaseInsensitiveContains(searchText)
                || demo.subtitle.localizedCaseInsensitiveContains(searchText)
                || demo.badges.contains { $0.localizedCaseInsensitiveContains(searchText) }
        }
    }

    private var selectedDemo: ShowcaseDemo? {
        demos.first { $0.id == selectedID } ?? demos.first
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selectedID) {
                ForEach(DemoSection.allCases) { section in
                    let sectionItems = filteredDemos.filter { $0.section == section }
                    if !sectionItems.isEmpty {
                        Section(section.rawValue) {
                            ForEach(sectionItems) { demo in
                                sidebarRow(demo)
                                    .tag(demo.id)
                            }
                        }
                    }
                }
            }
            .listStyle(.sidebar)
            .searchable(text: $searchText, placement: .sidebar, prompt: "Filter demos...")
            .navigationSplitViewColumnWidth(min: 250, ideal: 280, max: 340)
        } detail: {
            if let demo = selectedDemo {
                ShowcaseDetailStage(host: host, demo: demo)
            } else {
                ContentUnavailableView(
                    "Select a Demo",
                    systemImage: "sparkles.rectangle.stack",
                    description: Text("Pick an app from the sidebar to run it live in the Dynamic UI interpreter.")
                )
            }
        }
        .inspector(isPresented: $showInspector) {
            ShowcaseInspectorView(host: host)
                .inspectorColumnWidth(min: 310, ideal: 360, max: 460)
        }
        .toolbar {
            ToolbarItemGroup(placement: .automatic) {
                Picker("Layout", selection: $host.presentationStyle) {
                    ForEach(PresentationStyle.allCases) { style in
                        Text(style.rawValue).tag(style)
                    }
                }
                .pickerStyle(.segmented)
                .help("Preview inside a macOS window pane or inline inside an AI chat thread")

                Picker("Theme", selection: $host.brandTheme) {
                    ForEach(BrandTheme.allCases) { theme in
                        Text(theme.rawValue).tag(theme)
                    }
                }
                .help("Re-skin interpreted apps live using DesignTokens without recompiling")

                Button {
                    host.replayStreaming()
                } label: {
                    Label("Stream Replay", systemImage: "waveform")
                }
                .help("Stream the Swift source through StreamingCompiler to watch the UI appear as soon as ContentView completes")

                Button {
                    host.resetSession()
                } label: {
                    Label("Reset", systemImage: "arrow.counterclockwise")
                }
                .help("Reset the running ProgramSession")

                Button {
                    showInspector.toggle()
                } label: {
                    Label("Inspector", systemImage: "sidebar.right")
                }
                .help("Toggle Source Editor, Host Bridge & Metrics inspector")
            }
        }
        .onAppear {
            if selectedID == nil, let first = demos.first {
                selectedID = first.id
                host.select(first)
            }
        }
        .onChange(of: selectedID) { _, newValue in
            guard let id = newValue, let demo = demos.first(where: { $0.id == id }) else { return }
            host.select(demo)
        }
    }

    private func sidebarRow(_ demo: ShowcaseDemo) -> some View {
        HStack(spacing: 10) {
            Image(systemName: demo.symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(badgeColor(for: demo).gradient, in: RoundedRectangle(cornerRadius: 7))
            VStack(alignment: .leading, spacing: 2) {
                Text(demo.title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .lineLimit(1)
                Text(demo.subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 3)
    }

    private func badgeColor(for demo: ShowcaseDemo) -> Color {
        switch demo.section {
        case .macOSFit:
            switch demo.id {
            case "ai-chat-card": .blue
            case "mac-telemetry": .purple
            case "interactive-canvas": .orange
            case "multi-file-brand-kit": .indigo
            case "location-explorer": .teal
            default: .green
            }
        case .examples:
            .gray
        }
    }
}
