import PaperPlane
import Foundation

enum IntelligentUIDemos {
    static func all(compact: Bool) -> [ShowcaseDemo] {
        [
            BookingAgentDemo.demo(),
            sevenSpeedBike(compact: compact),
            sundayLambRoast(),
            compoundSavingsCalculator(),
            interactiveStudyQuiz(),
            groupBillSplitter(),
        ]
    }

    static func sevenSpeedBike(compact: Bool) -> ShowcaseDemo {
        let canvasWidth = compact ? 344 : 500
        let canvasHeight = compact ? 236 : 300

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
        }

        struct GearChartPoint: Identifiable {
            let id: Int
            let gear: Int
            let speedKmh: Double
        }

        private let bikeSystems: [BikeSystem] = [
            BikeSystem(
                id: 0,
                name: "All",
                subtitle: "Complete 7-speed city bicycle",
                summary: "Drag the Explode slider to separate every mechanical assembly along its mounting axis, or select any subsystem to inspect how it fits together.",
                specs: ["Total weight: 11.4 kg", "7-speed 1x drivetrain (42T / 14-28T)", "700x32c tires • dual-pivot rim brakes"]
            ),
            BikeSystem(
                id: 1,
                name: "Frame",
                subtitle: "Chromoly diamond frame & saddle",
                summary: "Double-butted chromoly steel diamond frame pairs a horizontal top tube with a tapered seatpost and contoured saddle, absorbing road buzz while staying laterally stiff.",
                specs: ["Head tube angle: 72.5°", "Wheelbase: 1,035 mm", "Seatpost: 27.2 mm alloy micro-adjust"]
            ),
            BikeSystem(
                id: 2,
                name: "Wheels",
                subtitle: "700c alloy rims, hubs & fork",
                summary: "Double-wall 700c rims laced with stainless spokes mount to a curved chromoly fork up front and horizontal dropouts in the rear.",
                specs: ["Rim size: 700c (622 mm)", "Tire: 32 mm puncture-belted", "Pressure: 65-80 PSI"]
            ),
            BikeSystem(
                id: 3,
                name: "Drivetrain",
                subtitle: "42T chainring, 7-cog cassette & derailleur",
                summary: "A single 42T front chainring drives a 7-speed 14-28T rear cassette. The spring-loaded rear derailleur shifts the chain laterally across cogs and maintains chain tension.",
                specs: ["Front chainring: 42T alloy", "Rear cassette: 14-28T (7 cogs)", "Rear derailleur: 7-speed indexed cage"]
            ),
            BikeSystem(
                id: 4,
                name: "Brakes",
                subtitle: "Control at the rim",
                summary: "Dual-pivot alloy calipers at the fork crown and seatstay bridge squeeze replaceable rubber pads symmetrically against the machined rim brake track.",
                specs: ["Type: Dual-pivot caliper", "Reach: 47-57 mm", "Cable: Stainless steel housing"]
            ),
            BikeSystem(
                id: 5,
                name: "Cockpit",
                subtitle: "Quill stem, swept bars & 7-speed shifter",
                summary: "A forged quill stem lifts swept-back city bars for an upright posture, placing brake levers and the indexed 7-speed thumb shifter right under your hands.",
                specs: ["Bar width: 600 mm", "Sweep: 15° ergonomic back-sweep", "Shifter: 7-speed indexed thumb"]
            ),
        ]

        private let cogTeeth = [28, 24, 21, 18, 16, 15, 14]

        struct ContentView: View {
            let timer = Timer.publish(every: 0.04, on: .main, in: .common).autoconnect()
            @State private var selectedSystem = 0
            @State private var explodeAmount = 0.0
            @State private var targetExplode: Double? = nil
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
                let effectiveCadence = braking ? cadence * 0.15 : cadence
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

            private func systemOpacity(_ systemID: Int) -> Double {
                if selectedSystem == 0 || selectedSystem == systemID { return 1.0 }
                return 0.24
            }

