import PaperPlane
import PaperPlaneAgent
import Foundation

public enum DemoSection: String, CaseIterable, Identifiable, Sendable {
    case engineChallenges = "Engine Challenges"
    case intelligentUI = "Intelligent UI (GPT-6)"
    #if os(iOS)
    case macOSFit = "iPhone Host Fit"
    #else
    case macOSFit = "macOS Host Fit"
    #endif
    case examples = "Example Apps"

    public var id: String { rawValue }
}

public enum PresentationStyle: String, CaseIterable, Identifiable, Sendable {
    case window = "Window"
    case chatCard = "Chat Card"

    public var id: String { rawValue }

    var cardSizing: ProgramCardSizing {
        switch self {
        case .window: .intrinsic
        case .chatCard: .inlineCard
        }
    }
}

public struct ShowcaseDemo: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let symbol: String
    public let section: DemoSection
    public let badges: [String]
    public let macOSFitNote: String
    public let preferredStyle: PresentationStyle
    public let chatPrompt: String
    public let files: [SourceFile]
    public let defaultHostData: [String: String]
    public let defaultLocationFixture: String?
    public let allowedNetworkHosts: [String]
    public let autoStreamOnSelect: Bool
    public let agent: AgentScript?

    public init(
        id: String,
        title: String,
        subtitle: String,
        symbol: String,
        section: DemoSection,
        badges: [String],
        macOSFitNote: String,
        preferredStyle: PresentationStyle,
        chatPrompt: String,
        files: [SourceFile],
        defaultHostData: [String: String],
        defaultLocationFixture: String?,
        allowedNetworkHosts: [String],
        autoStreamOnSelect: Bool = false,
        agent: AgentScript? = nil
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.symbol = symbol
        self.section = section
        self.badges = badges
        self.macOSFitNote = macOSFitNote
        self.preferredStyle = preferredStyle
        self.chatPrompt = chatPrompt
        self.files = files
        self.defaultHostData = defaultHostData
        self.defaultLocationFixture = defaultLocationFixture
        self.allowedNetworkHosts = allowedNetworkHosts
        self.autoStreamOnSelect = autoStreamOnSelect
        self.agent = agent
    }

    public static func == (lhs: ShowcaseDemo, rhs: ShowcaseDemo) -> Bool {
        lhs.id == rhs.id
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

public enum DemoCatalog {
    public static func allDemos(compact: Bool? = nil) -> [ShowcaseDemo] {
        #if os(iOS)
        let isCompact = compact ?? true
        #else
        let isCompact = compact ?? false
        #endif
        return EngineChallengeDemos.all(compact: isCompact)
            + IntelligentUIDemos.all(compact: isCompact)
            + macOSFitDemos(compact: isCompact)
            + exampleDemos(forIOS: isCompact)
    }

    public static func macOSFitDemos(compact: Bool = false) -> [ShowcaseDemo] {
        [
            ShowcaseDemos.streamingCompilerLive(compact: compact),
            ShowcaseDemos.aiChatTravelCard(compact: compact),
            ShowcaseDemos.macTelemetryInspector(compact: compact),
            ShowcaseDemos.interactiveCanvasLab(compact: compact),
            ShowcaseDemos.multiFileBrandKit(),
            ShowcaseDemos.sandboxedLocationExplorer(compact: compact),
            ShowcaseDemos.lazyPackageExplorer(),
        ]
    }

    public static func exampleDemos(forIOS: Bool = false) -> [ShowcaseDemo] {
        let specs: [(id: String, file: String, title: String, subtitle: String, symbol: String, badges: [String], note: String, hosts: [String])] = [
            (
                "example-weather",
                "weather.swift",
                "Weather",
                "Live Open-Meteo API forecast & hourly view",
                "cloud.sun.fill",
                ["URLSession", "Decodable", "State"],
                "Fetches live weather from api.open-meteo.com through the sandboxed URLSession allowlist.",
                ["api.open-meteo.com"]
            ),
            (
                "example-expenses",
                "expenses.swift",
                "Expenses",
                "Spending breakdown, charts & modal entry",
                "chart.pie.fill",
                ["Charts", "Sheets", "@Observable"],
                "Shows contained sheets and chart breakdowns working cleanly inside a workspace pane.",
                []
            ),
            (
                "example-food-truck",
                "food-truck.swift",
                "Food Truck",
                "Operations dashboard & sales analytics",
                "truck.box.fill",
                ["Charts", "Navigation", "Dashboard"],
                "Demonstrates multi-section business dashboards with contained navigation and real Swift Charts.",
                []
            ),
            (
                "example-hacker-news",
                "hacker-news.swift",
                "Hacker News",
                "Live Hacker News API stories & comments",
                "newspaper.fill",
                ["URLSession", "Navigation", "Async"],
                "Fetches live top stories from Hacker News over the allowlisted HTTPS transport.",
                ["hacker-news.firebaseio.com", "hn.algolia.com"]
            ),
            (
                "example-feed-reader",
                "feed-reader.swift",
                "Feed Reader",
                "Articles, bookmarks, filters & reading view",
                "book.pages.fill",
                ["Navigation", "Search", "State"],
                "Clean multi-column reader interface rendered inside the sandbox.",
                []
            ),
            (
                "example-reminders",
                "reminders.swift",
                "Reminders",
                "Interactive checklists, filters & quick add",
                "checklist",
                ["Lists", "Bindings", "Search"],
                "A snappy productivity mini-app with instant state updates and zero compile delay.",
                []
            ),
            (
                "example-scrums",
                "scrums.swift",
                "Scrums",
                "Team standups, detail navigation & themes",
                "person.3.fill",
                ["NavigationStack", "Sheets", "Forms"],
                "Contained navigation stack keeps back buttons and titles inside the card instead of hijacking the host window.",
                []
            ),
            (
                "example-landmarks",
                "landmarks.swift",
                "Landmarks",
                "Favorites, custom badges & detail push",
                "map.fill",
                ["Custom Shapes", "Navigation", "Filters"],
                "Combines custom SwiftUI Shape geometry with stateful list filtering and detail navigation.",
                []
            ),
            (
                "example-timeline",
                "timeline.swift",
                "Timeline",
                "Calendar dates, milestones & formatting",
                "calendar.badge.clock",
                ["Dates", "Formatting", "Lists"],
                "Uses Foundation Date, Calendar, and locale-aware formatting inside the sandbox.",
                []
            ),
            (
                "example-repo-browser",
                "repo-browser.swift",
                "Repo Browser",
                "Live GitHub API search & repository browser",
                "chevron.left.forwardslash.chevron.right",
                ["URLSession", "Search", "Navigation"],
                "Queries api.github.com live through the allowlisted ephemeral URLSession.",
                ["api.github.com"]
            ),
        ]

        guard let root = findExamplesDirectory(forIOS: forIOS) else { return [] }
        return specs.compactMap { spec in
            let url = root.appending(path: spec.file)
            guard let source = try? String(contentsOf: url, encoding: .utf8) else { return nil }
            return ShowcaseDemo(
                id: spec.id,
                title: spec.title,
                subtitle: spec.subtitle,
                symbol: spec.symbol,
                section: .examples,
                badges: spec.badges,
                macOSFitNote: spec.note,
                preferredStyle: .window,
                chatPrompt: "Build an interactive \(spec.title) view",
                files: [SourceFile(name: spec.file, content: source)],
                defaultHostData: [:],
                defaultLocationFixture: nil,
                allowedNetworkHosts: spec.hosts
            )
        }
    }

    private static func findExamplesDirectory(forIOS: Bool) -> URL? {
        let manager = FileManager.default
        var candidates: [URL] = []
        if let bundleExamples = Bundle.main.resourceURL?.appending(path: "Examples") {
            candidates.append(bundleExamples)
        }
        let relativePath = forIOS ? "Examples/ios" : "Examples"
        candidates.append(URL(fileURLWithPath: manager.currentDirectoryPath).appending(path: relativePath))
        candidates.append(
            URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .appending(path: relativePath)
        )
        for candidate in candidates {
            var isDirectory: ObjCBool = false
            if manager.fileExists(atPath: candidate.path, isDirectory: &isDirectory), isDirectory.boolValue {
                return candidate
            }
        }
        return nil
    }
}

@MainActor
enum DemoVerifier {
    static func verifyAll(_ demos: [ShowcaseDemo], platform: TargetPlatform = .current) -> Int32 {
        var failed = 0
        for demo in demos {
            let toolbox: AgentToolbox?
            do {
                toolbox = try demo.agent?.toolbox()
            } catch {
                failed += 1
                print("FAIL [\(demo.id)] agent: \(error)")
                continue
            }
            let timed = compileProgramTimed(files: demo.files, platform: platform, manifest: toolbox?.manifest)
            switch timed.result {
            case .rejected(let diagnostics):
                failed += 1
                print("FAIL [\(demo.id)] rejected:")
                for diag in diagnostics {
                    print("  \(diag.file ?? "source"):\(diag.line):\(diag.column) [\(diag.code.rawValue)] \(diag.item)\(diag.alternative.map { " -> \($0)" } ?? "")")
                }
            case .compiled(let compiled):
                var capabilities = CapabilityAccess()
                capabilities.hostData = .granted(FixedHostDataProvider(strings: demo.defaultHostData))
                capabilities.host = .granted(RecordingHostProvider())
                if let toolbox { capabilities = toolbox.capabilities() }
                if let fixture = demo.defaultLocationFixture, let provider = FixedLocationProvider(demoCoordinate: fixture) {
                    capabilities.location = .granted(provider)
                }
                let network: NetworkAccess = demo.allowedNetworkHosts.isEmpty
                    ? .none
                    : NetworkAccess(policy: NetworkPolicy(allowedHosts: demo.allowedNetworkHosts))
                let session = ProgramSession(compiled, network: network, capabilities: capabilities, lazyRows: .onDemand, chrome: .contained)
                guard case .rendered = session.outcome else {
                    failed += 1
                    print("FAIL [\(demo.id)] render failed: \(session.failure?.message ?? "no root view")")
                    continue
                }
                let libraries = Array(demo.files.dropLast())
                guard let entry = demo.files.last else { continue }
                let streamer = StreamingCompiler(libraries: libraries, entryName: entry.name, platform: platform, manifest: toolbox?.manifest)
                var readySeen = false
                for line in entry.content.split(separator: "\n", omittingEmptySubsequences: false) {
                    if case .ready = streamer.append(String(line) + "\n") {
                        readySeen = true
                    }
                }
                guard case .compiled = streamer.finish() else {
                    failed += 1
                    print("FAIL [\(demo.id)] streaming finish rejected")
                    continue
                }
                let total = timed.timings.parse + timed.timings.resolve + timed.timings.emit
                let ms = Double(total.components.seconds) * 1000.0
                    + Double(total.components.attoseconds) / 1e15
                print(String(format: "PASS [%-22s] %.2f ms | %d files | streamReady=%@", (demo.id as NSString).utf8String!, ms, demo.files.count, readySeen ? "yes" : "no"))
            }
        }
        print("Verified \(demos.count) demos (\(platform)): \(demos.count - failed) passed, \(failed) failed.")
        return failed == 0 ? 0 : 1
    }
}

