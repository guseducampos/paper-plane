import PaperPlane
import Foundation

enum ShowcaseDemos {
    static func aiChatTravelCard(compact: Bool = false) -> ShowcaseDemo {
        let itineraryJSON = """
        {
          "destination": "Kyoto, Japan",
          "dates": "May 14 - May 18",
          "budget": 1850,
          "options": [
            {"id": "nonstop", "airline": "ANA Direct", "price": 1120, "hours": 11.5, "stops": 0, "tag": "Fastest"},
            {"id": "saver", "airline": "JAL One-Stop", "price": 860, "hours": 14.2, "stops": 1, "tag": "Best Value"},
            {"id": "flex", "airline": "Zipair Plus", "price": 740, "hours": 12.8, "stops": 0, "tag": "Lowest Fare"}
          ]
        }
        """

        let source = """
        import SwiftUI
        import Charts
        import Capabilities

        struct FlightOption: Identifiable, Decodable {
            let id: String
            let airline: String
            let price: Int
            let hours: Double
            let stops: Int
            let tag: String
        }

        struct TripBrief: Decodable {
            let destination: String
            let dates: String
            let budget: Int
            let options: [FlightOption]
        }

        struct DayPlanItem: Identifiable {
            let id: String
            let day: String
            let title: String
            let costUSD: Int
        }

        private let kyotoPlan: [DayPlanItem] = [
            DayPlanItem(id: "d1", day: "Day 1", title: "Fushimi Inari dawn hike & Nishiki Market tasting", costUSD: 45),
            DayPlanItem(id: "d2", day: "Day 2", title: "Arashiyama Bamboo Grove, Tenryu-ji & river boat", costUSD: 65),
            DayPlanItem(id: "d3", day: "Day 3", title: "Kiyomizu-dera, Gion tea ceremony & Kaiseki dinner", costUSD: 140),
            DayPlanItem(id: "d4", day: "Day 4", title: "Philosopher's Path & matcha workshop", costUSD: 55),
        ]

        struct ContentView: View {
            @State private var brief: TripBrief?
            @State private var selectedID = "saver"
            @State private var travelers = 2
            @State private var includeRailPass = true
            @State private var currencyIndex = 0
            @State private var activeTab = 0
            @State private var bookedActivities: Set<String> = ["d1", "d2"]
            @State private var showBreakdown = false
            @State private var statusText = "Ready"
            @State private var errorText: String?

            private var selectedOption: FlightOption? {
                guard let brief else { return nil }
                return brief.options.first { $0.id == selectedID } ?? brief.options.first
            }

            private var activitiesPerPerson: Int {
                var sum = 0
                for item in kyotoPlan where bookedActivities.contains(item.id) {
                    sum += item.costUSD
                }
                return sum
            }

            private var totalCostUSD: Int {
                let fare = selectedOption?.price ?? 0
                let rail = includeRailPass ? 220 : 0
                return (fare + rail + activitiesPerPerson) * travelers
            }

            private var fxRate: Double {
                currencyIndex == 0 ? 1.0 : (currencyIndex == 1 ? 0.92 : 154.0)
            }

            private var currencyCode: String {
                currencyIndex == 0 ? "USD" : (currencyIndex == 1 ? "EUR" : "JPY")
            }

            private func formatMoney(_ usd: Int) -> String {
                let converted = Int((Double(usd) * fxRate).rounded())
                return converted.formatted(.currency(code: currencyCode).precision(.fractionLength(0)))
            }

            private var budgetRatio: Double {
                let cap = Double((brief?.budget ?? 1850) * travelers)
                return min(Double(totalCostUSD) / max(cap, 1.0), 1.25)
            }

            var body: some View {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(brief?.destination ?? "Loading Trip...")
                                    .font(.title3)
                                    .bold()
                                Text(brief?.dates ?? "Reading host itinerary data")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Picker("Currency", selection: $currencyIndex) {
                                Text("USD").tag(0)
                                Text("EUR").tag(1)
                                Text("JPY").tag(2)
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 138)
                        }

                        if let errorText {
                            HStack(spacing: 8) {
                                Image(systemName: "lock.shield")
                                    .foregroundStyle(.orange)
                                Text(errorText)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                        }

                        if let brief {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text("Budget Health")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Text("\\(formatMoney(totalCostUSD)) / \\(formatMoney(brief.budget * travelers))")
                                        .font(.caption2)
                                        .bold()
                                        .foregroundStyle(budgetRatio > 1.0 ? .red : (budgetRatio > 0.85 ? .orange : .green))
                                        .monospacedDigit()
                                }
                                ProgressView(value: min(budgetRatio, 1.0), total: 1.0)
                                    .tint(budgetRatio > 1.0 ? .red : (budgetRatio > 0.85 ? .orange : .green))
                            }

                            Picker("Section", selection: $activeTab) {
                                Text("Flights").tag(0)
                                Text("Day Plan (\\(bookedActivities.count))").tag(1)
                            }
                            .pickerStyle(.segmented)

                            if activeTab == 0 {
                                Chart(brief.options) { option in
                                    BarMark(
                                        x: .value("Airline", option.airline),
                                        y: .value("Fare", Int((Double(option.price) * fxRate).rounded()))
                                    )
                                    .foregroundStyle(option.id == selectedID ? Color.blue : Color.secondary.opacity(0.35))
                                    .cornerRadius(6)
                                }
                                .frame(height: 108)

                                VStack(spacing: 8) {
                                    ForEach(brief.options) { option in
                                        Button {
                                            withAnimation(.snappy) {
                                                selectedID = option.id
                                            }
                                        } label: {
                                            HStack {
                                                Image(systemName: option.id == selectedID ? "checkmark.circle.fill" : "circle")
                                                    .foregroundStyle(option.id == selectedID ? .blue : .secondary)
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(option.airline)
                                                        .font(.subheadline)
                                                        .bold()
                                                    Text("\\(option.stops == 0 ? "Nonstop" : "\\(option.stops) stop") • \\(option.hours, format: .number.precision(.fractionLength(1)))h")
                                                        .font(.caption)
                                                        .foregroundStyle(.secondary)
                                                }
                                                Spacer()
                                                Text(option.tag)
                                                    .font(.caption2)
                                                    .padding(.horizontal, 7)
                                                    .padding(.vertical, 3)
                                                    .background(.secondary.opacity(0.12), in: Capsule())
                                                Text(formatMoney(option.price))
                                                    .font(.subheadline)
                                                    .bold()
                                                    .monospacedDigit()
                                            }
                                            .padding(10)
                                            .background(
                                                RoundedRectangle(cornerRadius: 10)
                                                    .fill(option.id == selectedID ? Color.blue.opacity(0.1) : Color.secondary.opacity(0.06))
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            } else {
                                VStack(spacing: 8) {
                                    ForEach(kyotoPlan) { item in
                                        let picked = bookedActivities.contains(item.id)
                                        Button {
                                            if picked {
                                                bookedActivities.remove(item.id)
                                            } else {
                                                bookedActivities.insert(item.id)
                                            }
                                        } label: {
                                            HStack {
                                                Image(systemName: picked ? "checkmark.circle.fill" : "circle")
                                                    .foregroundStyle(picked ? .green : .secondary)
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text("\\(item.day) — \\(item.title)")
                                                        .font(.caption)
                                                        .bold()
                                                        .multilineTextAlignment(.leading)
                                                    Text(picked ? "Included in trip total" : "Optional add-on")
                                                        .font(.caption2)
                                                        .foregroundStyle(.secondary)
                                                }
                                                Spacer()
                                                Text(formatMoney(item.costUSD))
                                                    .font(.caption)
                                                    .bold()
                                                    .monospacedDigit()
                                            }
                                            .padding(10)
                                            .background(
                                                RoundedRectangle(cornerRadius: 10)
                                                    .fill(picked ? Color.green.opacity(0.09) : Color.secondary.opacity(0.06))
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            Divider()

                            VStack(spacing: 8) {
                                Stepper("Travelers: \\(travelers)", value: $travelers, in: 1...6)
                                    .font(.subheadline)
                                Toggle("Include JR Rail Pass (+\\(formatMoney(220)))", isOn: $includeRailPass)
                                    .toggleStyle(.switch)
                                    .font(.subheadline)
                            }

                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Estimated Total (\\(statusText))")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        Text(formatMoney(totalCostUSD))
                                            .font(.title2)
                                            .bold()
                                            .monospacedDigit()
                                    }
                                    Spacer()
                                    Button("Details") {
                                        showBreakdown = true
                                    }
                                    .buttonStyle(.bordered)
                                }

                                HStack(spacing: 8) {
                                    Button("Copy Plan") {
                                        Task {
                                            await copySummary()
                                        }
                                    }
                                    .buttonStyle(.bordered)
                                    .frame(maxWidth: .infinity)

                                    Button("Ask Follow-Up") {
                                        Task {
                                            await askFollowUp()
                                        }
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .frame(maxWidth: .infinity)
                                }
                            }
                        }
                    }
                    .padding(16)
                }
                .task {
                    await loadItinerary()
                }
                .sheet(isPresented: $showBreakdown) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Cost Breakdown (\\(currencyCode))")
                            .font(.headline)
                        if let option = selectedOption {
                            LabeledContent("Flight", value: option.airline)
                            LabeledContent("Fare / person", value: formatMoney(option.price))
                            LabeledContent("Activities / person", value: formatMoney(activitiesPerPerson))
                            LabeledContent("Rail Pass", value: includeRailPass ? formatMoney(220) : "None")
                            LabeledContent("Travelers", value: "\\(travelers)")
                            Divider()
                            LabeledContent("Total", value: formatMoney(totalCostUSD))
                                .bold()
                        }
                        HStack {
                            Button("Emit Booking Event") {
                                Task {
                                    await emitSelection()
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            Spacer()
                            Button("Close") {
                                showBreakdown = false
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .padding(18)
                }
            }

            func loadItinerary() async {
                do {
                    let raw = try await HostData.read("itinerary")
                    brief = try JSONDecoder().decode(TripBrief.self, from: raw)
                    errorText = nil
                } catch HostData.Failure.denied {
                    errorText = "HostData access is revoked. Re-enable it in the Host Bridge inspector."
                } catch {
                    errorText = "Could not load host itinerary data."
                }
            }

            func copySummary() async {
                let airline = selectedOption?.airline ?? "Flight"
                let text = "Kyoto Trip (\\(travelers) travelers): \\(airline), \\(bookedActivities.count) activities, JR Pass: \\(includeRailPass ? "Yes" : "No"), Total \\(formatMoney(totalCostUSD))"
                do {
                    try await Host.copy(text)
                    statusText = "Copied"
                } catch {
                    statusText = "Host Denied"
                }
            }

            func askFollowUp() async {
                let airline = selectedOption?.airline ?? "selected flight"
                let prompt = "Find boutique hotels in Kyoto matching my \\(airline) arrival for \\(travelers) travelers (budget \\(formatMoney(totalCostUSD)))."
                do {
                    try await Host.sendPrompt(prompt)
                    statusText = "Prompt Sent"
                } catch {
                    statusText = "Host Denied"
                }
            }

            func emitSelection() async {
                let airline = selectedOption?.airline ?? "unknown"
                do {
                    try await Host.emit("trip.reserve", payload: "airline=\\(airline);travelers=\\(travelers);currency=\\(currencyCode);totalUSD=\\(totalCostUSD)")
                    statusText = "Event Emitted"
                    showBreakdown = false
                } catch {
                    statusText = "Host Denied"
                }
            }
        }
        """

        return ShowcaseDemo(
            id: "ai-chat-card",
            title: "AI Chat Inline Card",
            subtitle: "HostData, Host actions, Charts & contained sheets",
            symbol: "bubble.left.and.text.bubble.right.fill",
            section: .macOSFit,
            badges: ["HostData", "Host", "Charts", ".inlineCard"],
            macOSFitNote: compact
                ? "Agent-generated SwiftUI card inline in an iPhone chat thread. Buttons dispatch Host.sendPrompt, Host.copy, and Host.emit back to the iOS host, with sheets contained inside the card."
                : "Shows an agent-generated SwiftUI card embedded inline in a macOS chat thread. Buttons call Host.sendPrompt, Host.copy, and Host.emit back into the native macOS host, while sheets stay contained inside the card.",
            preferredStyle: .chatCard,
            chatPrompt: "Compare Kyoto flight options for May 14–18 and let me adjust travelers and JR Pass.",
            files: [SourceFile(name: "TravelCard.swift", content: source)],
            defaultHostData: ["itinerary": itineraryJSON],
            defaultLocationFixture: nil,
            allowedNetworkHosts: []
        )
    }

