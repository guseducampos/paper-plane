import SwiftUI
import Charts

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
            CGPoint(x: 360 + 50 * e, y: 196 + 14 * e),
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
        let rearWheelDx = lx - (140 - 50 * e)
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
                .frame(width: 500, height: 300)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(.secondary.opacity(0.2), lineWidth: 1)
                )
                .onTapGesture(coordinateSpace: .local) { location in
                    pickSystem(at: location, width: 500.0, height: 300.0)
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: 8) {
                    HStack {
                        Label("Compose / Decompose", systemImage: "square.3.layers.3d")
                            .font(.caption)
                            .bold()
                        Spacer()
                        Text("\(Int((explodeAmount * 100).rounded()))% Exploded")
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
                        ForEach(activeSystem.specs, id: \.self) { spec in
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
                        Text("Gear \(gear) (\(cogTeeth[gear - 1])T) • \(wattsRequired)W")
                            .font(.caption)
                            .bold()
                            .foregroundStyle(.orange)
                            .monospacedDigit()
                    }

                    Picker("Gear", selection: $gear) {
                        ForEach(1...7, id: \.self) { g in
                            Text("\(g)").tag(g)
                        }
                    }
                    .pickerStyle(.segmented)

                    HStack {
                        Text("Cadence \(Int(cadence)) RPM").frame(width: 112, alignment: .leading)
                        Slider(value: $cadence, in: 45...115, step: 5)
                    }
                    .font(.caption)

                    HStack {
                        Text("Hill \(gradePercent >= 0 ? "+" : "")\(Int(gradePercent))%").frame(width: 112, alignment: .leading)
                        Slider(value: $gradePercent, in: -5...12, step: 1)
                    }
                    .font(.caption)

                    Chart(gearCurve) { pt in
                        BarMark(
                            x: .value("Gear", "G\(pt.gear)"),
                            y: .value("km/h", pt.speedKmh)
                        )
                        .foregroundStyle(pt.gear == gear ? Color.orange : Color.blue.opacity(0.35))
                        .cornerRadius(5)
                    }
                    .frame(height: 95)

                    HStack {
                        LabeledContent("Ratio", value: "\(gearRatio.formatted(.number.precision(.fractionLength(2))))x")
                        Spacer()
                        LabeledContent("Speed", value: "\(speedKmh.formatted(.number.precision(.fractionLength(1)))) km/h")
                        Spacer()
                        LabeledContent("Power", value: "\(wattsRequired) W")
                    }
                    .font(.caption)
                    .monospacedDigit()
                }
                .padding(12)
                .background(.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
            }
            .padding(16)
        }
        .frame(minWidth: 540, minHeight: 740)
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
