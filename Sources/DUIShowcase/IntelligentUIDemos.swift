import Engine
import Foundation

enum IntelligentUIDemos {
    static func all(compact: Bool) -> [ShowcaseDemo] {
        [
            sevenSpeedBike(compact: compact),
            sundayLambRoast(),
            compoundSavingsCalculator(),
            interactiveStudyQuiz(),
            groupBillSplitter(),
        ]
    }

    static func sevenSpeedBike(compact: Bool) -> ShowcaseDemo {
        let canvasWidth = compact ? 330 : 460
        let canvasHeight = compact ? 210 : 255

        let source = """
        import SwiftUI
        import Charts
        import Capabilities

        struct BikeSystem: Identifiable {
            let id: Int
            let name: String
            let subtitle: String
            let summary: String
            let specs: [String]
            let hotspotX: Double
            let hotspotY: Double
        }

        struct GearChartPoint: Identifiable {
            let id: Int
            let gear: Int
            let speedKmh: Double
        }

        private let bikeSystems: [BikeSystem] = [
            BikeSystem(
                id: 0,
                name: "Frame",
                subtitle: "Diamond geometry & fork",
                summary: "Double-butted chromoly steel diamond frame balances torsional stiffness at the bottom bracket with vertical compliance over rough pavement.",
                specs: ["Head tube angle: 72°", "Wheelbase: 1,035 mm", "Weight: 2.3 kg"],
                hotspotX: 0.48,
                hotspotY: 0.44
            ),
            BikeSystem(
                id: 1,
                name: "Wheels",
                subtitle: "700c rims, spokes & tires",
                summary: "32-spoke double-wall alloy rims laced in a 3-cross pattern carry lateral cornering loads and roll on puncture-belted 32 mm tires.",
                specs: ["Rim size: 700c (622 mm)", "Spoke lacing: 3-cross", "Tire pressure: 65-80 PSI"],
                hotspotX: 0.78,
                hotspotY: 0.68
            ),
            BikeSystem(
                id: 2,
                name: "Drivetrain",
                subtitle: "1x7 cassette & derailleur",
                summary: "A single 42T front chainring pairs with a 14-28T 7-speed rear freewheel. Shifting moves the rear derailleur laterally to select torque vs top speed.",
                specs: ["Chainring: 42T alloy", "Rear cassette: 14-28T (7-speed)", "Chain: 1/2 x 3/32 in"],
                hotspotX: 0.34,
                hotspotY: 0.69
            ),
            BikeSystem(
                id: 3,
                name: "Brakes",
                subtitle: "Control at the rim",
                summary: "Dual-pivot alloy calipers squeeze replaceable rubber pads symmetrically against the machined rim brake track via stainless steel cables.",
                specs: ["Type: Dual-pivot caliper", "Reach: 47-57 mm", "Actuation: Short-pull lever"],
                hotspotX: 0.72,
                hotspotY: 0.42
            ),
            BikeSystem(
                id: 4,
                name: "Cockpit",
                subtitle: "Handlebar, stem & shifter",
                summary: "Swept-back city bars keep your wrists neutral while placing the indexed 7-speed thumb shifter and brake levers within natural finger reach.",
                specs: ["Bar width: 600 mm", "Stem rise: +17°", "Shifter: 7-speed indexed"],
                hotspotX: 0.65,
                hotspotY: 0.25
            ),
        ]

        private let cogTeeth = [28, 24, 21, 18, 16, 15, 14]

        struct ContentView: View {
            let timer = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()
            @State private var selectedSystem = 2
            @State private var gear = 4
            @State private var cadence = 75.0
            @State private var gradePercent = 2.0
            @State private var isPedaling = true
            @State private var braking = false
            @State private var wheelAngle = 0.0
            @State private var crankAngle = 0.0
            @State private var statusNote = ""

            private var activeSystem: BikeSystem {
                bikeSystems[selectedSystem]
            }

            private var gearRatio: Double {
                42.0 / Double(cogTeeth[gear - 1])
            }

            private var speedKmh: Double {
                let effectiveCadence = braking ? cadence * 0.2 : cadence
                return gearRatio * 2.155 * effectiveCadence * 60.0 / 1000.0
            }

            private var wattsRequired: Int {
                let v = speedKmh / 3.6
                let massKg = 82.0
                let gravity = massKg * 9.81 * (gradePercent / 100.0) * v
                let rolling = massKg * 9.81 * 0.005 * v
                let aero = 0.5 * 1.225 * 0.42 * v * v * v
                return max(0, Int((gravity + rolling + aero).rounded()))
            }

            private var gearCurve: [GearChartPoint] {
                var rows: [GearChartPoint] = []
                for g in 1...7 {
                    let ratio = 42.0 / Double(cogTeeth[g - 1])
                    let kmh = ratio * 2.155 * cadence * 60.0 / 1000.0
                    rows.append(GearChartPoint(id: g, gear: g, speedKmh: kmh))
                }
                return rows
            }

            private func pickHotspot(at point: CGPoint, width: Double, height: Double) {
                var best = selectedSystem
                var bestDist = 1e12
                for sys in bikeSystems {
                    let hx = sys.hotspotX * width
                    let hy = sys.hotspotY * height
                    let dx = point.x - hx
                    let dy = point.y - hy
                    let d = dx * dx + dy * dy
                    if d < bestDist {
                        bestDist = d
                        best = sys.id
                    }
                }
                withAnimation(.snappy) {
                    selectedSystem = best
                }
            }

            var body: some View {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("7-Speed Bicycle Simulator")
                                    .font(.title3)
                                    .bold()
                                Text("Tap hotspots on the bike • live crank, spoke spin & power model")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button {
                                isPedaling.toggle()
                            } label: {
                                Image(systemName: isPedaling ? "pause.fill" : "play.fill")
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)

                            Button(braking ? "Release" : "Brake") {
                                braking.toggle()
                            }
                            .buttonStyle(.bordered)
                            .tint(braking ? .red : .secondary)
                            .controlSize(.small)
                        }

                        Canvas { context, size in
                            let w = size.width
                            let h = size.height
                            let bg = CGRect(x: 0, y: 0, width: w, height: h)
                            context.fill(Path(roundedRect: bg, cornerRadius: 14), with: .color(.secondary.opacity(0.06)))

                            let rearWheel = CGPoint(x: w * 0.23, y: h * 0.69)
                            let frontWheel = CGPoint(x: w * 0.77, y: h * 0.69)
                            let wheelR = min(w * 0.175, h * 0.26)
                            let bb = CGPoint(x: w * 0.44, y: h * 0.69)
                            let seatCluster = CGPoint(x: w * 0.36, y: h * 0.34)
                            let headTop = CGPoint(x: w * 0.66, y: h * 0.30)
                            let headBot = CGPoint(x: w * 0.69, y: h * 0.41)
                            let barCenter = CGPoint(x: w * 0.64, y: h * 0.21)

                            let wheelsColor: Color = selectedSystem == 1 ? .blue : .secondary.opacity(0.45)
                            let frameColor: Color = selectedSystem == 0 ? .blue : .secondary.opacity(0.55)
                            let driveColor: Color = selectedSystem == 2 ? .orange : .secondary.opacity(0.45)
                            let brakeColor: Color = (selectedSystem == 3 || braking) ? .red : .secondary.opacity(0.45)
                            let cockpitColor: Color = selectedSystem == 4 ? .purple : .secondary.opacity(0.5)

                            for center in [rearWheel, frontWheel] {
                                let outer = CGRect(x: center.x - wheelR, y: center.y - wheelR, width: wheelR * 2, height: wheelR * 2)
                                context.stroke(Path(ellipseIn: outer), with: .color(wheelsColor), lineWidth: selectedSystem == 1 ? 5.5 : 4)
                                var spokes = Path()
                                for idx in 0..<8 {
                                    let angle = wheelAngle + Double(idx) * Double.pi / 4.0
                                    spokes.move(to: center)
                                    spokes.addLine(to: CGPoint(x: center.x + cos(angle) * (wheelR - 2), y: center.y + sin(angle) * (wheelR - 2)))
                                }
                                context.stroke(spokes, with: .color(wheelsColor.opacity(0.6)), lineWidth: 1.2)
                            }

                            var frame = Path()
                            frame.move(to: rearWheel)
                            frame.addLine(to: seatCluster)
                            frame.addLine(to: headTop)
                            frame.addLine(to: bb)
                            frame.addLine(to: rearWheel)
                            frame.move(to: seatCluster)
                            frame.addLine(to: bb)
                            frame.move(to: headTop)
                            frame.addLine(to: headBot)
                            frame.addLine(to: frontWheel)
                            context.stroke(frame, with: .color(frameColor), style: StrokeStyle(lineWidth: selectedSystem == 0 ? 5.0 : 3.5, lineCap: .round, lineJoin: .round))

                            var saddle = Path()
                            saddle.move(to: seatCluster)
                            saddle.addLine(to: CGPoint(x: seatCluster.x - 4, y: seatCluster.y - 16))
                            saddle.move(to: CGPoint(x: seatCluster.x - 20, y: seatCluster.y - 16))
                            saddle.addLine(to: CGPoint(x: seatCluster.x + 12, y: seatCluster.y - 16))
                            context.stroke(saddle, with: .color(frameColor), style: StrokeStyle(lineWidth: 4, lineCap: .round))

                            var cockpit = Path()
                            cockpit.move(to: headTop)
                            cockpit.addLine(to: barCenter)
                            cockpit.addLine(to: CGPoint(x: barCenter.x - 16, y: barCenter.y - 3))
                            cockpit.move(to: barCenter)
                            cockpit.addLine(to: CGPoint(x: barCenter.x + 14, y: barCenter.y + 4))
                            context.stroke(cockpit, with: .color(cockpitColor), style: StrokeStyle(lineWidth: selectedSystem == 4 ? 5 : 3.5, lineCap: .round))

                            let cogRadius = 7.0 + Double(8 - gear) * 1.4
                            let rearCog = CGRect(x: rearWheel.x - cogRadius, y: rearWheel.y - cogRadius, width: cogRadius * 2, height: cogRadius * 2)
                            let frontRing = CGRect(x: bb.x - 15, y: bb.y - 15, width: 30, height: 30)
                            context.fill(Path(ellipseIn: rearCog), with: .color(driveColor.opacity(0.28)))
                            context.stroke(Path(ellipseIn: rearCog), with: .color(driveColor), lineWidth: 2)
                            context.fill(Path(ellipseIn: frontRing), with: .color(driveColor.opacity(0.25)))
                            context.stroke(Path(ellipseIn: frontRing), with: .color(driveColor), lineWidth: 2.2)

                            let crankLen = 22.0
                            let pedal1 = CGPoint(x: bb.x + cos(crankAngle) * crankLen, y: bb.y + sin(crankAngle) * crankLen)
                            let pedal2 = CGPoint(x: bb.x - cos(crankAngle) * crankLen, y: bb.y - sin(crankAngle) * crankLen)
                            var crank = Path()
                            crank.move(to: pedal1)
                            crank.addLine(to: pedal2)
                            context.stroke(crank, with: .color(driveColor), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                            context.fill(Path(ellipseIn: CGRect(x: pedal1.x - 4, y: pedal1.y - 4, width: 8, height: 8)), with: .color(driveColor))

                            var chain = Path()
                            chain.move(to: CGPoint(x: rearWheel.x, y: rearWheel.y - cogRadius))
                            chain.addLine(to: CGPoint(x: bb.x, y: bb.y - 15))
                            chain.move(to: CGPoint(x: rearWheel.x, y: rearWheel.y + cogRadius))
                            chain.addLine(to: CGPoint(x: bb.x, y: bb.y + 15))
                            context.stroke(chain, with: .color(driveColor), style: StrokeStyle(lineWidth: selectedSystem == 2 ? 2.5 : 1.5, dash: [4, 2]))

                            let padOffset = braking ? 0.0 : -3.0
                            let brakePadFront = CGRect(x: frontWheel.x - wheelR * 0.42, y: frontWheel.y - wheelR - 3 + padOffset, width: 13, height: 8)
                            let brakePadRear = CGRect(x: rearWheel.x + wheelR * 0.25, y: rearWheel.y - wheelR - 3 + padOffset, width: 13, height: 8)
                            context.fill(Path(roundedRect: brakePadFront, cornerRadius: 2), with: .color(brakeColor))
                            context.fill(Path(roundedRect: brakePadRear, cornerRadius: 2), with: .color(brakeColor))

                            for sys in bikeSystems {
                                let pt = CGPoint(x: sys.hotspotX * w, y: sys.hotspotY * h)
                                let active = sys.id == selectedSystem
                                let r = active ? 8.0 : 5.5
                                let dot = CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)
                                context.fill(Path(ellipseIn: dot), with: .color(active ? .blue : .secondary.opacity(0.65)))
                                if active {
                                    let halo = CGRect(x: pt.x - 13, y: pt.y - 13, width: 26, height: 26)
                                    context.stroke(Path(ellipseIn: halo), with: .color(.blue.opacity(0.45)), lineWidth: 2)
                                }
                            }
                        }
                        .frame(width: \(canvasWidth), height: \(canvasHeight))
                        .onTapGesture(coordinateSpace: .local) { location in
                            pickHotspot(at: location, width: \(canvasWidth).0, height: \(canvasHeight).0)
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(bikeSystems) { sys in
                                    Button {
                                        withAnimation(.snappy) {
                                            selectedSystem = sys.id
                                        }
                                    } label: {
                                        Text(sys.name)
                                            .font(.caption)
                                            .bold()
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(
                                                selectedSystem == sys.id ? Color.blue : Color.secondary.opacity(0.12),
                                                in: Capsule()
                                            )
                                            .foregroundStyle(selectedSystem == sys.id ? .white : .primary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(activeSystem.name)
                                    .font(.headline)
                                Spacer()
                                Text(activeSystem.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Text(activeSystem.summary)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)

                            VStack(alignment: .leading, spacing: 4) {
                                ForEach(activeSystem.specs, id: \\.self) { spec in
                                    Label(spec, systemImage: "checkmark.circle.fill")
                                        .font(.caption)
                                        .foregroundStyle(.blue)
                                }
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))

                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Live 7-Speed Drivetrain & Power")
                                    .font(.subheadline)
                                    .bold()
                                Spacer()
                                Text("Gear \\(gear) (\\(cogTeeth[gear - 1])T) • \\(wattsRequired)W")
                                    .font(.caption)
                                    .bold()
                                    .foregroundStyle(.orange)
                                    .monospacedDigit()
                            }

                            Picker("Gear", selection: $gear) {
                                ForEach(1...7, id: \\.self) { g in
                                    Text("\\(g)").tag(g)
                                }
                            }
                            .pickerStyle(.segmented)

                            HStack {
                                Text("Cadence \\(Int(cadence)) RPM").frame(width: 112, alignment: .leading)
                                Slider(value: $cadence, in: 45...115, step: 5)
                            }
                            .font(.caption)

                            HStack {
                                Text("Hill \\(gradePercent >= 0 ? "+" : "")\\(Int(gradePercent))%").frame(width: 112, alignment: .leading)
                                Slider(value: $gradePercent, in: -5...12, step: 1)
                            }
                            .font(.caption)

                            Chart(gearCurve) { pt in
                                BarMark(
                                    x: .value("Gear", "G\\(pt.gear)"),
                                    y: .value("km/h", pt.speedKmh)
                                )
                                .foregroundStyle(pt.gear == gear ? Color.orange : Color.blue.opacity(0.35))
                                .cornerRadius(5)
                            }
                            .frame(height: 95)

                            HStack {
                                LabeledContent("Ratio", value: "\\(gearRatio.formatted(.number.precision(.fractionLength(2))))x")
                                Spacer()
                                LabeledContent("Speed", value: "\\(speedKmh.formatted(.number.precision(.fractionLength(1)))) km/h")
                                Spacer()
                                LabeledContent("Power", value: "\\(wattsRequired) W")
                            }
                            .font(.caption)
                            .monospacedDigit()
                        }
                        .padding(12)
                        .background(.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))

                        HStack {
                            if !statusNote.isEmpty {
                                Text(statusNote)
                                    .font(.caption)
                                    .foregroundStyle(.green)
                            }
                            Spacer()
                            Button("Explain \\(activeSystem.name) Maintenance") {
                                Task {
                                    try? await Host.sendPrompt("Give me a quick maintenance checklist for the \\(activeSystem.name) of a 7-speed city bike.")
                                    statusNote = "Prompt sent"
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                        }
                    }
                    .padding(16)
                }
                .onReceive(timer) { _ in
                    if isPedaling {
                        let factor = braking ? 0.15 : 1.0
                        let dCrank = (cadence / 60.0) * 2.0 * Double.pi * 0.05 * factor
                        crankAngle += dCrank
                        wheelAngle += dCrank * gearRatio
                    }
                }
            }
        }
        """

        return ShowcaseDemo(
            id: "iui-7speed-bike",
            title: "7-Speed Bike Simulator",
            subtitle: "Spinning Canvas crank/spokes, hill power model & gear Chart",
            symbol: "bicycle",
            section: .intelligentUI,
            badges: ["Timer Physics", "Canvas", "Gear Chart", "Intelligent UI"],
            macOSFitNote: "Upgraded GPT-6 Intelligent UI demo: live spinning wheels & crank synced to your exact cadence and gear ratio, braking deceleration, hill-grade power (Watts), and a 7-gear speed chart.",
            preferredStyle: .chatCard,
            chatPrompt: "Break down the design of a 7-speed bike.",
            files: [SourceFile(name: "SevenSpeedBike.swift", content: source)],
            defaultHostData: [:],
            defaultLocationFixture: nil,
            allowedNetworkHosts: []
        )
    }