            private func pickSystem(at location: CGPoint, width: Double, height: Double) {
                let s = min(width / 500.0, height / 300.0)
                let ox = (width - 500.0 * s) / 2.0
                let oy = (height - 300.0 * s) / 2.0
                let lx = (location.x - ox) / s
                let ly = (location.y - oy) / s
                let e = explodeAmount

                let anchors: [CGPoint] = [
                    CGPoint(x: 245, y: 140),
                    CGPoint(x: 256, y: 132),
                    CGPoint(x: 360 + 46 * e, y: 196 + 14 * e),
                    CGPoint(x: 232, y: 202 + 36 * e),
                    CGPoint(x: 342 + 24 * e, y: 144 - 16 * e),
                    CGPoint(x: 320 + 10 * e, y: 74 - 34 * e),
                ]
                var bestID = 1
                var bestDist = 1e12
                for id in 1...5 {
                    let dx = lx - anchors[id].x
                    let dy = ly - anchors[id].y
                    let d = dx * dx + dy * dy
                    if d < bestDist {
                        bestDist = d
                        bestID = id
                    }
                }
                let rearWheelDx = lx - (140 - 44 * e)
                let rearWheelDy = ly - (196 + 14 * e)
                if rearWheelDx * rearWheelDx + rearWheelDy * rearWheelDy < bestDist {
                    bestID = 2
                }
                withAnimation(.snappy) {
                    selectedSystem = selectedSystem == bestID ? 0 : bestID
                }
            }