    static func macTelemetryInspector(compact: Bool = false) -> ShowcaseDemo {
        let processors = ProcessInfo.processInfo.activeProcessorCount
        let memoryGB = Int(Double(ProcessInfo.processInfo.physicalMemory) / 1_073_741_824.0)
        let hostName = ProcessInfo.processInfo.hostName
        let telemetryJSON = """
        {
          "machine": "\(hostName)",
          "cores": \(processors),
          "memoryGB": \(memoryGB),
          "cpuPercent": 34,
          "memoryPercent": 62,
          "gpuPercent": 21,
          "samples": [
            {"offsetHours": 0, "cpu": 24, "memory": 56},
            {"offsetHours": 1, "cpu": 31, "memory": 58},
            {"offsetHours": 2, "cpu": 48, "memory": 61},
            {"offsetHours": 3, "cpu": 67, "memory": 66},
            {"offsetHours": 4, "cpu": 52, "memory": 64},
            {"offsetHours": 5, "cpu": 39, "memory": 62},
            {"offsetHours": 6, "cpu": 74, "memory": 69},
            {"offsetHours": 7, "cpu": 44, "memory": 63},
            {"offsetHours": 8, "cpu": 34, "memory": 62}
          ]
        }
        """

        let source = """
        import SwiftUI
        import Charts
        import Capabilities

        struct TelemetrySample: Identifiable, Decodable {
            let offsetHours: Int
            let cpu: Double
            let memory: Double
            var id: Int { offsetHours }
            var timestamp: Date {
                Date(timeIntervalSince1970: 1_760_000_000 + Double(offsetHours) * 3600)
            }
        }

        struct TelemetrySnapshot: Decodable {
            let machine: String
            let cores: Int
            let memoryGB: Int
            let cpuPercent: Double
            let memoryPercent: Double
            let gpuPercent: Double
            let samples: [TelemetrySample]
        }

        struct GaugeRing: View {
            let title: String
            let percent: Double
            let tint: Color

            var body: some View {
                VStack(spacing: 6) {
                    Canvas { context, size in
                        let center = CGPoint(x: size.width / 2, y: size.height / 2)
                        let radius = min(size.width, size.height) / 2 - 8
                        var track = Path()
                        track.addArc(
                            center: center,
                            radius: radius,
                            startAngle: .degrees(-215),
                            endAngle: .degrees(35),
                            clockwise: false
                        )
                        context.stroke(track, with: .color(.secondary.opacity(0.2)), style: StrokeStyle(lineWidth: 9, lineCap: .round))

                        let sweep = 250.0 * min(max(percent / 100.0, 0.0), 1.0)
                        var active = Path()
                        active.addArc(
                            center: center,
                            radius: radius,
                            startAngle: .degrees(-215),
                            endAngle: .degrees(-215 + sweep),
                            clockwise: false
                        )
                        context.stroke(active, with: .color(tint), style: StrokeStyle(lineWidth: 9, lineCap: .round))

                        context.draw(
                            Text("\\(Int(percent))%").font(.headline).bold(),
                            at: CGPoint(x: center.x, y: center.y + 2),
                            anchor: .center
                        )
                    }
                    .frame(width: 96, height: 84)

                    Text(title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(10)
                .frame(maxWidth: .infinity)
                .background(.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
            }
        }

        struct ContentView: View {
            @State private var snapshot: TelemetrySnapshot?
            @State private var selectedMetric = 0
            @State private var selectedDate: Date? = Date(timeIntervalSince1970: 1_760_000_000 + 6 * 3600)
            @State private var statusBanner: String?
            @State private var errorMessage: String?

            private var selectedSample: TelemetrySample? {
                guard let snapshot, let selectedDate else { return nil }
                let target = selectedDate.timeIntervalSince1970
                var best: TelemetrySample? = nil
                var bestDistance = 1e12
                for sample in snapshot.samples {
                    let distance = abs(sample.timestamp.timeIntervalSince1970 - target)
                    if distance < bestDistance {
                        bestDistance = distance
                        best = sample
                    }
                }
                return best
            }

            var body: some View {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(compact ? "Device Telemetry" : "Mac Telemetry Inspector")")
                                        .font(.title2)
                                        .bold()
                                if let snapshot {
                                    Text("\\(snapshot.machine) • \\(snapshot.cores) cores • \\(snapshot.memoryGB) GB RAM (read-only HostData)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Button {
                                Task {
                                    await exportReport()
                                }
                            } label: {
                                Label("Copy Report", systemImage: "doc.on.doc")
                            }
                            .buttonStyle(.bordered)
                        }

                        if let statusBanner {
                            Text(statusBanner)
                                .font(.caption)
                                .foregroundStyle(.green)
                        }

                        if let errorMessage {
                            Label(errorMessage, systemImage: "exclamationmark.triangle")
                                .font(.subheadline)
                                .foregroundStyle(.orange)
                        }

                        if let snapshot {
                            HStack(spacing: 12) {
                                GaugeRing(title: "CPU Load", percent: snapshot.cpuPercent, tint: .blue)
                                GaugeRing(title: "Memory", percent: snapshot.memoryPercent, tint: .purple)
                                GaugeRing(title: "GPU Engine", percent: snapshot.gpuPercent, tint: .teal)
                            }

                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text("Hourly Utilization")
                                        .font(.headline)
                                    Spacer()
                                    Picker("Metric", selection: $selectedMetric) {
                                        Text("CPU %").tag(0)
                                        Text("Memory %").tag(1)
                                    }
                                    .pickerStyle(.segmented)
                                    .frame(width: 190)
                                }

                                Chart(snapshot.samples) { sample in
                                    AreaMark(
                                        x: .value("Hour", sample.timestamp),
                                        y: .value("Usage", selectedMetric == 0 ? sample.cpu : sample.memory)
                                    )
                                    .foregroundStyle((selectedMetric == 0 ? Color.blue : Color.purple).opacity(0.18))
                                    .interpolationMethod(.catmullRom)

                                    LineMark(
                                        x: .value("Hour", sample.timestamp),
                                        y: .value("Usage", selectedMetric == 0 ? sample.cpu : sample.memory)
                                    )
                                    .foregroundStyle(selectedMetric == 0 ? Color.blue : Color.purple)
                                    .interpolationMethod(.catmullRom)

                                    if let active = selectedSample, active.id == sample.id {
                                        RuleMark(x: .value("Selected", active.timestamp))
                                            .foregroundStyle(.orange.opacity(0.6))
                                        PointMark(
                                            x: .value("Hour", active.timestamp),
                                            y: .value("Usage", selectedMetric == 0 ? active.cpu : active.memory)
                                        )
                                        .foregroundStyle(.orange)
                                    }
                                }
                                .chartXAxis {
                                    AxisMarks(values: .stride(by: .hour, count: 2)) {
                                        AxisGridLine()
                                        AxisTick()
                                        AxisValueLabel(format: .dateTime.hour())
                                    }
                                }
                                .chartYScale(domain: 0...100)
                                .chartXSelection(value: $selectedDate)
                                .frame(height: 210)

                                HStack {
                                    if let active = selectedSample {
                                        Label(
                                            "T+\\(active.offsetHours)h — CPU \\(Int(active.cpu))%, Memory \\(Int(active.memory))%",
                                            systemImage: "waveform.path.ecg"
                                        )
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Button("Flag Spike in Host") {
                                        Task {
                                            await flagSpike()
                                        }
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .controlSize(.small)
                                }
                            }
                            .padding(14)
                            .background(.secondary.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
                        }
                    }
                    .padding(20)
                }
                .task {
                    await loadTelemetry()
                }
            }

            func loadTelemetry() async {
                do {
                    let data = try await HostData.read("telemetry")
                    snapshot = try JSONDecoder().decode(TelemetrySnapshot.self, from: data)
                    errorMessage = nil
                } catch HostData.Failure.denied {
                    errorMessage = "HostData capability is denied. Toggle HostData in the inspector to grant read-only metrics."
                } catch {
                    errorMessage = "Failed to decode telemetry payload."
                }
            }

            func exportReport() async {
                guard let snapshot else { return }
                let summary = "Host \\(snapshot.machine): \\(snapshot.cores) cores, \\(snapshot.memoryGB)GB RAM, CPU \\(Int(snapshot.cpuPercent))%, Mem \\(Int(snapshot.memoryPercent))%"
                do {
                    try await Host.copy(summary)
                    statusBanner = "Copied diagnostic summary to macOS clipboard."
                } catch {
                    statusBanner = "Host action denied."
                }
            }

            func flagSpike() async {
                let hour = selectedSample?.offsetHours ?? 0
                let cpu = Int(selectedSample?.cpu ?? 0)
                do {
                    try await Host.emit("telemetry.inspect_spike", payload: "hour=T+\\(hour)h;cpu=\\(cpu)%")
                    statusBanner = "Dispatched telemetry.inspect_spike to host app."
                } catch {
                    statusBanner = "Host action denied."
                }
            }
        }
        """

        return ShowcaseDemo(
            id: "mac-telemetry",
            title: compact ? "Device Telemetry" : "Mac Telemetry Inspector",
            subtitle: "Real host metrics via HostData, Canvas gauges & Date Charts",
            symbol: "gauge.with.dots.needle.67percent",
            section: .macOSFit,
            badges: ["HostData", "Canvas", "Date Strides", "Date? Selection"],
            macOSFitNote: "Demonstrates safely powering an untrusted macOS ops dashboard with real local machine telemetry injected through HostData—zero filesystem or process permissions required.",
            preferredStyle: .window,
            chatPrompt: "Show a live telemetry inspector for this Mac with CPU/memory gauges and hourly scrubbing.",
            files: [SourceFile(name: "TelemetryInspector.swift", content: source)],
            defaultHostData: ["telemetry": telemetryJSON],
            defaultLocationFixture: nil,
            allowedNetworkHosts: []
        )
    }