    static func sundayLambRoast() -> ShowcaseDemo {
        let source = """
        import SwiftUI
        import Capabilities

        struct RoastIngredient: Identifiable {
            let id: String
            let name: String
            let basePerGuest: Double
            let unit: String
            let section: String
        }

        struct RoastStep: Identifiable {
            let id: Int
            let minutesBeforeServe: Int
            let title: String
            let detail: String
        }

        private let baseIngredients: [RoastIngredient] = [
            RoastIngredient(id: "lamb", name: "Bone-in leg of lamb", basePerGuest: 320, unit: "g", section: "Butcher"),
            RoastIngredient(id: "potatoes", name: "Yukon Gold potatoes", basePerGuest: 225, unit: "g", section: "Produce"),
            RoastIngredient(id: "carrots", name: "Heirloom carrots", basePerGuest: 110, unit: "g", section: "Produce"),
            RoastIngredient(id: "garlic", name: "Garlic cloves", basePerGuest: 1.5, unit: "cloves", section: "Produce"),
            RoastIngredient(id: "rosemary", name: "Fresh rosemary sprigs", basePerGuest: 0.75, unit: "sprigs", section: "Produce"),
            RoastIngredient(id: "oliveoil", name: "Extra-virgin olive oil", basePerGuest: 15, unit: "ml", section: "Pantry"),
            RoastIngredient(id: "wine", name: "Dry red wine (gravy)", basePerGuest: 45, unit: "ml", section: "Pantry"),
            RoastIngredient(id: "mint", name: "Fresh mint leaves", basePerGuest: 8, unit: "g", section: "Produce"),
        ]

        struct ContentView: View {
            @State private var guests = 6
            @State private var serveHour = 18
            @State private var doneness = 0
            @State private var checkedIDs: Set<String> = []
            @State private var activeTab = 0
            @State private var statusText = ""

            private var roastMinutes: Int {
                let weightKg = (320.0 * Double(guests)) / 1000.0
                let perKg = doneness == 0 ? 40.0 : (doneness == 1 ? 48.0 : 56.0)
                return max(55, Int((weightKg * perKg).rounded()))
            }

            private var targetTempC: Int {
                doneness == 0 ? 58 : (doneness == 1 ? 65 : 72)
            }

            private var timelineSteps: [RoastStep] {
                let startOven = roastMinutes + 45
                let putLambIn = roastMinutes + 30
                return [
                    RoastStep(id: 0, minutesBeforeServe: startOven + 30, title: "Temper & season lamb", detail: "Stud with garlic & rosemary, rub with olive oil, salt & cracked pepper."),
                    RoastStep(id: 1, minutesBeforeServe: startOven, title: "Preheat oven to 200°C", detail: "Place a heavy roasting tray on the lower rack."),
                    RoastStep(id: 2, minutesBeforeServe: putLambIn, title: "Roast lamb (\\(roastMinutes) min)", detail: "Roast until internal temp hits \\(targetTempC)°C."),
                    RoastStep(id: 3, minutesBeforeServe: 55, title: "Parboil & roast potatoes", detail: "Toss roughed-up potatoes in olive oil and roast beside the lamb."),
                    RoastStep(id: 4, minutesBeforeServe: 30, title: "Rest lamb & glaze carrots", detail: "Tent lamb loosely with foil; honey-roast carrots and reduce red wine gravy."),
                    RoastStep(id: 5, minutesBeforeServe: 0, title: "Carve & serve!", detail: "Slice against the grain with mint sauce and hot gravy."),
                ]
            }

            private func formattedAmount(for item: RoastIngredient) -> String {
                let total = item.basePerGuest * Double(guests)
                if item.unit == "g" && total >= 1000 {
                    let kg = total / 1000.0
                    return "\\(kg.formatted(.number.precision(.fractionLength(2)))) kg"
                }
                if total >= 20 {
                    return "\\(Int(total.rounded())) \\(item.unit)"
                }
                return "\\(Int(ceil(total))) \\(item.unit)"
            }

            private func clockLabel(minutesBefore: Int) -> String {
                let totalMinutes = serveHour * 60 - minutesBefore
                let normalized = ((totalMinutes % 1440) + 1440) % 1440
                let hour24 = normalized / 60
                let minute = normalized % 60
                let suffix = hour24 >= 12 ? "PM" : "AM"
                let hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24)
                let minText = minute < 10 ? "0\\(minute)" : "\\(minute)"
                return "\\(hour12):\\(minText) \\(suffix)"
            }

            private var shoppingListText: String {
                var lines = ["Sunday Lamb Roast (\\(guests) guests):"]
                for item in baseIngredients {
                    let mark = checkedIDs.contains(item.id) ? "[x]" : "[ ]"
                    lines.append("\\(mark) \\(item.name) — \\(formattedAmount(for: item))")
                }
                return lines.joined(separator: "\\n")
            }

            var body: some View {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Sunday Lamb Roast Menu")
                                    .font(.title3)
                                    .bold()
                                Text("Scaled live for \\(guests) guests • \\(roastMinutes) min roast")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            HStack(spacing: 8) {
                                Button {
                                    if guests > 2 { guests -= 1 }
                                } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .font(.title3)
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(.orange)

                                Text("\\(guests)")
                                    .font(.headline)
                                    .monospacedDigit()
                                    .frame(minWidth: 24)

                                Button {
                                    if guests < 14 { guests += 1 }
                                } label: {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.title3)
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(.orange)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(.orange.opacity(0.12), in: Capsule())
                        }

                        HStack(spacing: 10) {
                            Picker("Doneness", selection: $doneness) {
                                Text("Med-Rare").tag(0)
                                Text("Medium").tag(1)
                                Text("Well").tag(2)
                            }
                            .pickerStyle(.segmented)

                            Picker("Serve", selection: $serveHour) {
                                Text("1 PM").tag(13)
                                Text("2 PM").tag(14)
                                Text("6 PM").tag(18)
                                Text("7 PM").tag(19)
                            }
                            .frame(width: 90)
                        }

                        Picker("View", selection: $activeTab) {
                            Text("Shopping List (\\(checkedIDs.count)/\\(baseIngredients.count))").tag(0)
                            Text("Cooking Timeline").tag(1)
                        }
                        .pickerStyle(.segmented)

                        if activeTab == 0 {
                            VStack(spacing: 6) {
                                ForEach(baseIngredients) { item in
                                    let isChecked = checkedIDs.contains(item.id)
                                    Button {
                                        if isChecked {
                                            checkedIDs.remove(item.id)
                                        } else {
                                            checkedIDs.insert(item.id)
                                        }
                                    } label: {
                                        HStack {
                                            Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
                                                .foregroundStyle(isChecked ? .green : .secondary)
                                            VStack(alignment: .leading, spacing: 1) {
                                                Text(item.name)
                                                    .font(.subheadline)
                                                    .strikethrough(isChecked)
                                                    .foregroundStyle(isChecked ? .secondary : .primary)
                                                Text(item.section)
                                                    .font(.caption2)
                                                    .foregroundStyle(.secondary)
                                            }
                                            Spacer()
                                            Text(formattedAmount(for: item))
                                                .font(.subheadline)
                                                .bold()
                                                .monospacedDigit()
                                                .foregroundStyle(.orange)
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 8)
                                        .background(.secondary.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        } else {
                            VStack(alignment: .leading, spacing: 10) {
                                ForEach(timelineSteps) { step in
                                    HStack(alignment: .top, spacing: 10) {
                                        Text(clockLabel(minutesBefore: step.minutesBeforeServe))
                                            .font(.caption)
                                            .bold()
                                            .monospacedDigit()
                                            .foregroundStyle(.orange)
                                            .frame(width: 68, alignment: .trailing)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(step.title)
                                                .font(.subheadline)
                                                .bold()
                                            Text(step.detail)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                    }
                                    .padding(10)
                                    .background(.secondary.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
                                }
                            }
                        }

                        HStack(spacing: 8) {
                            Button("Copy List") {
                                Task {
                                    try? await Host.copy(shoppingListText)
                                    statusText = "Shopping list copied!"
                                }
                            }
                            .buttonStyle(.bordered)

                            Button("Suggest Wine Pairing") {
                                Task {
                                    try? await Host.sendPrompt("Suggest 3 red wine pairings for a Sunday leg of lamb roast for \\(guests) guests with rosemary and mint sauce.")
                                    statusText = "Asked host!"
                                }
                            }
                            .buttonStyle(.borderedProminent)

                            Spacer()

                            if !statusText.isEmpty {
                                Text(statusText)
                                    .font(.caption)
                                    .foregroundStyle(.green)
                            }
                        }
                    }
                    .padding(16)
                }
            }
        }
        """

        return ShowcaseDemo(
            id: "iui-lamb-roast",
            title: "Sunday Lamb Roast Planner",
            subtitle: "Dynamic guest counter, scaled shopping list & roast timeline",
            symbol: "fork.knife",
            section: .intelligentUI,
            badges: ["Dynamic Scaling", "Checklist", "Timeline", "Intelligent UI"],
            macOSFitNote: "Inspired by OpenAI's GPT-6 Sunday lamb roast demo: tap − / + to scale every ingredient and automatically recalculate oven roast duration and serving-time milestones.",
            preferredStyle: .chatCard,
            chatPrompt: "Help me plan a Sunday lamb roast menu for friends.",
            files: [SourceFile(name: "SundayLambRoast.swift", content: source)],
            defaultHostData: [:],
            defaultLocationFixture: nil,
            allowedNetworkHosts: []
        )
    }