            var body: some View {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("7-Speed Bike — Exploded View")
                                    .font(.title3)
                                    .bold()
                                Text("Scrub to compose or decompose • tap any part to isolate")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button {
                                isPedaling.toggle()
                            } label: {
                                Image(systemName: isPedaling ? "pause.fill" : "play.fill")
                            }
                            .buttonStyle(.bordered)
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
                            context.fill(Path(roundedRect: bg, cornerRadius: 16), with: .color(.secondary.opacity(0.05)))

                            let s = min(w / 500.0, h / 300.0)
                            let ox = (w - 500.0 * s) / 2.0
                            let oy = (h - 300.0 * s) / 2.0
                            let e = explodeAmount

                            func pt(_ x: Double, _ y: Double) -> CGPoint {
                                CGPoint(x: ox + x * s, y: oy + y * s)
                            }

                            var dotGrid = Path()
                            var gx = 24.0
                            while gx < w - 12 {
                                var gy = 24.0
                                while gy < h - 12 {
                                    dotGrid.addEllipse(in: CGRect(x: gx - 0.7, y: gy - 0.7, width: 1.4, height: 1.4))
                                    gy += 24
                                }
                                gx += 24
                            }
                            context.fill(dotGrid, with: .color(.secondary.opacity(0.16)))

                            let rearDropout = pt(140, 196)
                            let bbSocket = pt(232, 200)
                            let seatCollar = pt(196, 114)
                            let headTop = pt(322, 104)
                            let headBot = pt(331, 134)
                            let rearBridge = pt(169, 149)

                            let rearWheelCenter = pt(140 - 50 * e, 196 + 14 * e)
                            let cassetteCenter = pt(140 - 20 * e, 196 + 14 * e)
                            let frontWheelCenter = pt(360 + 50 * e, 196 + 14 * e)
                            let forkCrown = pt(334 + 20 * e, 142 + 12 * e)
                            let forkTip = pt(360 + 20 * e, 196 + 12 * e)
                            let cockpitShiftX = 10 * e
                            let cockpitShiftY = -34 * e
                            let saddleShiftX = -10 * e
                            let saddleShiftY = -32 * e
                            let driveShiftY = 36 * e
                            let frontBrakePos = pt(342 + 24 * e, 144 - 16 * e)
                            let rearBrakePos = pt(169 - 22 * e, 149 - 24 * e)

                            if e > 0.02 {
                                var guides = Path()
                                guides.move(to: rearDropout)
                                guides.addLine(to: rearWheelCenter)
                                guides.move(to: headBot)
                                guides.addLine(to: forkCrown)
                                guides.move(to: forkTip)
                                guides.addLine(to: frontWheelCenter)
                                guides.move(to: headTop)
                                guides.addLine(to: pt(322 + cockpitShiftX, 104 + cockpitShiftY))
                                guides.move(to: seatCollar)
                                guides.addLine(to: pt(196 + saddleShiftX, 114 + saddleShiftY))
                                guides.move(to: bbSocket)
                                guides.addLine(to: pt(232, 200 + driveShiftY))
                                guides.move(to: rearBridge)
                                guides.addLine(to: rearBrakePos)
                                guides.move(to: forkCrown)
                                guides.addLine(to: frontBrakePos)
                                context.stroke(
                                    guides,
                                    with: .color(.blue.opacity(min(e * 0.6, 0.48))),
                                    style: StrokeStyle(lineWidth: 1.1, dash: [4, 4])
                                )
                            }

                            let wheelOp = systemOpacity(2)
                            let wheelAccent: Color = selectedSystem == 2 ? .blue : .primary
                            let wheelR = 54.0 * s
                            let rimR = 47.5 * s
                            let hubR = 7.0 * s

                            for center in [rearWheelCenter, frontWheelCenter] {
                                let tireRect = CGRect(x: center.x - wheelR, y: center.y - wheelR, width: wheelR * 2, height: wheelR * 2)
                                context.stroke(Path(ellipseIn: tireRect), with: .color(wheelAccent.opacity(0.86 * wheelOp)), lineWidth: 7.2 * s)

                                let rimRect = CGRect(x: center.x - rimR, y: center.y - rimR, width: rimR * 2, height: rimR * 2)
                                context.stroke(Path(ellipseIn: rimRect), with: .color(.secondary.opacity(0.7 * wheelOp)), lineWidth: 2.2 * s)

                                var spokes = Path()
                                for idx in 0..<12 {
                                    let ang = wheelAngle + Double(idx) * Double.pi / 6.0
                                    spokes.move(to: CGPoint(x: center.x + cos(ang) * hubR, y: center.y + sin(ang) * hubR))
                                    spokes.addLine(to: CGPoint(x: center.x + cos(ang) * (rimR - 1), y: center.y + sin(ang) * (rimR - 1)))
                                }
                                context.stroke(spokes, with: .color(.secondary.opacity(0.55 * wheelOp)), lineWidth: 0.9 * s)

                                let hubRect = CGRect(x: center.x - hubR, y: center.y - hubR, width: hubR * 2, height: hubR * 2)
                                context.fill(Path(ellipseIn: hubRect), with: .color(wheelAccent.opacity(0.75 * wheelOp)))
                            }

                            var fork = Path()
                            fork.move(to: pt(331 + 20 * e, 134 + 12 * e))
                            fork.addLine(to: forkCrown)
                            fork.addQuadCurve(to: forkTip, control: pt(342 + 20 * e, 178 + 12 * e))
                            context.stroke(fork, with: .color((selectedSystem == 2 ? Color.blue : Color.teal).opacity(wheelOp)), style: StrokeStyle(lineWidth: 4.5 * s, lineCap: .round))

                            let frameOp = systemOpacity(1)
                            let frameMain: Color = selectedSystem == 1 ? .blue : .teal
                            var stays = Path()
                            stays.move(to: rearDropout)
                            stays.addLine(to: seatCollar)
                            stays.move(to: rearDropout)
                            stays.addLine(to: bbSocket)
                            context.stroke(stays, with: .color(frameMain.opacity(0.9 * frameOp)), style: StrokeStyle(lineWidth: 3.6 * s, lineCap: .round, lineJoin: .round))

                            var mainTri = Path()
                            mainTri.move(to: seatCollar)
                            mainTri.addLine(to: headTop)
                            mainTri.addLine(to: headBot)
                            mainTri.addLine(to: bbSocket)
                            mainTri.addLine(to: seatCollar)
                            context.stroke(mainTri, with: .color(frameMain.opacity(frameOp)), style: StrokeStyle(lineWidth: 5.4 * s, lineCap: .round, lineJoin: .round))

                            var topHighlight = Path()
                            topHighlight.move(to: pt(201, 113))
                            topHighlight.addLine(to: pt(318, 103))
                            context.stroke(topHighlight, with: .color(.white.opacity(0.38 * frameOp)), style: StrokeStyle(lineWidth: 1.3 * s, lineCap: .round))

                            let bbShell = CGRect(x: bbSocket.x - 6.5 * s, y: bbSocket.y - 6.5 * s, width: 13 * s, height: 13 * s)
                            context.fill(Path(ellipseIn: bbShell), with: .color(frameMain.opacity(frameOp)))

                            let postBase = pt(196 + saddleShiftX, 114 + saddleShiftY)
                            let postTop = pt(188 + saddleShiftX, 86 + saddleShiftY)
                            var seatpost = Path()
                            seatpost.move(to: postBase)
                            seatpost.addLine(to: postTop)
                            context.stroke(seatpost, with: .color(.secondary.opacity(0.85 * frameOp)), style: StrokeStyle(lineWidth: 3.6 * s, lineCap: .round))

                            var saddle = Path()
                            saddle.move(to: pt(165 + saddleShiftX, 82 + saddleShiftY))
                            saddle.addQuadCurve(to: pt(212 + saddleShiftX, 85 + saddleShiftY), control: pt(186 + saddleShiftX, 76 + saddleShiftY))
                            saddle.addQuadCurve(to: pt(190 + saddleShiftX, 91 + saddleShiftY), control: pt(206 + saddleShiftX, 92 + saddleShiftY))
                            saddle.addQuadCurve(to: pt(165 + saddleShiftX, 82 + saddleShiftY), control: pt(172 + saddleShiftX, 91 + saddleShiftY))
                            saddle.closeSubpath()
                            context.fill(saddle, with: .color(Color.primary.opacity(0.88 * frameOp)))

                            let cockpitOp = systemOpacity(5)
                            let cockpitColor: Color = selectedSystem == 5 ? .purple : .primary
                            let stemBase = pt(322 + cockpitShiftX, 104 + cockpitShiftY)
                            let stemElbow = pt(316 + cockpitShiftX, 74 + cockpitShiftY)
                            let stemNose = pt(334 + cockpitShiftX, 72 + cockpitShiftY)
                            var stem = Path()
                            stem.move(to: stemBase)
                            stem.addLine(to: stemElbow)
                            stem.addLine(to: stemNose)
                            context.stroke(stem, with: .color(.secondary.opacity(0.9 * cockpitOp)), style: StrokeStyle(lineWidth: 4.0 * s, lineCap: .round, lineJoin: .round))

                            var bars = Path()
                            bars.move(to: stemNose)
                            bars.addQuadCurve(to: pt(306 + cockpitShiftX, 70 + cockpitShiftY), control: pt(324 + cockpitShiftX, 64 + cockpitShiftY))
                            context.stroke(bars, with: .color(cockpitColor.opacity(0.9 * cockpitOp)), style: StrokeStyle(lineWidth: 4.8 * s, lineCap: .round))

                            let gripRect = CGRect(x: ox + (296 + cockpitShiftX) * s, y: oy + (66.5 + cockpitShiftY) * s, width: 15 * s, height: 6.5 * s)
                            context.fill(Path(roundedRect: gripRect, cornerRadius: 3 * s), with: .color((selectedSystem == 5 ? Color.purple : Color.orange).opacity(cockpitOp)))

                            let driveOp = systemOpacity(3)
                            let driveColor: Color = selectedSystem == 3 ? .orange : .primary
                            let chainringCenter = pt(232, 200 + driveShiftY)
                            let ringR = 20.5 * s
                            let activeCogR = (7.5 + Double(8 - gear) * 1.45) * s
                            let derailleurCenter = pt(145 - 10 * e, 218 + 26 * e)

                            for idx in 0..<7 {
                                let cgR = (7.5 + Double(7 - idx) * 1.45) * s
                                let cgRect = CGRect(x: cassetteCenter.x - cgR, y: cassetteCenter.y - cgR, width: cgR * 2, height: cgR * 2)
                                let isActive = (idx + 1) == gear
                                context.stroke(
                                    Path(ellipseIn: cgRect),
                                    with: .color((isActive ? Color.orange : Color.secondary).opacity((isActive ? 0.95 : 0.45) * driveOp)),
                                    lineWidth: (isActive ? 2.2 : 1.1) * s
                                )
                            }

                            var chain = Path()
                            chain.move(to: CGPoint(x: cassetteCenter.x, y: cassetteCenter.y - activeCogR))
                            chain.addLine(to: CGPoint(x: chainringCenter.x, y: chainringCenter.y - ringR))
                            chain.move(to: CGPoint(x: chainringCenter.x, y: chainringCenter.y + ringR))
                            chain.addLine(to: CGPoint(x: derailleurCenter.x, y: derailleurCenter.y + 7 * s))
                            chain.addLine(to: CGPoint(x: cassetteCenter.x, y: cassetteCenter.y + activeCogR))
                            context.stroke(chain, with: .color(driveColor.opacity(0.85 * driveOp)), style: StrokeStyle(lineWidth: 2.0 * s, dash: [4 * s, 2 * s]))

                            let derCage = CGRect(x: derailleurCenter.x - 5 * s, y: derailleurCenter.y - 8 * s, width: 10 * s, height: 17 * s)
                            context.fill(Path(roundedRect: derCage, cornerRadius: 4 * s), with: .color(driveColor.opacity(0.8 * driveOp)))

                            let ringRect = CGRect(x: chainringCenter.x - ringR, y: chainringCenter.y - ringR, width: ringR * 2, height: ringR * 2)
                            context.fill(Path(ellipseIn: ringRect), with: .color(Color.orange.opacity(0.16 * driveOp)))
                            context.stroke(Path(ellipseIn: ringRect), with: .color(driveColor.opacity(0.92 * driveOp)), lineWidth: 2.6 * s)

                            let crankLen = 25.0 * s
                            let pedal1 = CGPoint(x: chainringCenter.x + cos(crankAngle) * crankLen, y: chainringCenter.y + sin(crankAngle) * crankLen)
                            let pedal2 = CGPoint(x: chainringCenter.x - cos(crankAngle) * crankLen, y: chainringCenter.y - sin(crankAngle) * crankLen)
                            var crank = Path()
                            crank.move(to: pedal1)
                            crank.addLine(to: pedal2)
                            context.stroke(crank, with: .color(driveColor.opacity(0.9 * driveOp)), style: StrokeStyle(lineWidth: 3.4 * s, lineCap: .round))
                            let p1Rect = CGRect(x: pedal1.x - 5 * s, y: pedal1.y - 2.5 * s, width: 10 * s, height: 5 * s)
                            let p2Rect = CGRect(x: pedal2.x - 5 * s, y: pedal2.y - 2.5 * s, width: 10 * s, height: 5 * s)
                            context.fill(Path(roundedRect: p1Rect, cornerRadius: 2 * s), with: .color(.orange.opacity(driveOp)))
                            context.fill(Path(roundedRect: p2Rect, cornerRadius: 2 * s), with: .color(.secondary.opacity(0.8 * driveOp)))

                            let brakeOp = systemOpacity(4)
                            let brakeColor: Color = (selectedSystem == 4 || braking) ? .red : .secondary
                            for bPos in [frontBrakePos, rearBrakePos] {
                                let caliper = CGRect(x: bPos.x - 7 * s, y: bPos.y - 5 * s, width: 14 * s, height: 10 * s)
                                context.fill(Path(roundedRect: caliper, cornerRadius: 3 * s), with: .color(brakeColor.opacity(0.92 * brakeOp)))
                            }
                            if e < 0.25 {
                                var cable = Path()
                                cable.move(to: pt(310 + cockpitShiftX, 76 + cockpitShiftY))
                                cable.addQuadCurve(to: frontBrakePos, control: pt(348, 108))
                                context.stroke(cable, with: .color(brakeColor.opacity(0.55 * brakeOp)), lineWidth: 1.3 * s)
                            }

                            if e > 0.35 {
                                let labelAlpha = min((e - 0.35) / 0.45, 1.0)
                                context.draw(Text("Cockpit").font(.caption2).bold().foregroundStyle(.purple.opacity(labelAlpha)), at: pt(320 + cockpitShiftX, 44 + cockpitShiftY), anchor: .center)
                                context.draw(Text("Saddle").font(.caption2).bold().foregroundStyle(.teal.opacity(labelAlpha)), at: pt(186 + saddleShiftX, 56 + saddleShiftY), anchor: .center)
                                context.draw(Text("Frame").font(.caption2).bold().foregroundStyle(.teal.opacity(labelAlpha)), at: pt(258, 142), anchor: .center)
                                context.draw(Text("Drivetrain").font(.caption2).bold().foregroundStyle(.orange.opacity(labelAlpha)), at: pt(232, 279), anchor: .center)
                                context.draw(Text("700c Wheel").font(.caption2).bold().foregroundStyle(.blue.opacity(labelAlpha)), at: pt(410, 280), anchor: .center)
                                context.draw(Text("Brakes").font(.caption2).bold().foregroundStyle(.red.opacity(labelAlpha)), at: pt(372, 108), anchor: .center)
                            }
                        }
                        .frame(width: \(canvasWidth), height: \(canvasHeight))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(.secondary.opacity(0.2), lineWidth: 1)
                        )
                        .onTapGesture(coordinateSpace: .local) { location in
                            pickSystem(at: location, width: \(canvasWidth).0, height: \(canvasHeight).0)
                        }
                        .frame(maxWidth: .infinity)