    static func interactiveCanvasLab(compact: Bool = false) -> ShowcaseDemo {
        let canvasWidth = compact ? 330 : 500
        let canvasHeight = compact ? 240 : 320
        let maxX = canvasWidth - 20
        let maxY = canvasHeight - 20
        let p0x = compact ? 36 : 56
        let p0y = compact ? 175 : 230
        let c1x = compact ? 105 : 155
        let c1y = compact ? 42 : 55
        let c2x = compact ? 225 : 345
        let c2y = compact ? 198 : 265
        let p3x = compact ? 294 : 444
        let p3y = compact ? 68 : 90
        let archC1x = compact ? 95 : 140
        let archC2x = compact ? 235 : 360
        let archY = compact ? 190 : 250
        let sMidY = compact ? 120 : 160
        let sC1x = compact ? 190 : 280
        let sC2x = compact ? 140 : 220
        let sC2y = compact ? 216 : 292

        let source = """
        import SwiftUI
        import Capabilities

        struct ContentView: View {
            let timer = Timer.publish(every: 0.04, on: .main, in: .common).autoconnect()
            @State private var p0 = CGPoint(x: \(p0x), y: \(p0y))
            @State private var c1 = CGPoint(x: \(c1x), y: \(c1y))
            @State private var c2 = CGPoint(x: \(c2x), y: \(c2y))
            @State private var p3 = CGPoint(x: \(p3x), y: \(p3y))
            @State private var activeHandle = 1
            @State private var showGrid = true
            @State private var showTangents = true
            @State private var showDeCasteljau = true
            @State private var showNormals = false
            @State private var animateT = true
            @State private var tValue = 0.35
            @State private var strokeWidth = 4.0
            @State private var copiedNotice = false

            private func lerp(_ a: CGPoint, _ b: CGPoint, _ t: Double) -> CGPoint {
                CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
            }

            private func evalCubic(_ t: Double) -> CGPoint {
                let q0 = lerp(p0, c1, t)
                let q1 = lerp(c1, c2, t)
                let q2 = lerp(c2, p3, t)
                let r0 = lerp(q0, q1, t)
                let r1 = lerp(q1, q2, t)
                return lerp(r0, r1, t)
            }

            private var arcLength: Double {
                var sum = 0.0
                var prev = p0
                for step in 1...36 {
                    let cur = evalCubic(Double(step) / 36.0)
                    let dx = cur.x - prev.x
                    let dy = cur.y - prev.y
                    sum += sqrt(dx * dx + dy * dy)
                    prev = cur
                }
                return sum
            }

            private func clamp(_ point: CGPoint) -> CGPoint {
                let x = min(max(point.x, 20), \(maxX))
                let y = min(max(point.y, 20), \(maxY))
                return CGPoint(x: x, y: y)
            }

            private func selectClosest(to location: CGPoint) {
                let points = [p0, c1, c2, p3]
                var bestIndex = 0
                var bestDist = 1e12
                for idx in 0..<points.count {
                    let dx = points[idx].x - location.x
                    let dy = points[idx].y - location.y
                    let d = dx * dx + dy * dy
                    if d < bestDist {
                        bestDist = d
                        bestIndex = idx
                    }
                }
                activeHandle = bestIndex
            }

            private func moveActive(to location: CGPoint) {
                let clamped = clamp(location)
                switch activeHandle {
                case 0: p0 = clamped
                case 1: c1 = clamped
                case 2: c2 = clamped
                default: p3 = clamped
                }
            }

            private func applyPreset(_ kind: Int) {
                withAnimation(.snappy) {
                    if kind == 0 {
                        p0 = CGPoint(x: \(p0x), y: \(p0y))
                        c1 = CGPoint(x: \(c1x), y: \(c1y))
                        c2 = CGPoint(x: \(c2x), y: \(c2y))
                        p3 = CGPoint(x: \(p3x), y: \(p3y))
                    } else if kind == 1 {
                        p0 = CGPoint(x: \(p0x), y: \(archY))
                        c1 = CGPoint(x: \(archC1x), y: 34)
                        c2 = CGPoint(x: \(archC2x), y: 34)
                        p3 = CGPoint(x: \(p3x), y: \(archY))
                    } else {
                        p0 = CGPoint(x: \(p0x), y: \(sMidY))
                        c1 = CGPoint(x: \(sC1x), y: 24)
                        c2 = CGPoint(x: \(sC2x), y: \(sC2y))
                        p3 = CGPoint(x: \(p3x), y: \(sMidY))
                    }
                }
            }

            private var svgPathString: String {
                "M \\(Int(p0.x)) \\(Int(p0.y)) C \\(Int(c1.x)) \\(Int(c1.y)), \\(Int(c2.x)) \\(Int(c2.y)), \\(Int(p3.x)) \\(Int(p3.y))"
            }

            var body: some View {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Interactive Bezier Studio")
                                    .font(.title3)
                                    .bold()
                                Text("Arc length \\(Int(arcLength))px • live de Casteljau geometry & normals")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button {
                                animateT.toggle()
                            } label: {
                                Image(systemName: animateT ? "pause.fill" : "play.fill")
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                        }

                        HStack(spacing: 8) {
                            Button("Wave") { applyPreset(0) }.buttonStyle(.bordered).controlSize(.small)
                            Button("Arch") { applyPreset(1) }.buttonStyle(.bordered).controlSize(.small)
                            Button("S-Curve") { applyPreset(2) }.buttonStyle(.bordered).controlSize(.small)
                            Spacer()
                            Text("t = \\(tValue.formatted(.number.precision(.fractionLength(2))))")
                                .font(.caption)
                                .monospacedDigit()
                                .foregroundStyle(.teal)
                        }

                        Canvas { context, size in
                            let bounds = CGRect(x: 0, y: 0, width: size.width, height: size.height)
                            context.fill(Path(roundedRect: bounds, cornerRadius: 14), with: .color(.secondary.opacity(0.06)))

                            if showGrid {
                                var grid = Path()
                                var x = 40.0
                                while x < size.width {
                                    grid.move(to: CGPoint(x: x, y: 0))
                                    grid.addLine(to: CGPoint(x: x, y: size.height))
                                    x += 40
                                }
                                var y = 40.0
                                while y < size.height {
                                    grid.move(to: CGPoint(x: 0, y: y))
                                    grid.addLine(to: CGPoint(x: size.width, y: y))
                                    y += 40
                                }
                                context.stroke(grid, with: .color(.secondary.opacity(0.14)), lineWidth: 1)
                            }

                            if showNormals {
                                var comb = Path()
                                for i in 1..<20 {
                                    let tt = Double(i) / 20.0
                                    let pt = evalCubic(tt)
                                    let nextPt = evalCubic(min(tt + 0.01, 1.0))
                                    let dx = nextPt.x - pt.x
                                    let dy = nextPt.y - pt.y
                                    let len = max(sqrt(dx * dx + dy * dy), 0.001)
                                    let nx = -dy / len
                                    let ny = dx / len
                                    comb.move(to: pt)
                                    comb.addLine(to: CGPoint(x: pt.x + nx * 18, y: pt.y + ny * 18))
                                }
                                context.stroke(comb, with: .color(.mint.opacity(0.7)), lineWidth: 1.2)
                            }

                            if showTangents {
                                var hull = Path()
                                hull.move(to: p0)
                                hull.addLine(to: c1)
                                hull.addLine(to: c2)
                                hull.addLine(to: p3)
                                context.stroke(hull, with: .color(.orange.opacity(0.55)), style: StrokeStyle(lineWidth: 1.4, dash: [5, 4]))
                            }

                            if showDeCasteljau {
                                let q0 = lerp(p0, c1, tValue)
                                let q1 = lerp(c1, c2, tValue)
                                let q2 = lerp(c2, p3, tValue)
                                let r0 = lerp(q0, q1, tValue)
                                let r1 = lerp(q1, q2, tValue)
                                let bt = lerp(r0, r1, tValue)

                                var lvl1 = Path()
                                lvl1.move(to: q0)
                                lvl1.addLine(to: q1)
                                lvl1.addLine(to: q2)
                                context.stroke(lvl1, with: .color(.teal.opacity(0.6)), lineWidth: 1.4)

                                var lvl2 = Path()
                                lvl2.move(to: r0)
                                lvl2.addLine(to: r1)
                                context.stroke(lvl2, with: .color(.pink.opacity(0.8)), lineWidth: 1.8)

                                let bDot = CGRect(x: bt.x - 6, y: bt.y - 6, width: 12, height: 12)
                                context.fill(Path(ellipseIn: bDot), with: .color(.pink))
                            }

                            var curve = Path()
                            curve.move(to: p0)
                            curve.addCurve(to: p3, control1: c1, control2: c2)
                            context.stroke(curve, with: .color(.blue), style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round))

                            let handles = [p0, c1, c2, p3]
                            let labels = ["P0", "C1", "C2", "P3"]
                            let colors: [Color] = [.blue, .orange, .purple, .blue]

                            for idx in 0..<4 {
                                let pt = handles[idx]
                                let isSelected = idx == activeHandle
                                let r = isSelected ? 10.0 : 7.5
                                let circleRect = CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)
                                context.fill(Path(ellipseIn: circleRect), with: .color(colors[idx]))
                                if isSelected {
                                    let ring = CGRect(x: pt.x - 15, y: pt.y - 15, width: 30, height: 30)
                                    context.stroke(Path(ellipseIn: ring), with: .color(colors[idx].opacity(0.45)), lineWidth: 2)
                                }
                                context.draw(
                                    Text(labels[idx]).font(.caption2).bold(),
                                    at: CGPoint(x: pt.x, y: pt.y - 18),
                                    anchor: .center
                                )
                            }
                        }
                        .frame(width: \(canvasWidth), height: \(canvasHeight))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(.secondary.opacity(0.22), lineWidth: 1)
                        )
                        .onTapGesture(coordinateSpace: .local) { location in
                            selectClosest(to: location)
                            moveActive(to: location)
                        }
                        .simultaneousGesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    selectClosest(to: value.startLocation)
                                    moveActive(to: value.location)
                                }
                        )

                        HStack {
                            Text("Parameter t").font(.caption).foregroundStyle(.secondary)
                            Slider(value: $tValue, in: 0...1)
                        }

                        Picker("Active Point", selection: $activeHandle) {
                            Text("P0").tag(0)
                            Text("C1").tag(1)
                            Text("C2").tag(2)
                            Text("P3").tag(3)
                        }
                        .pickerStyle(.segmented)

                        HStack(spacing: 12) {
                            Toggle("Hull", isOn: $showTangents)
                            Toggle("de Casteljau", isOn: $showDeCasteljau)
                            Toggle("Normals", isOn: $showNormals)
                            Toggle("Grid", isOn: $showGrid)
                        }
                        .font(.caption)

                        HStack {
                            Text("Stroke \\(Int(strokeWidth))pt")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Slider(value: $strokeWidth, in: 1...10)
                            Button(copiedNotice ? "Copied!" : "Copy SVG") {
                                Task {
                                    try? await Host.copy(svgPathString)
                                    copiedNotice = true
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                        }

                        Text(svgPathString)
                            .font(.caption2)
                            .monospaced()
                            .foregroundStyle(.secondary)
                    }
                    .padding(16)
                }
                .onReceive(timer) { _ in
                    if animateT {
                        tValue += 0.012
                        if tValue > 1.0 {
                            tValue = 0.0
                        }
                    }
                }
            }
        }
        """

        return ShowcaseDemo(
            id: "interactive-canvas",
            title: "Interactive Bezier Studio",
            subtitle: "Direct-manipulation Canvas, DragGesture & SpatialTap",
            symbol: "scribble.variable",
            section: .macOSFit,
            badges: ["Canvas", "DragGesture", "SpatialTap", "Host.copy"],
            macOSFitNote: "Pure layout-time Canvas rendering paired with local-coordinate DragGesture and spatial tap gestures. Ideal for interactive diagrams, design utilities, and physics visualizers.",
            preferredStyle: .window,
            chatPrompt: "Create an interactive cubic Bezier curve editor with draggable handles and SVG export.",
            files: [SourceFile(name: "BezierStudio.swift", content: source)],
            defaultHostData: [:],
            defaultLocationFixture: nil,
            allowedNetworkHosts: []
        )
    }