    static func compoundSavingsCalculator() -> ShowcaseDemo {
        let source = """
        import SwiftUI
        import Charts
        import Capabilities

        struct YearPoint: Identifiable {
            let id: Int
            let year: Int
            let contributed: Double
            let growth: Double
            var total: Double { contributed + growth }
        }

        struct ContentView: View {
            @State private var initialAmount = 10_000.0
            @State private var monthlyDeposit = 600.0
            @State private var annualRate = 7.5
            @State private var years = 15.0
            @State private var selectedYear: Int? = 15
            @State private var copied = false

            private var points: [YearPoint] {
                var result: [YearPoint] = []
                let monthlyRate = (annualRate / 100.0) / 12.0
                var balance = initialAmount
                var contributed = initialAmount
                let count = Int(years)
                for yr in 1...count {
                    for _ in 0..<12 {
                        balance = balance * (1.0 + monthlyRate) + monthlyDeposit
                        contributed += monthlyDeposit
                    }
                    result.append(YearPoint(id: yr, year: yr, contributed: contributed, growth: max(0, balance - contributed)))
                }
                return result
            }

            private var focusPoint: YearPoint? {
                if let selectedYear, let found = points.first(where: { $0.year == selectedYear }) {
                    return found
                }
                return points.last
            }

            var body: some View {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Compound Growth Calculator")
                                    .font(.title3)
                                    .bold()
                                Text("Compare contributions vs compounding in real time")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("7.5%") { annualRate = 7.5 }.buttonStyle(.bordered).controlSize(.small)
                            Button("10%") { annualRate = 10.0 }.buttonStyle(.bordered).controlSize(.small)
                        }

                        if let focus = focusPoint {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Year \\(focus.year) Total")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                    Text(Int(focus.total), format: .currency(code: "USD").precision(.fractionLength(0)))
                                        .font(.headline)
                                        .bold()
                                        .foregroundStyle(.blue)
                                        .monospacedDigit()
                                }
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.blue.opacity(0.09), in: RoundedRectangle(cornerRadius: 10))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Contributed")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                    Text(Int(focus.contributed), format: .currency(code: "USD").precision(.fractionLength(0)))
                                        .font(.headline)
                                        .bold()
                                        .monospacedDigit()
                                }
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Growth")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                    Text(Int(focus.growth), format: .currency(code: "USD").precision(.fractionLength(0)))
                                        .font(.headline)
                                        .bold()
                                        .foregroundStyle(.green)
                                        .monospacedDigit()
                                }
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.green.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                            }
                        }

                        Chart(points) { pt in
                            BarMark(
                                x: .value("Year", pt.year),
                                y: .value("Amount", pt.contributed)
                            )
                            .foregroundStyle(by: .value("Source", "Contributions"))

                            BarMark(
                                x: .value("Year", pt.year),
                                y: .value("Amount", pt.growth)
                            )
                            .foregroundStyle(by: .value("Source", "Compound Growth"))
                        }
                        .chartXAxis {
                            AxisMarks(values: .stride(by: 5)) {
                                AxisGridLine()
                                AxisTick()
                                AxisValueLabel()
                            }
                        }
                        .chartXSelection(value: $selectedYear)
                        .frame(height: 175)

                        VStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Text("Starting Balance")
                                    Spacer()
                                    Text(Int(initialAmount), format: .currency(code: "USD").precision(.fractionLength(0)))
                                        .bold()
                                        .monospacedDigit()
                                }
                                Slider(value: $initialAmount, in: 0...100_000, step: 1_000)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Text("Monthly Contribution")
                                    Spacer()
                                    Text(Int(monthlyDeposit), format: .currency(code: "USD").precision(.fractionLength(0)))
                                        .bold()
                                        .monospacedDigit()
                                }
                                Slider(value: $monthlyDeposit, in: 100...3_000, step: 50)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Text("Annual Return")
                                    Spacer()
                                    Text("\\(annualRate.formatted(.number.precision(.fractionLength(1))))%")
                                        .bold()
                                        .monospacedDigit()
                                }
                                Slider(value: $annualRate, in: 2...14, step: 0.5)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Text("Time Horizon")
                                    Spacer()
                                    Text("\\(Int(years)) years")
                                        .bold()
                                        .monospacedDigit()
                                }
                                Slider(value: $years, in: 5...35, step: 1)
                            }
                        }
                        .font(.caption)

                        HStack {
                            Button(copied ? "Copied!" : "Copy Projection") {
                                Task {
                                    let total = Int(points.last?.total ?? 0)
                                    try? await Host.copy("Starting $\\(Int(initialAmount)) + $\\(Int(monthlyDeposit))/mo at \\(annualRate)% for \\(Int(years))y = $\\(total)")
                                    copied = true
                                }
                            }
                            .buttonStyle(.bordered)
                            Spacer()
                            Button("Compare Roth vs Taxable") {
                                Task {
                                    try? await Host.sendPrompt("Compare a Roth IRA vs taxable brokerage for $\\(Int(monthlyDeposit))/month over \\(Int(years)) years at \\(annualRate)% return.")
                                }
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                    .padding(16)
                }
            }
        }
        """

        return ShowcaseDemo(
            id: "iui-compound-calc",
            title: "Compound Savings Calculator",
            subtitle: "Live sliders, stacked Swift Charts & interactive scrubbing",
            symbol: "chart.bar.xaxis.ascending",
            section: .intelligentUI,
            badges: ["Calculator", "Charts", "Strides", "Intelligent UI"],
            macOSFitNote: "Dynamic on-demand financial calculator inside chat: drag sliders to explore compound growth and scrub any year on the chart without re-prompting.",
            preferredStyle: .chatCard,
            chatPrompt: "Build an interactive compound savings calculator so I can compare monthly contributions and return rates.",
            files: [SourceFile(name: "CompoundCalculator.swift", content: source)],
            defaultHostData: [:],
            defaultLocationFixture: nil,
            allowedNetworkHosts: []
        )
    }