                        VStack(spacing: 8) {
                            HStack {
                                Label("Compose / Decompose", systemImage: "square.3.layers.3d")
                                    .font(.caption)
                                    .bold()
                                Spacer()
                                Text("\\(Int((explodeAmount * 100).rounded()))% Exploded")
                                    .font(.caption)
                                    .monospacedDigit()
                                    .foregroundStyle(.blue)
                                Button(explodeAmount > 0.5 ? "Assemble" : "Explode") {
                                    targetExplode = explodeAmount > 0.5 ? 0.0 : 1.0
                                }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.small)
                            }

                            HStack(spacing: 10) {
                                Text("Assembled")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                Slider(value: $explodeAmount, in: 0...1)
                                    .onChange(of: explodeAmount) { _, newValue in
                                        if let target = targetExplode, abs(newValue - target) > 0.08 {
                                            targetExplode = nil
                                        }
                                    }
                                Text("Exploded")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(12)
                        .background(.blue.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))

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
                        let dCrank = (cadence / 60.0) * 2.0 * Double.pi * 0.04 * factor
                        crankAngle += dCrank
                        wheelAngle += dCrank * gearRatio
                    }
                    if let target = targetExplode {
                        let diff = target - explodeAmount
                        if abs(diff) < 0.01 {
                            explodeAmount = target
                            targetExplode = nil
                        } else {
                            explodeAmount += diff * 0.22
                        }
                    }
                }
            }
        }
        """

        return ShowcaseDemo(
            id: "iui-7speed-bike",
            title: "7-Speed Bike (Exploded View)",
            subtitle: "Compose/decompose slider, realistic Canvas bike & gear sim",
            symbol: "bicycle",
            section: .intelligentUI,
            badges: ["Explode Slider", "Canvas", "Gear Sim", "Intelligent UI"],
            macOSFitNote: "Matches OpenAI's GPT-6 exploded 7-speed bike demo: scrub the Compose/Decompose slider to pull Frame, Wheels, Fork, Cockpit, Saddle, 7-speed Drivetrain, and Rim Brakes apart with dashed assembly guides.",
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
