import PaperPlane
import SwiftUI
#if canImport(AppKit)
import AppKit
#endif

@main
struct PaperPlaneShowcaseApp: App {
    @StateObject private var host = ShowcaseHost()
    private let demos = DemoCatalog.allDemos()

    init() {
        #if os(macOS)
        if CommandLine.arguments.contains("--verify") {
            let status = DemoVerifier.verifyAll(DemoCatalog.allDemos(compact: false), platform: .macOS)
            Foundation.exit(status)
        }
        if CommandLine.arguments.contains("--verify-ios") {
            let status = DemoVerifier.verifyAll(DemoCatalog.allDemos(compact: true), platform: .iOS)
            Foundation.exit(status)
        }
        #endif
        #if canImport(AppKit)
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
        #endif
    }

    var body: some Scene {
        WindowGroup("Paper Plane Showcase") {
            #if os(iOS)
            IOSShowcaseRootView(host: host, demos: demos)
            #else
            MacShowcaseRootView(host: host, demos: demos)
                .frame(minWidth: 980, minHeight: 640)
            #endif
        }
        #if os(macOS)
        .defaultSize(width: 1320, height: 840)
        #endif
    }
}

#if os(macOS)
struct MacShowcaseRootView: View {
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

    private static func requestedDemoID() -> String? {
        let args = CommandLine.arguments
        guard let index = args.firstIndex(of: "--demo"), index + 1 < args.count else { return nil }
        return args[index + 1]
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selectedID) {
                ForEach(DemoSection.allCases) { section in
                    let sectionItems = filteredDemos.filter { $0.section == section }
                    if !sectionItems.isEmpty {
                        Section(section.rawValue) {
                            ForEach(sectionItems) { demo in
                                ShowcaseSidebarRow(demo: demo)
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
                    description: Text("Pick an app from the sidebar to run it live in the Paper Plane interpreter.")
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
            if selectedID == nil {
                let requested = Self.requestedDemoID()
                let initial = requested.flatMap { id in demos.first { $0.id == id } } ?? demos.first
                if let initial {
                    selectedID = initial.id
                    host.select(initial)
                }
            }
        }
        .onChange(of: selectedID) { _, newValue in
            guard let id = newValue, let demo = demos.first(where: { $0.id == id }) else { return }
            host.select(demo)
        }
    }
}
#endif

#if os(iOS)
struct IOSShowcaseRootView: View {
    @ObservedObject var host: ShowcaseHost
    let demos: [ShowcaseDemo]
    @State private var searchText = ""

    private var filteredDemos: [ShowcaseDemo] {
        guard !searchText.isEmpty else { return demos }
        return demos.filter { demo in
            demo.title.localizedCaseInsensitiveContains(searchText)
                || demo.subtitle.localizedCaseInsensitiveContains(searchText)
                || demo.badges.contains { $0.localizedCaseInsensitiveContains(searchText) }
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(DemoSection.allCases) { section in
                    let sectionItems = filteredDemos.filter { $0.section == section }
                    if !sectionItems.isEmpty {
                        Section(section.rawValue) {
                            ForEach(sectionItems) { demo in
                                NavigationLink(value: demo) {
                                    ShowcaseSidebarRow(demo: demo)
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Paper Plane")
            .searchable(text: $searchText, prompt: "Filter demos...")
            .navigationDestination(for: ShowcaseDemo.self) { demo in
                IOSDemoDetailView(host: host, demo: demo)
            }
        }
    }
}

struct IOSDemoDetailView: View {
    @ObservedObject var host: ShowcaseHost
    let demo: ShowcaseDemo
    @State private var showInspector = false

    var body: some View {
        ShowcaseDetailStage(host: host, demo: demo)
            .navigationTitle(demo.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        host.replayStreaming()
                    } label: {
                        Image(systemName: "waveform")
                    }

                    Button {
                        showInspector = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                    }

                    Menu {
                        Picker("Layout", selection: $host.presentationStyle) {
                            ForEach(PresentationStyle.allCases) { style in
                                Text(style.rawValue).tag(style)
                            }
                        }

                        Picker("Brand Theme", selection: $host.brandTheme) {
                            ForEach(BrandTheme.allCases) { theme in
                                Text(theme.rawValue).tag(theme)
                            }
                        }

                        Divider()

                        Button {
                            host.resetSession()
                        } label: {
                            Label("Reset Session", systemImage: "arrow.counterclockwise")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .sheet(isPresented: $showInspector) {
                NavigationStack {
                    ShowcaseInspectorView(host: host)
                        .navigationTitle("Inspector")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Done") {
                                    showInspector = false
                                }
                            }
                        }
                }
            }
            .onAppear {
                if host.currentDemo?.id != demo.id {
                    host.select(demo)
                }
            }
    }
}
#endif

struct ShowcaseSidebarRow: View {
    let demo: ShowcaseDemo

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: demo.symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(badgeColor.gradient, in: RoundedRectangle(cornerRadius: 7))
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

    private var badgeColor: Color {
        switch demo.section {
        case .engineChallenges:
            switch demo.id {
            case "challenge-metal-3d-worlds": .orange
            case "challenge-metal-shaders": .pink
            case "challenge-orbit-lab": .indigo
            case "challenge-pathfinder": .teal
            default: .purple
            }
        case .macOSFit:
            switch demo.id {
            case "ai-chat-card": .blue
            case "mac-telemetry": .purple
            case "interactive-canvas": .orange
            case "multi-file-brand-kit": .indigo
            case "location-explorer": .teal
            default: .green
            }
        case .intelligentUI:
            switch demo.id {
            case "iui-7speed-bike": .cyan
            case "iui-lamb-roast": .orange
            case "iui-compound-calc": .green
            case "iui-study-quiz": .pink
            default: .mint
            }
        case .examples:
            .gray
        }
    }
}