    static func interactiveStudyQuiz() -> ShowcaseDemo {
        let source = """
        import SwiftUI
        import Capabilities

        struct QuizQuestion: Identifiable {
            let id: Int
            let topic: String
            let prompt: String
            let choices: [String]
            let correctIndex: Int
            let explanation: String
        }

        private let quizQuestions: [QuizQuestion] = [
            QuizQuestion(
                id: 0,
                topic: "SwiftUI Identity",
                prompt: "Why does SwiftUI preserve a child view's @State across parent re-renders?",
                choices: [
                    "Structural identity keys state by the view's position in the view tree",
                    "Every SwiftUI struct is allocated on the heap like a class",
                    "SwiftUI hashes the view's rendered pixels on each frame",
                    "State variables are stored in UserDefaults automatically",
                ],
                correctIndex: 0,
                explanation: "SwiftUI ties @State storage to structural identity (position in the static type tree) and explicit ForEach ids, releasing it only when that identity leaves the tree."
            ),
            QuizQuestion(
                id: 1,
                topic: "Sandboxed Capabilities",
                prompt: "How should an untrusted interpreted UI read local host data safely?",
                choices: [
                    "Read ~/.config files directly via FileManager",
                    "Link CoreLocation and Foundation Process directly",
                    "Call a narrow, host-granted async capability like HostData.read(_:)",
                    "Bypass NetworkPolicy with raw sockets",
                ],
                correctIndex: 2,
                explanation: "Capability APIs expose only the curated data or actions the host explicitly grants per session, logging typed refusals when revoked."
            ),
            QuizQuestion(
                id: 2,
                topic: "Streaming Compilation",
                prompt: "When can a declaration-granularity streaming compiler render the first live SwiftUI frame?",
                choices: [
                    "Only after the entire HTTP stream closes and EOF arrives",
                    "As soon as ContentView and its referenced top-level declarations close cleanly",
                    "After every single character via full AST recompilation",
                    "Only after invoking xcodebuild in the background",
                ],
                correctIndex: 1,
                explanation: "TopLevelBoundaryScanner skips mid-declaration chunks in O(chunk) time and compiles the completed prefix as soon as ContentView is complete."
            ),
            QuizQuestion(
                id: 3,
                topic: "Lazy Rows",
                prompt: "What keeps a 10,000-row List responsive without building every row up front?",
                choices: [
                    "Rendering every row into a single bitmap once",
                    "Building only visible/leased rows on demand when SwiftUI asks for them",
                    "Running SwiftUI layout on a background thread",
                    "Disabling state inside list rows",
                ],
                correctIndex: 1,
                explanation: "Leased lazy rows allocate and rebuild only the rows SwiftUI currently realizes, releasing row state immediately when cells scroll offscreen."
            ),
        ]

        struct ContentView: View {
            @State private var index = 0
            @State private var selectedChoice: Int? = nil
            @State private var score = 0
            @State private var missedTopics: [String] = []
            @State private var finished = false

            private var current: QuizQuestion {
                quizQuestions[index]
            }

            private func choose(_ choice: Int) {
                guard selectedChoice == nil else { return }
                withAnimation(.snappy) {
                    selectedChoice = choice
                    if choice == current.correctIndex {
                        score += 1
                    } else {
                        missedTopics.append(current.topic)
                    }
                }
            }

            private func advance() {
                if index + 1 < quizQuestions.count {
                    withAnimation(.snappy) {
                        index += 1
                        selectedChoice = nil
                    }
                } else {
                    withAnimation(.snappy) {
                        finished = true
                    }
                }
            }

            private func restart() {
                withAnimation(.snappy) {
                    index = 0
                    selectedChoice = nil
                    score = 0
                    missedTopics = []
                    finished = false
                }
            }

            var body: some View {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Label("Interactive Quiz", systemImage: "graduationcap.fill")
                            .font(.headline)
                        Spacer()
                        Text("Score \\(score)/\\(quizQuestions.count)")
                            .font(.caption)
                            .bold()
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(.blue.opacity(0.12), in: Capsule())
                            .foregroundStyle(.blue)
                    }

                    ProgressView(value: Double(finished ? quizQuestions.count : index + (selectedChoice == nil ? 0 : 1)), total: Double(quizQuestions.count))

                    if finished {
                        VStack(spacing: 12) {
                            Image(systemName: score == quizQuestions.count ? "trophy.fill" : "sparkles")
                                .font(.largeTitle)
                                .foregroundStyle(.orange)
                            Text("You scored \\(score) out of \\(quizQuestions.count)!")
                                .font(.title3)
                                .bold()
                            if missedTopics.isEmpty {
                                Text("Perfect score across every topic.")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("Review next: \\(missedTopics.joined(separator: ", "))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            HStack(spacing: 10) {
                                Button("Try Again") {
                                    restart()
                                }
                                .buttonStyle(.bordered)

                                Button("Drill Missed Topics") {
                                    Task {
                                        let topics = missedTopics.isEmpty ? "advanced SwiftUI performance" : missedTopics.joined(separator: ", ")
                                        try? await Host.sendPrompt("Give me 3 harder follow-up questions focused on: \\(topics)")
                                    }
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                    } else {
                        Text("Question \\(index + 1) of \\(quizQuestions.count) • \\(current.topic)")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Text(current.prompt)
                            .font(.body)
                            .bold()

                        VStack(spacing: 8) {
                            ForEach(0..<current.choices.count, id: \\.self) { idx in
                                let isChosen = selectedChoice == idx
                                let isCorrect = idx == current.correctIndex
                                let bg: Color = selectedChoice == nil
                                    ? Color.secondary.opacity(0.08)
                                    : (isCorrect ? Color.green.opacity(0.16) : (isChosen ? Color.red.opacity(0.16) : Color.secondary.opacity(0.05)))
                                let icon: String = selectedChoice == nil
                                    ? "circle"
                                    : (isCorrect ? "checkmark.circle.fill" : (isChosen ? "xmark.circle.fill" : "circle"))
                                let iconColor: Color = selectedChoice == nil
                                    ? .secondary
                                    : (isCorrect ? .green : (isChosen ? .red : .secondary))

                                Button {
                                    choose(idx)
                                } label: {
                                    HStack(alignment: .top, spacing: 10) {
                                        Image(systemName: icon)
                                            .foregroundStyle(iconColor)
                                            .padding(.top, 2)
                                        Text(current.choices[idx])
                                            .font(.subheadline)
                                            .multilineTextAlignment(.leading)
                                        Spacer()
                                    }
                                    .padding(11)
                                    .background(bg, in: RoundedRectangle(cornerRadius: 10))
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        if selectedChoice != nil {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(current.explanation)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                HStack {
                                    Spacer()
                                    Button(index + 1 < quizQuestions.count ? "Next Question" : "See Results") {
                                        advance()
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .controlSize(.small)
                                }
                            }
                            .padding(11)
                            .background(.blue.opacity(0.07), in: RoundedRectangle(cornerRadius: 10))
                        }
                    }
                }
                .padding(16)
            }
        }
        """

        return ShowcaseDemo(
            id: "iui-study-quiz",
            title: "Interactive Study Quiz",
            subtitle: "Multiple-choice cards, instant feedback & follow-up drills",
            symbol: "checkmark.seal.fill",
            section: .intelligentUI,
            badges: ["Quiz", "Animations", "Host.sendPrompt", "Intelligent UI"],
            macOSFitNote: "Interactive learning card in chat: tap answers for immediate visual feedback and explanations, then launch targeted follow-up drills via Host.sendPrompt.",
            preferredStyle: .chatCard,
            chatPrompt: "Quiz me on SwiftUI identity, capabilities, and streaming compilation with instant explanations.",
            files: [SourceFile(name: "StudyQuiz.swift", content: source)],
            defaultHostData: [:],
            defaultLocationFixture: nil,
            allowedNetworkHosts: []
        )
    }