    static func multiFileBrandKit() -> ShowcaseDemo {
        let librarySource = """
        import SwiftUI

        private let cardCornerRadius = 14.0

        struct BrandCard<Content: View>: View {
            let title: String
            let subtitle: String
            @ViewBuilder let content: () -> Content

            var body: some View {
                VStack(alignment: .leading, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.headline)
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    content()
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: cardCornerRadius))
            }
        }

        struct MetricBadge: View {
            let label: String
            let value: String
            let color: Color

            var body: some View {
                VStack(alignment: .leading, spacing: 4) {
                    Text(label)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(value)
                        .font(.title3)
                        .bold()
                        .foregroundStyle(color)
                        .monospacedDigit()
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
            }
        }

        #Preview {
            MetricBadge(label: "Preview Only", value: "Ignored in library", color: .blue)
        }
        """

        let entrySource = """
        import SwiftUI
        import Charts

        struct QuarterPlan: Identifiable {
            let id: String
            let quarter: String
            let engineering: Double
            let design: Double
        }

        struct ContentView: View {
            @State private var headcount = 12.0
            @State private var velocityBoost = 1.25
            @State private var selectedQuarter = "Q2"

            private var quarters: [QuarterPlan] {
                let base = headcount * 14.0 * velocityBoost
                return [
                    QuarterPlan(id: "Q1", quarter: "Q1", engineering: base * 0.72, design: base * 0.28),
                    QuarterPlan(id: "Q2", quarter: "Q2", engineering: base * 0.85, design: base * 0.34),
                    QuarterPlan(id: "Q3", quarter: "Q3", engineering: base * 0.94, design: base * 0.38),
                    QuarterPlan(id: "Q4", quarter: "Q4", engineering: base * 1.12, design: base * 0.42),
                ]
            }

            private var annualTotal: Int {
                var sum = 0.0
                for q in quarters {
                    sum += q.engineering + q.design
                }
                return Int(sum)
            }

            var body: some View {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Multi-File Brand Kit Planner")
                                .font(.title2)
                                .bold()
                            Text("Compiled from BrandComponents.swift + LaunchPlanner.swift — switch the Brand Theme in the toolbar to re-skin live!")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        HStack(spacing: 12) {
                            MetricBadge(label: "Team Size", value: "\\(Int(headcount)) builders", color: .blue)
                            MetricBadge(label: "Velocity", value: "\\(velocityBoost.formatted(.number.precision(.fractionLength(2))))x", color: .purple)
                            MetricBadge(label: "Annual Budget", value: "$\\(annualTotal)k", color: .green)
                        }

                        BrandCard(title: "Quarterly Allocation", subtitle: "Uses generic BrandCard<Content: View> from BrandComponents.swift") {
                            Chart(quarters) { item in
                                BarMark(
                                    x: .value("Quarter", item.quarter),
                                    y: .value("Spend ($k)", item.engineering)
                                )
                                .foregroundStyle(by: .value("Track", "Engineering"))

                                BarMark(
                                    x: .value("Quarter", item.quarter),
                                    y: .value("Spend ($k)", item.design)
                                )
                                .foregroundStyle(by: .value("Track", "Design"))
                            }
                            .frame(height: 185)
                        }

                        BrandCard(title: "Scenario Controls", subtitle: "Adjust sliders to model team growth in real time") {
                            VStack(spacing: 10) {
                                HStack {
                                    Text("Headcount: \\(Int(headcount))")
                                        .frame(width: 120, alignment: .leading)
                                    Slider(value: $headcount, in: 4...32, step: 1)
                                }
                                HStack {
                                    Text("Multiplier: \\(velocityBoost, format: .number.precision(.fractionLength(2)))x")
                                        .frame(width: 120, alignment: .leading)
                                    Slider(value: $velocityBoost, in: 0.75...2.0, step: 0.05)
                                }
                                Picker("Focus Quarter", selection: $selectedQuarter) {
                                    Text("Q1").tag("Q1")
                                    Text("Q2").tag("Q2")
                                    Text("Q3").tag("Q3")
                                    Text("Q4").tag("Q4")
                                }
                                .pickerStyle(.segmented)
                            }
                            .font(.subheadline)
                        }
                    }
                    .padding(20)
                }
            }
        }
        """

        return ShowcaseDemo(
            id: "multi-file-brand-kit",
            title: "Multi-File Brand Kit",
            subtitle: "Shared SwiftUI library + live DesignTokens theming",
            symbol: "square.stack.3d.up.fill",
            section: .macOSFit,
            badges: ["Multi-File", "Generic Views", "DesignTokens", "Charts"],
            macOSFitNote: "Compiles two files together via compileProgram(files:): a reusable BrandComponents.swift library (with private constants and ignored #Preview) plus LaunchPlanner.swift. Switch Brand Theme in the toolbar to rebrand live without recompiling.",
            preferredStyle: .window,
            chatPrompt: "Build a quarterly headcount & budget planner using our shared BrandComponents library.",
            files: [
                SourceFile(name: "BrandComponents.swift", content: librarySource, isLibrary: true),
                SourceFile(name: "LaunchPlanner.swift", content: entrySource),
            ],
            defaultHostData: [:],
            defaultLocationFixture: nil,
            allowedNetworkHosts: []
        )
    }