    static func groupBillSplitter() -> ShowcaseDemo {
        let source = """
        import SwiftUI
        import Charts
        import Capabilities

        struct BillSlice: Identifiable {
            let id: String
            let label: String
            let amount: Double
        }

        struct Diner: Identifiable {
            let id: String
            let name: String
            let meal: Double
            var included: Bool
        }

        struct ContentView: View {
            @State private var diners: [Diner] = [
                Diner(id: "alex", name: "Alex", meal: 34.0, included: true),
                Diner(id: "maya", name: "Maya", meal: 28.5, included: true),
                Diner(id: "sam", name: "Sam", meal: 41.0, included: true),
                Diner(id: "priya", name: "Priya", meal: 26.5, included: true),
            ]
            @State private var sharedStarters = 24.0
            @State private var tipPercent = 20.0
            @State private var taxPercent = 8.75
            @State private var splitEvenly = false
            @State private var copied = false

            private var activeDiners: [Diner] {
                diners.filter { $0.included }
            }

            private var mealsSubtotal: Double {
                var sum = 0.0
                for d in activeDiners { sum += d.meal }
                return sum + sharedStarters
            }

            private var taxAmount: Double {
                mealsSubtotal * (taxPercent / 100.0)
            }

            private var tipAmount: Double {
                mealsSubtotal * (tipPercent / 100.0)
            }

            private var grandTotal: Double {
                mealsSubtotal + taxAmount + tipAmount
            }

            private var slices: [BillSlice] {
                [
                    BillSlice(id: "food", label: "Food", amount: mealsSubtotal),
                    BillSlice(id: "tip", label: "Tip", amount: tipAmount),
                    BillSlice(id: "tax", label: "Tax", amount: taxAmount),
                ]
            }

            private func share(for diner: Diner) -> Double {
                let count = max(activeDiners.count, 1)
                if splitEvenly {
                    return grandTotal / Double(count)
                }
                let base = diner.meal + sharedStarters / Double(count)
                return base * (1.0 + (tipPercent + taxPercent) / 100.0)
            }

            private var summaryText: String {
                var lines = ["Dinner Split — Total \\(grandTotal.formatted(.currency(code: "USD"))) (Tip \\(Int(tipPercent))%):"]
                for diner in activeDiners {
                    lines.append("• \\(diner.name): \\(share(for: diner).formatted(.currency(code: "USD")))")
                }
                return lines.joined(separator: "\\n")
            }

            var body: some View {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Group Dinner Splitter")
                                    .font(.title3)
                                    .bold()
                                Text("\\(activeDiners.count) diners • Shared starters $\\(Int(sharedStarters))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(grandTotal, format: .currency(code: "USD"))
                                .font(.title2)
                                .bold()
                                .foregroundStyle(.green)
                                .monospacedDigit()
                        }

                        HStack(spacing: 12) {
                            Chart(slices) { slice in
                                SectorMark(
                                    angle: .value("Amount", slice.amount),
                                    innerRadius: .ratio(0.55)
                                )
                                .foregroundStyle(by: .value("Part", slice.label))
                            }
                            .frame(width: 115, height: 115)

                            VStack(alignment: .leading, spacing: 6) {
                                LabeledContent("Subtotal", value: mealsSubtotal.formatted(.currency(code: "USD")))
                                LabeledContent("Tax (\\(taxPercent.formatted(.number.precision(.fractionLength(2))))%)", value: taxAmount.formatted(.currency(code: "USD")))
                                LabeledContent("Tip (\\(Int(tipPercent))%)", value: tipAmount.formatted(.currency(code: "USD")))
                                Toggle("Split evenly", isOn: $splitEvenly)
                                    .toggleStyle(.switch)
                            }
                            .font(.caption)
                            .monospacedDigit()
                        }

                        HStack(spacing: 6) {
                            Text("Tip:")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            ForEach([15, 18, 20, 25], id: \\.self) { pct in
                                Button("\\(pct)%") {
                                    tipPercent = Double(pct)
                                }
                                .buttonStyle(.bordered)
                                .tint(Int(tipPercent) == pct ? .green : .secondary)
                                .controlSize(.small)
                            }
                            Spacer()
                        }

                        VStack(spacing: 6) {
                            ForEach(0..<diners.count, id: \\.self) { idx in
                                let diner = diners[idx]
                                Button {
                                    diners[idx].included.toggle()
                                } label: {
                                    HStack {
                                        Image(systemName: diner.included ? "checkmark.circle.fill" : "circle")
                                            .foregroundStyle(diner.included ? .green : .secondary)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(diner.name)
                                                .font(.subheadline)
                                                .bold()
                                                .foregroundStyle(diner.included ? .primary : .secondary)
                                            Text("Entree \\(diner.meal.formatted(.currency(code: "USD")))")
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Text(diner.included ? share(for: diner).formatted(.currency(code: "USD")) : "$0.00")
                                            .font(.subheadline)
                                            .bold()
                                            .monospacedDigit()
                                            .foregroundStyle(diner.included ? .primary : .secondary)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                                    .background(.secondary.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        HStack {
                            Button(copied ? "Copied Split!" : "Copy Split Summary") {
                                Task {
                                    try? await Host.copy(summaryText)
                                    copied = true
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            Spacer()
                            Button("Add $12 Starter") {
                                sharedStarters += 12
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .padding(16)
                }
            }
        }
        """

        return ShowcaseDemo(
            id: "iui-bill-splitter",
            title: "Group Bill Splitter",
            subtitle: "Per-diner toggle, live tip/tax donut chart & copy summary",
            symbol: "dollarsign.circle.fill",
            section: .intelligentUI,
            badges: ["Bill Splitter", "SectorMark", "Host.copy", "Intelligent UI"],
            macOSFitNote: "Instant utility mini-app inside chat: toggle diners, switch between itemized and even split, adjust tip %, and copy the breakdown straight to your clipboard.",
            preferredStyle: .chatCard,
            chatPrompt: "Split our group dinner bill with custom tip, shared starters, and per-person breakdown.",
            files: [SourceFile(name: "BillSplitter.swift", content: source)],
            defaultHostData: [:],
            defaultLocationFixture: nil,
            allowedNetworkHosts: []
        )
    }
}