    static func sandboxedLocationExplorer(compact: Bool = false) -> ShowcaseDemo {
        let placesJSON = """
        [
          {"id": "coffee", "name": "Blue Bottle Coffee", "category": "Cafe", "dLat": 0.004, "dLon": -0.005, "rating": 4.7},
          {"id": "park", "name": "Dolores Park Overlook", "category": "Park", "dLat": -0.007, "dLon": -0.003, "rating": 4.9},
          {"id": "book", "name": "City Lights Books", "category": "Bookstore", "dLat": 0.009, "dLon": 0.006, "rating": 4.8},
          {"id": "ramen", "name": "Marufuku Ramen", "category": "Dining", "dLat": -0.002, "dLon": 0.008, "rating": 4.6},
          {"id": "museum", "name": "SFMOMA Courtyard", "category": "Art", "dLat": 0.005, "dLon": 0.004, "rating": 4.8}
        ]
        """

        let source = """
        import SwiftUI
        import Capabilities

        struct NearbyPlace: Identifiable, Decodable {
            let id: String
            let name: String
            let category: String
            let dLat: Double
            let dLon: Double
            let rating: Double
        }

        struct ContentView: View {
            @State private var fix: Location.Fix?
            @State private var places: [NearbyPlace] = []
            @State private var selectedID: String? = "coffee"
            @State private var locationStatus = "Tap Locate Me to request host-gated coordinates"
            @State private var denied = false

            var body: some View {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Sandboxed Location Radar")
                                    .font(.title2)
                                    .bold()
                                Text(locationStatus)
                                    .font(.caption)
                                    .foregroundStyle(denied ? .orange : .secondary)
                            }
                            Spacer()
                            Button {
                                Task {
                                    await requestLocation()
                                }
                            } label: {
                                Label("Locate", systemImage: "location.fill")
                            }
                            .buttonStyle(.borderedProminent)
                        }

                        \(compact ? "VStack(alignment: .center, spacing: 14)" : "HStack(alignment: .top, spacing: 16)") {
                        Canvas { context, size in
                            let center = CGPoint(x: size.width / 2, y: size.height / 2)
                            let maxR = min(size.width, size.height) / 2 - 14
                            let bg = CGRect(x: 0, y: 0, width: size.width, height: size.height)
                            context.fill(Path(roundedRect: bg, cornerRadius: 14), with: .color(.blue.opacity(0.06)))

                            for ring in [0.33, 0.66, 1.0] {
                                let r = maxR * ring
                                let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                                context.stroke(Path(ellipseIn: rect), with: .color(.blue.opacity(0.22)), lineWidth: 1)
                            }

                            var cross = Path()
                            cross.move(to: CGPoint(x: center.x - maxR, y: center.y))
                            cross.addLine(to: CGPoint(x: center.x + maxR, y: center.y))
                            cross.move(to: CGPoint(x: center.x, y: center.y - maxR))
                            cross.addLine(to: CGPoint(x: center.x, y: center.y + maxR))
                            context.stroke(cross, with: .color(.blue.opacity(0.14)), lineWidth: 1)

                            if fix != nil {
                                let me = CGRect(x: center.x - 6, y: center.y - 6, width: 12, height: 12)
                                context.fill(Path(ellipseIn: me), with: .color(.blue))

                                for place in places {
                                    let px = center.x + place.dLon * 9500
                                    let py = center.y - place.dLat * 9500
                                    let active = place.id == selectedID
                                    let r = active ? 8.0 : 5.5
                                    let pin = CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2)
                                    context.fill(Path(ellipseIn: pin), with: .color(active ? .orange : .teal))
                                    if active {
                                        context.draw(
                                            Text(place.name).font(.caption2).bold(),
                                            at: CGPoint(x: px, y: py - 15),
                                            anchor: .center
                                        )
                                    }
                                }
                            } else {
                                context.draw(
                                    Text(denied ? "Location Denied" : "Awaiting Grant").font(.caption).bold(),
                                    at: center,
                                    anchor: .center
                                )
                            }
                        }
                        .frame(width: 240, height: 240)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(.blue.opacity(0.2), lineWidth: 1)
                        )

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Nearby Spots")
                                .font(.headline)
                            ForEach(places) { place in
                                Button {
                                    selectedID = place.id
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(place.name)
                                                .font(.subheadline)
                                                .bold()
                                            Text(place.category)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Label("\\(place.rating, format: .number.precision(.fractionLength(1)))", systemImage: "star.fill")
                                            .font(.caption)
                                            .foregroundStyle(.orange)
                                    }
                                    .padding(9)
                                    .background(
                                        RoundedRectangle(cornerRadius: 9)
                                            .fill(place.id == selectedID ? Color.orange.opacity(0.14) : Color.secondary.opacity(0.06))
                                    )
                                }
                                .buttonStyle(.plain)
                            }

                            if let fix {
                                Text("Fix: \\(fix.coordinate.latitude, format: .number.precision(.fractionLength(4))), \\(fix.coordinate.longitude, format: .number.precision(.fractionLength(4))) (±\\(Int(fix.horizontalAccuracy))m)")
                                    .font(.caption2)
                                    .monospaced()
                                    .foregroundStyle(.secondary)
                                    .padding(.top, 4)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(16)
                }
                .task {
                    await loadPlaces()
                    await requestLocation()
                }
            }

            func loadPlaces() async {
                if let data = try? await HostData.read("places"),
                   let decoded = try? JSONDecoder().decode([NearbyPlace].self, from: data) {
                    places = decoded
                }
            }

            func requestLocation() async {
                do {
                    let result = try await Location.current()
                    fix = result
                    denied = false
                    locationStatus = "Granted by macOS host (CoreLocation never linked into engine)"
                } catch Location.Failure.denied {
                    fix = nil
                    denied = true
                    locationStatus = "Location denied — toggle Location permission in the Host Bridge inspector and retry."
                } catch {
                    fix = nil
                    denied = true
                    locationStatus = "Location unavailable."
                }
            }
        }
        """

        return ShowcaseDemo(
            id: "location-explorer",
            title: "Sandboxed Location Radar",
            subtitle: "Permission-gated Location.current() + Canvas radar plot",
            symbol: "location.viewfinder",
            section: .macOSFit,
            badges: ["Location", "HostData", "Canvas", "Sandboxing"],
            macOSFitNote: "Toggle Location permission on or off in the Host Bridge inspector to see how untrusted programs receive typed failures and the host logs every CapabilityRefusal.",
            preferredStyle: .window,
            chatPrompt: "Show nearby coffee shops and parks on a radar plot around my current location.",
            files: [SourceFile(name: "LocationRadar.swift", content: source)],
            defaultHostData: ["places": placesJSON],
            defaultLocationFixture: "37.7749,-122.4194,25",
            allowedNetworkHosts: []
        )
    }

    static func lazyPackageExplorer() -> ShowcaseDemo {
        let source = """
        import SwiftUI
        import Capabilities

        struct PackageItem: Identifiable, Hashable {
            let id: Int
            let name: String
            let category: String
            let stars: Int
            let version: String
        }

        private let categories = ["All", "UI", "Data", "Networking", "Graphics", "Testing"]

        private func makePackages() -> [PackageItem] {
            let prefixes = ["swift", "apple", "async", "fast", "nano", "core", "metal", "pulse", "spark", "nova"]
            let nouns = ["kit", "flow", "grid", "chart", "codec", "cache", "graph", "store", "route", "trace"]
            let kinds = ["UI", "Data", "Networking", "Graphics", "Testing"]
            var list: [PackageItem] = []
            for idx in 0..<10_000 {
                let p = prefixes[idx % prefixes.count]
                let n = nouns[(idx / 10) % nouns.count]
                let kind = kinds[idx % kinds.count]
                let stars = 120 + ((idx * 37) % 9800)
                let minor = idx % 14
                list.append(PackageItem(
                    id: idx,
                    name: "\\(p)-\\(n)-\\(idx + 1)",
                    category: kind,
                    stars: stars,
                    version: "1.\\(minor).0"
                ))
            }
            return list
        }

        let catalogPackages = makePackages()

        struct ContentView: View {
            @State private var selectedCategory = "All"
            @State private var query = ""
            @State private var copiedPackage = ""

            private var filtered: [PackageItem] {
                catalogPackages.filter { item in
                    let categoryOK = selectedCategory == "All" || item.category == selectedCategory
                    let queryOK = query.isEmpty || item.name.localizedCaseInsensitiveContains(query)
                    return categoryOK && queryOK
                }
            }

            var body: some View {
                NavigationStack {
                    VStack(spacing: 0) {
                        HStack(spacing: 10) {
                            TextField("Search 10,000 packages...", text: $query)
                                .textFieldStyle(.roundedBorder)
                            Picker("Category", selection: $selectedCategory) {
                                ForEach(categories, id: \\.self) { cat in
                                    Text(cat).tag(cat)
                                }
                            }
                            .frame(width: 140)
                        }
                        .padding(12)

                        HStack {
                            Text("\\(filtered.count) packages (built lazily on demand)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            if !copiedPackage.isEmpty {
                                Text("Copied: \\(copiedPackage)")
                                    .font(.caption)
                                    .foregroundStyle(.green)
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.bottom, 8)

                        List {
                            ForEach(filtered) { item in
                                NavigationLink(value: item) {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(item.name)
                                                .font(.body)
                                                .monospaced()
                                            Text("\\(item.category) • v\\(item.version)")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Label("\\(item.stars)", systemImage: "star.fill")
                                            .font(.caption)
                                            .foregroundStyle(.orange)
                                            .monospacedDigit()
                                    }
                                }
                            }
                        }
                    }
                    .navigationTitle("10,000-Row Lazy Explorer")
                    .navigationDestination(for: PackageItem.self) { item in
                        VStack(alignment: .leading, spacing: 14) {
                            Text(item.name)
                                .font(.title2)
                                .bold()
                                .monospaced()
                            LabeledContent("Category", value: item.category)
                            LabeledContent("Latest Version", value: "v\\(item.version)")
                            LabeledContent("Stars", value: "\\(item.stars)")
                            Divider()
                            Button {
                                Task {
                                    let snippet = ".package(url: \\"https://example.com/\\(item.name)\\", from: \\"\\(item.version)\\")"
                                    try? await Host.copy(snippet)
                                    copiedPackage = item.name
                                }
                            } label: {
                                Label("Copy Package.swift Dependency", systemImage: "doc.on.doc")
                            }
                            .buttonStyle(.borderedProminent)
                            Spacer()
                        }
                        .padding(20)
                        .navigationTitle(item.name)
                    }
                }
            }
        }
        """

        return ShowcaseDemo(
            id: "lazy-explorer",
            title: "10,000-Row Lazy Explorer",
            subtitle: "On-demand lazy List rows + contained NavigationStack",
            symbol: "list.bullet.rectangle.portrait.fill",
            section: .macOSFit,
            badges: ["10k Lazy Rows", "NavigationStack", "Search", "Host.copy"],
            macOSFitNote: "Demonstrates on-demand lazy row leasing across 10,000 rows inside a contained NavigationStack—pushing detail screens never modifies the host macOS window's toolbar.",
            preferredStyle: .window,
            chatPrompt: "Browse our 10,000 internal Swift packages with instant search and contained detail navigation.",
            files: [SourceFile(name: "PackageExplorer.swift", content: source)],
            defaultHostData: [:],
            defaultLocationFixture: nil,
            allowedNetworkHosts: []
        )
    }

    static func streamingCompilerLive(compact: Bool = false) -> ShowcaseDemo {
        let horizontalPadding = compact ? 14 : 18
        let chartHeight = compact ? 145 : 165
        let source = """
        import SwiftUI
        import Charts
        import Capabilities

        // Section 1: appears on screen the moment HeaderSection closes
        struct HeaderSection: View {
            var body: some View {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Q4 Revenue & Growth Brief")
                            .font(.title3)
                            .bold()
                        Text("Streamed section-by-section via StreamingCompiler")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("+28.4% YoY")
                        .font(.caption)
                        .bold()
                        .monospacedDigit()
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Color.green.opacity(0.16), in: Capsule())
                        .foregroundStyle(.green)
                }
            }
        }

        // Section 2: KPI row pops in while the chart is still streaming
        struct MetricsSection: View {
            var body: some View {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("ARR")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text("$4.82M")
                            .font(.headline)
                            .monospacedDigit()
                        Text("+$610k Q4")
                            .font(.caption2)
                            .foregroundStyle(.green)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(Color.secondary.opacity(0.09), in: RoundedRectangle(cornerRadius: 10))

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Net Retention")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text("118%")
                            .font(.headline)
                            .monospacedDigit()
                        Text("+4 pts")
                            .font(.caption2)
                            .foregroundStyle(.blue)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(Color.secondary.opacity(0.09), in: RoundedRectangle(cornerRadius: 10))

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Gross Margin")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text("82.5%")
                            .font(.headline)
                            .monospacedDigit()
                        Text("Target 80%")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(Color.secondary.opacity(0.09), in: RoundedRectangle(cornerRadius: 10))
                }
            }
        }

        struct QuarterRevenue: Identifiable {
            let id: String
            let quarter: String
            let revenue: Double
            let projected: Bool
        }

        // Section 3: live Swift Chart pops in once ForecastChartSection closes
        struct ForecastChartSection: View {
            @State private var growthBoost: Double = 12

            var quarters: [QuarterRevenue] {
                let scale = 1.0 + (growthBoost / 100.0)
                return [
                    QuarterRevenue(id: "q1", quarter: "Q1", revenue: 0.92, projected: false),
                    QuarterRevenue(id: "q2", quarter: "Q2", revenue: 1.14, projected: false),
                    QuarterRevenue(id: "q3", quarter: "Q3", revenue: 1.31, projected: false),
                    QuarterRevenue(id: "q4", quarter: "Q4", revenue: 1.45, projected: false),
                    QuarterRevenue(id: "q1n", quarter: "Q1 Est", revenue: 1.45 * scale, projected: true),
                    QuarterRevenue(id: "q2n", quarter: "Q2 Est", revenue: 1.45 * scale * scale, projected: true)
                ]
            }

            var body: some View {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Quarterly Revenue ($M)")
                            .font(.caption)
                            .bold()
                        Spacer()
                        Text("Forecast +\\(Int(growthBoost))%/qtr")
                            .font(.caption)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Chart(quarters) { item in
                        BarMark(
                            x: .value("Quarter", item.quarter),
                            y: .value("Revenue ($M)", item.revenue)
                        )
                        .foregroundStyle(item.projected ? Color.purple.opacity(0.75) : Color.blue)
                        .cornerRadius(6)
                    }
                    .frame(height: \(chartHeight))
                    Slider(value: $growthBoost, in: 0...30, step: 2)
                }
                .padding(12)
                .background(Color.secondary.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
            }
        }

        // Section 4: interactive actions arrive last
        struct ControlsSection: View {
            @State private var replayCount: Int = 0
            @State private var copied: Bool = false

            var body: some View {
                HStack(spacing: 10) {
                    Button {
                        replayCount += 1
                        Task {
                            try? await Host.emit("replay-stream", payload: "run=\\(replayCount)")
                        }
                    } label: {
                        Label("Replay Live Stream", systemImage: "waveform")
                    }
                    .buttonStyle(.borderedProminent)

                    Button {
                        Task {
                            try? await Host.copy("let compiler = StreamingCompiler()\\nlet step = compiler.append(chunk)")
                            copied = true
                        }
                    } label: {
                        Label(copied ? "Copied" : "Copy API", systemImage: copied ? "checkmark" : "doc.on.doc")
                    }
                    .buttonStyle(.bordered)
                }
            }
        }

        struct ContentView: View {
            var body: some View {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        HeaderSection()
                        MetricsSection()
                        ForecastChartSection()
                        ControlsSection()
                    }
                    .padding(\(horizontalPadding))
                }
            }
        }
        """

        return ShowcaseDemo(
            id: "streaming-compiler",
            title: "Streaming Compiler",
            subtitle: "Progressive UI sections popping in live as code streams",
            symbol: "waveform.path.ecg",
            section: .macOSFit,
            badges: ["StreamingCompiler", "Progressive UI", "Charts", "Host.emit"],
            macOSFitNote: "Streams Swift source through StreamingCompiler and mounts each completed *Section view onto the screen one by one before ContentView even finishes.",
            preferredStyle: .chatCard,
            chatPrompt: "Show me a Q4 revenue brief with KPIs and an interactive forecast chart.",
            files: [SourceFile(name: "StreamingCompilerDemo.swift", content: source)],
            defaultHostData: [:],
            defaultLocationFixture: nil,
            allowedNetworkHosts: [],
            autoStreamOnSelect: true
        )
    }
}
