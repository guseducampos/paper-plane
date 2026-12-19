import PaperPlane
import Foundation

enum EngineChallengeDemos {
    static func all(compact: Bool) -> [ShowcaseDemo] {
        [
            Metal3DWorldsDemo.build(compact: compact),
            metalShaderStudio(compact: compact),
            orbitGravitySandbox(compact: compact),
            graphPathfindingStudio(compact: compact),
            quantOptionsWorkbench(compact: compact),
        ]
    }

    static func metalShaderStudio(compact: Bool) -> ShowcaseDemo {
        let shaderW = compact ? 310 : 468
        let shaderH = compact ? 240 : 300

        let source = """
        import SwiftUI
        import Capabilities

        private let metaballsMSL = \"\"\"
        float2 p = (uv * 2.0 - 1.0);
        p.x *= size.x / max(size.y, 1.0);
        float2 m = (touchUV * 2.0 - 1.0);
        m.x *= size.x / max(size.y, 1.0);
        float t = time * max(p0, 0.1);
        float k = 0.45 + p2 * 0.4;

        float3 ro = float3(0.0, 0.0, 3.2 - p1 * 0.4);
        float3 rd = normalize(float3(p, -1.7));

        float3 c0 = float3(sin(t * 1.1) * 0.85, cos(t * 0.9) * 0.45, sin(t * 0.7) * 0.4);
        float3 c1 = float3(cos(t * 0.8) * 0.75, sin(t * 1.3) * 0.55, cos(t * 0.6) * 0.35);
        float3 c2 = float3(sin(t * 0.6 + 2.0) * 0.65, cos(t * 1.0 + 1.0) * 0.6, -0.2);
        float3 c3 = float3(m.x * 1.1, m.y * 1.1, 0.25);

        float dist = 0.0;
        float hit = 0.0;
        float3 pos = ro;

        for (int i = 0; i < 42; i++) {
            pos = ro + rd * dist;
            float d0 = length(pos - c0) - 0.48;
            float d1 = length(pos - c1) - 0.42;
            float d2 = length(pos - c2) - 0.38;
            float d3 = length(pos - c3) - 0.40;

            float h01 = clamp(0.5 + 0.5 * (d1 - d0) / k, 0.0, 1.0);
            float m01 = mix(d1, d0, h01) - k * h01 * (1.0 - h01);
            float h23 = clamp(0.5 + 0.5 * (d3 - d2) / k, 0.0, 1.0);
            float m23 = mix(d3, d2, h23) - k * h23 * (1.0 - h23);
            float hAll = clamp(0.5 + 0.5 * (m23 - m01) / k, 0.0, 1.0);
            float d = mix(m23, m01, hAll) - k * hAll * (1.0 - hAll);

            if (d < 0.004) {
                hit = 1.0;
                break;
            }
            dist += d;
            if (dist > 7.5) {
                break;
            }
        }

        float3 bg = mix(float3(0.03, 0.04, 0.10), float3(0.09, 0.05, 0.18), 1.0 - uv.y);
        if (hit < 0.5) {
            float glow = exp(-length(p - m) * 2.2) * 0.22;
            return float4(bg + float3(0.2, 0.5, 0.9) * glow, 1.0);
        }

        float3 n = normalize(
            (pos - c0) / (dot(pos - c0, pos - c0) + 0.12) +
            (pos - c1) / (dot(pos - c1, pos - c1) + 0.12) +
            (pos - c2) / (dot(pos - c2, pos - c2) + 0.12) +
            (pos - c3) / (dot(pos - c3, pos - c3) + 0.12)
        );
        float3 lightDir = normalize(float3(0.6, 0.8, 0.9));
        float diff = max(dot(n, lightDir), 0.0);
        float spec = pow(max(dot(reflect(-lightDir, n), -rd), 0.0), 28.0);
        float fresnel = pow(1.0 - max(dot(n, -rd), 0.0), 3.0);

        float hue = p3 * 6.28318 + n.x * 1.1 + n.y * 0.9;
        float3 baseCol = 0.5 + 0.5 * cos(hue + float3(0.0, 2.09, 4.18));
        float3 col = baseCol * (0.22 + 0.78 * diff) + float3(0.95, 0.98, 1.0) * spec * 0.85 + float3(0.25, 0.8, 1.0) * fresnel * 0.75;
        return float4(col, 1.0);
        \"\"\"

        private let plasmaMSL = \"\"\"
        float2 p = (uv * 2.0 - 1.0) * (1.2 + p1 * 1.8);
        p.x *= size.x / max(size.y, 1.0);
        float2 m = (touchUV * 2.0 - 1.0) * 1.5;
        float t = time * max(p0, 0.1);

        for (int i = 0; i < 4; i++) {
            float fi = float(i + 1);
            p.x += (0.35 / fi) * sin(fi * 2.4 * p.y + t * 1.1 + m.x);
            p.y += (0.35 / fi) * cos(fi * 2.4 * p.x - t * 0.9 + m.y);
        }

        float v = sin(p.x * 2.2 + p.y * 1.7 + t) * 0.5 + 0.5;
        float wave = cos(length(p - m * 0.5) * 3.5 - t * 1.8) * 0.5 + 0.5;
        float phase = (v * 0.65 + wave * 0.35) * (1.5 + p2 * 2.0) + p3 * 6.28318;
        float3 col = 0.52 + 0.48 * cos(phase + float3(0.0, 1.9, 3.8));
        return float4(col, 1.0);
        \"\"\"

        private let causticsMSL = \"\"\"
        float2 p = uv;
        float aspect = size.x / max(size.y, 1.0);
        p.x *= aspect;
        float2 src1 = float2(touchUV.x * aspect, touchUV.y);
        float2 src2 = float2((0.5 + 0.28 * cos(time * 0.7)) * aspect, 0.5 + 0.25 * sin(time * 0.9));
        float t = time * (2.5 + p0 * 3.0);
        float freq = 18.0 + p1 * 28.0;

        float d1 = length(p - src1);
        float d2 = length(p - src2);
        float w1 = sin(d1 * freq - t) / (1.0 + d1 * 2.6);
        float w2 = sin(d2 * freq - t * 1.15) / (1.0 + d2 * 2.6);
        float combined = (w1 + w2) * (0.6 + p2 * 0.9);
        float caustic = pow(clamp(combined * 0.5 + 0.5, 0.0, 1.0), 3.0);

        float3 deep = 0.5 + 0.5 * cos(p3 * 6.28318 + float3(3.4, 2.2, 0.4));
        float3 col = mix(deep * 0.28, float3(0.35, 0.88, 1.0), caustic) + float3(1.0) * pow(caustic, 5.0) * 0.65;
        return float4(col, 1.0);
        \"\"\"

        private let juliaMSL = \"\"\"
        float2 z = (uv * 2.0 - 1.0) * (1.6 - p1 * 0.55);
        z.x *= size.x / max(size.y, 1.0);
        float t = time * 0.35 * max(p0, 0.1);
        float2 c = float2(
            -0.72 + (touchUV.x - 0.5) * 0.9 + sin(t) * 0.08,
            0.26 + (touchUV.y - 0.5) * 0.9 + cos(t * 1.2) * 0.08
        );

        float iter = 0.0;
        for (int i = 0; i < 64; i++) {
            float x = z.x * z.x - z.y * z.y + c.x;
            float y = 2.0 * z.x * z.y + c.y;
            z = float2(x, y);
            if (dot(z, z) > 16.0) {
                break;
            }
            iter += 1.0;
        }

        if (iter >= 63.5) {
            return float4(0.02, 0.02, 0.06, 1.0);
        }
        float smoothIter = iter - log2(max(log2(dot(z, z)), 1.0));
        float norm = clamp(smoothIter / 64.0, 0.0, 1.0);
        float hue = norm * (5.0 + p2 * 8.0) + p3 * 6.28318;
        float3 col = 0.5 + 0.5 * cos(hue + float3(0.0, 2.1, 4.2));
        col *= pow(norm, 0.45);
        return float4(col, 1.0);
        \"\"\"

        struct ContentView: View {
            let timer = Timer.publish(every: 0.033, on: .main, in: .common).autoconnect()
            @State private var preset = 0
            @State private var elapsed = 0.0
            @State private var isPlaying = true
            @State private var touch = CGPoint(x: \(shaderW / 2), y: \(shaderH / 2))
            @State private var speed = 1.0
            @State private var scale = 0.55
            @State private var intensity = 0.65
            @State private var paletteShift = 0.15
            @State private var copied = false

            private var activeFragment: String {
                if preset == 0 { return metaballsMSL }
                if preset == 1 { return plasmaMSL }
                if preset == 2 { return causticsMSL }
                return juliaMSL
            }

            private var presetLabel: String {
                if preset == 0 { return "3D SDF Raymarched Metaballs" }
                if preset == 1 { return "Domain-Warped Liquid Plasma" }
                if preset == 2 { return "Wave Interference & Caustics" }
                return "64-Iteration Julia Fractal"
            }

            var body: some View {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Metal Shader Studio")
                                    .font(.title3)
                                    .bold()
                                Text("Live GPU MSL compiled at runtime • drag on canvas to steer uniforms")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button {
                                isPlaying.toggle()
                            } label: {
                                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                        }

                        Picker("Shader", selection: $preset) {
                            Text("3D Metaballs").tag(0)
                            Text("Plasma").tag(1)
                            Text("Caustics").tag(2)
                            Text("Julia Set").tag(3)
                        }
                        .pickerStyle(.segmented)

                        MetalShaderView(
                            fragment: activeFragment,
                            time: elapsed,
                            touch: touch,
                            parameters: [speed, scale, intensity, paletteShift]
                        )
                        .frame(width: \(shaderW), height: \(shaderH))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(.white.opacity(0.18), lineWidth: 1)
                        )
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    let x = min(max(value.location.x, 0), \(shaderW).0)
                                    let y = min(max(value.location.y, 0), \(shaderH).0)
                                    touch = CGPoint(x: x, y: y)
                                }
                        )
                        .frame(maxWidth: .infinity)

                        HStack {
                            Label(presetLabel, systemImage: "cpu.fill")
                                .font(.caption)
                                .bold()
                                .foregroundStyle(.blue)
                            Spacer()
                            Text("t=\\(elapsed.formatted(.number.precision(.fractionLength(1))))s • (\\(Int(touch.x)), \\(Int(touch.y)))")
                                .font(.caption2)
                                .monospaced()
                                .foregroundStyle(.secondary)
                        }

                        VStack(spacing: 8) {
                            HStack {
                                Text("Speed (p0)").frame(width: 96, alignment: .leading)
                                Slider(value: $speed, in: 0.1...2.5)
                            }
                            HStack {
                                Text("Scale (p1)").frame(width: 96, alignment: .leading)
                                Slider(value: $scale, in: 0.0...1.5)
                            }
                            HStack {
                                Text("Blend (p2)").frame(width: 96, alignment: .leading)
                                Slider(value: $intensity, in: 0.0...1.2)
                            }
                            HStack {
                                Text("Palette (p3)").frame(width: 96, alignment: .leading)
                                Slider(value: $paletteShift, in: 0.0...1.0)
                            }
                        }
                        .font(.caption)
                        .padding(12)
                        .background(.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))

                        HStack {
                            Button(copied ? "Copied MSL!" : "Copy Active MSL") {
                                Task {
                                    do {
                                        try await Host.copy(activeFragment)
                                        copied = true
                                    } catch {
                                        copied = false
                                    }
                                }
                            }
                            .buttonStyle(.bordered)
                            Spacer()
                            Button("Ask AI for New Shader") {
                                Task {
                                    try? await Host.sendPrompt("Write a new MetalShaderView fragment shader inspired by \\(presetLabel) with aurora borealis ribbons reacting to touchUV.")
                                }
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                    .padding(16)
                }
                .onChange(of: preset) { _, _ in
                    copied = false
                }
                .onReceive(timer) { _ in
                    if isPlaying {
                        elapsed += 0.033
                    }
                }
            }
        }
        """

        return ShowcaseDemo(
            id: "challenge-metal-shaders",
            title: "Metal Shader Studio",
            subtitle: "On-the-fly GPU MSL: 3D raymarching, plasma, caustics & fractals",
            symbol: "wand.and.stars",
            section: .engineChallenges,
            badges: ["Metal GPU", "Runtime MSL", "3D Raymarch", "DragGesture"],
            macOSFitNote: "Compiles validated MSL fragment shaders directly on the Apple GPU at runtime via MTLDevice.makeLibrary(source:) with zero Xcode step. Drag across the shader or open the Source inspector to edit MSL live!",
            preferredStyle: .window,
            chatPrompt: "Build a live Metal shader playground with 3D raymarched metaballs, liquid plasma, wave caustics, and a Julia fractal.",
            files: [SourceFile(name: "MetalShaderStudio.swift", content: source)],
            defaultHostData: [:],
            defaultLocationFixture: nil,
            allowedNetworkHosts: []
        )
    }

    static func orbitGravitySandbox(compact: Bool) -> ShowcaseDemo {
        let canvasW = compact ? 336 : 520
        let canvasH = compact ? 270 : 340

        let source = """
        import SwiftUI
        import Charts
        import Capabilities

        struct CelestialBody: Identifiable {
            let id: Int
            var name: String
            var x: Double
            var y: Double
            var vx: Double
            var vy: Double
            var mass: Double
            var radius: Double
            var colorIndex: Int
            var pinned: Bool
            var trailX: [Double]
            var trailY: [Double]
        }

        struct EnergySample: Identifiable {
            let id: Int
            let step: Int
            let kinetic: Double
            let potential: Double
        }

        private func bodyColor(_ index: Int) -> Color {
            switch index % 6 {
            case 0: return .orange
            case 1: return .cyan
            case 2: return .purple
            case 3: return .green
            case 4: return .pink
            default: return .blue
            }
        }

        private func makePreset(_ preset: Int, width: Double, height: Double) -> [CelestialBody] {
            let cx = width / 2.0
            let cy = height / 2.0
            let scale = min(width, height) / 300.0
            if preset == 0 {
                return [
                    CelestialBody(id: 0, name: "Sol", x: cx, y: cy, vx: 0, vy: 0, mass: 2600, radius: 13, colorIndex: 0, pinned: true, trailX: [], trailY: []),
                    CelestialBody(id: 1, name: "Inner", x: cx + 58 * scale, y: cy, vx: 0, vy: -6.5 / sqrt(max(scale, 0.5)), mass: 12, radius: 5, colorIndex: 1, pinned: false, trailX: [], trailY: []),
                    CelestialBody(id: 2, name: "Terra", x: cx - 96 * scale, y: cy, vx: 0, vy: 5.1 / sqrt(max(scale, 0.5)), mass: 24, radius: 6.5, colorIndex: 3, pinned: false, trailX: [], trailY: []),
                    CelestialBody(id: 3, name: "Giant", x: cx, y: cy - 126 * scale, vx: 4.4 / sqrt(max(scale, 0.5)), vy: 0, mass: 45, radius: 8, colorIndex: 2, pinned: false, trailX: [], trailY: []),
                ]
            } else if preset == 1 {
                let sep = 46 * scale
                let v = 3.1 / sqrt(max(scale, 0.5))
                return [
                    CelestialBody(id: 0, name: "Alpha", x: cx - sep, y: cy, vx: 0, vy: v, mass: 1200, radius: 10, colorIndex: 0, pinned: false, trailX: [], trailY: []),
                    CelestialBody(id: 1, name: "Beta", x: cx + sep, y: cy, vx: 0, vy: -v, mass: 1200, radius: 10, colorIndex: 4, pinned: false, trailX: [], trailY: []),
                    CelestialBody(id: 2, name: "Circumbinary", x: cx, y: cy - 122 * scale, vx: 4.3 / sqrt(max(scale, 0.5)), vy: 0, mass: 16, radius: 5.5, colorIndex: 1, pinned: false, trailX: [], trailY: []),
                ]
            } else {
                var list: [CelestialBody] = [
                    CelestialBody(id: 0, name: "Core", x: cx, y: cy, vx: 0, vy: 0, mass: 2900, radius: 12, colorIndex: 0, pinned: true, trailX: [], trailY: []),
                ]
                for idx in 0..<6 {
                    let angle = Double(idx) * Double.pi / 3.0
                    let dist = (64.0 + Double(idx % 3) * 26.0) * scale
                    let speed = sqrt(2900.0 / dist) * 0.96
                    list.append(CelestialBody(
                        id: idx + 1,
                        name: "Moon \\(idx + 1)",
                        x: cx + cos(angle) * dist,
                        y: cy + sin(angle) * dist,
                        vx: -sin(angle) * speed,
                        vy: cos(angle) * speed,
                        mass: 10,
                        radius: 4.8,
                        colorIndex: idx + 1,
                        pinned: false,
                        trailX: [],
                        trailY: []
                    ))
                }
                return list
            }
        }

        struct ContentView: View {
            let timer = Timer.publish(every: 0.04, on: .main, in: .common).autoconnect()
            @State private var bodies: [CelestialBody] = makePreset(0, width: \(canvasW).0, height: \(canvasH).0)
            @State private var preset = 0
            @State private var isRunning = true
            @State private var timeScale = 1.0
            @State private var showTrails = true
            @State private var showVectors = true
            @State private var showField = true
            @State private var nextID = 10
            @State private var tickCount = 0
            @State private var dragStart: CGPoint? = nil
            @State private var dragCurrent: CGPoint? = nil
            @State private var energyHistory: [EnergySample] = []
            @State private var copiedStatus = ""

            private func loadPreset(_ index: Int) {
                preset = index
                bodies = makePreset(index, width: \(canvasW).0, height: \(canvasH).0)
                energyHistory = []
                tickCount = 0
                nextID = 20
            }

            private func stepPhysics() {
                let dt = 0.35 * timeScale
                let n = bodies.count
                guard n > 0 else { return }
                var ax = Array(repeating: 0.0, count: n)
                var ay = Array(repeating: 0.0, count: n)

                for i in 0..<n {
                    if bodies[i].pinned { continue }
                    for j in 0..<n {
                        if i == j { continue }
                        let dx = bodies[j].x - bodies[i].x
                        let dy = bodies[j].y - bodies[i].y
                        let distSq = dx * dx + dy * dy + 140.0
                        let invDist = 1.0 / sqrt(distSq)
                        let force = bodies[j].mass * invDist * invDist * invDist
                        ax[i] += dx * force
                        ay[i] += dy * force
                    }
                }

                var kinetic = 0.0
                for i in 0..<n {
                    if !bodies[i].pinned {
                        bodies[i].vx += ax[i] * dt
                        bodies[i].vy += ay[i] * dt
                        bodies[i].x += bodies[i].vx * dt
                        bodies[i].y += bodies[i].vy * dt
                        kinetic += 0.5 * bodies[i].mass * (bodies[i].vx * bodies[i].vx + bodies[i].vy * bodies[i].vy)
                    }
                    if tickCount % 2 == 0 {
                        bodies[i].trailX.append(bodies[i].x)
                        bodies[i].trailY.append(bodies[i].y)
                        if bodies[i].trailX.count > 44 {
                            bodies[i].trailX.removeFirst()
                            bodies[i].trailY.removeFirst()
                        }
                    }
                }

                tickCount += 1
                if tickCount % 4 == 0 {
                    var potential = 0.0
                    for i in 0..<n {
                        for j in (i + 1)..<n {
                            let dx = bodies[j].x - bodies[i].x
                            let dy = bodies[j].y - bodies[i].y
                            potential += (bodies[i].mass * bodies[j].mass) / sqrt(dx * dx + dy * dy + 140.0)
                        }
                    }
                    energyHistory.append(EnergySample(id: tickCount, step: tickCount, kinetic: min(kinetic / 100.0, 4000), potential: min(potential / 250.0, 4000)))
                    if energyHistory.count > 36 {
                        energyHistory.removeFirst()
                    }
                }
            }

            private func launchBody(from start: CGPoint, to end: CGPoint) {
                guard bodies.count < 16 else { return }
                let vx = (start.x - end.x) * 0.065
                let vy = (start.y - end.y) * 0.065
                let fresh = CelestialBody(
                    id: nextID,
                    name: "Body \\(nextID)",
                    x: start.x,
                    y: start.y,
                    vx: vx,
                    vy: vy,
                    mass: 20,
                    radius: 5.8,
                    colorIndex: nextID,
                    pinned: false,
                    trailX: [start.x],
                    trailY: [start.y]
                )
                nextID += 1
                bodies.append(fresh)
            }

            var body: some View {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("N-Body Orbit Sandbox")
                                    .font(.title3)
                                    .bold()
                                Text("Drag anywhere on space to slingshot a new planet into orbit • \\(bodies.count) bodies")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button {
                                isRunning.toggle()
                            } label: {
                                Image(systemName: isRunning ? "pause.fill" : "play.fill")
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                        }

                        Picker("Preset", selection: $preset) {
                            Text("Solar").tag(0)
                            Text("Binary").tag(1)
                            Text("Ring Swarm").tag(2)
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: preset) { _, value in
                            loadPreset(value)
                        }

                        Canvas { context, size in
                            let rect = CGRect(x: 0, y: 0, width: size.width, height: size.height)
                            context.fill(Path(roundedRect: rect, cornerRadius: 14), with: .color(.black.opacity(0.92)))

                            if showField {
                                var grid = Path()
                                var gx = 32.0
                                while gx < size.width {
                                    grid.move(to: CGPoint(x: gx, y: 0))
                                    grid.addLine(to: CGPoint(x: gx, y: size.height))
                                    gx += 32
                                }
                                var gy = 32.0
                                while gy < size.height {
                                    grid.move(to: CGPoint(x: 0, y: gy))
                                    grid.addLine(to: CGPoint(x: size.width, y: gy))
                                    gy += 32
                                }
                                context.stroke(grid, with: .color(.white.opacity(0.06)), lineWidth: 1)
                            }

                            for body in bodies {
                                let col = bodyColor(body.colorIndex)
                                if showTrails && body.trailX.count > 1 {
                                    var trail = Path()
                                    trail.move(to: CGPoint(x: body.trailX[0], y: body.trailY[0]))
                                    for idx in 1..<body.trailX.count {
                                        trail.addLine(to: CGPoint(x: body.trailX[idx], y: body.trailY[idx]))
                                    }
                                    context.stroke(trail, with: .color(col.opacity(0.45)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
                                }

                                if showVectors && !body.pinned {
                                    var vec = Path()
                                    vec.move(to: CGPoint(x: body.x, y: body.y))
                                    vec.addLine(to: CGPoint(x: body.x + body.vx * 4.5, y: body.y + body.vy * 4.5))
                                    context.stroke(vec, with: .color(.white.opacity(0.55)), lineWidth: 1.2)
                                }

                                let glowR = body.radius * 2.1
                                let glow = CGRect(x: body.x - glowR, y: body.y - glowR, width: glowR * 2, height: glowR * 2)
                                context.fill(Path(ellipseIn: glow), with: .color(col.opacity(0.22)))

                                let orb = CGRect(x: body.x - body.radius, y: body.y - body.radius, width: body.radius * 2, height: body.radius * 2)
                                context.fill(Path(ellipseIn: orb), with: .color(col))
                            }

                            if let start = dragStart, let current = dragCurrent {
                                var aim = Path()
                                aim.move(to: start)
                                aim.addLine(to: current)
                                context.stroke(aim, with: .color(.yellow), style: StrokeStyle(lineWidth: 2, dash: [5, 4]))

                                let launchEnd = CGPoint(x: start.x + (start.x - current.x), y: start.y + (start.y - current.y))
                                var vel = Path()
                                vel.move(to: start)
                                vel.addLine(to: launchEnd)
                                context.stroke(vel, with: .color(.cyan), lineWidth: 2.2)

                                let dot = CGRect(x: start.x - 6, y: start.y - 6, width: 12, height: 12)
                                context.fill(Path(ellipseIn: dot), with: .color(.cyan))
                            }
                        }
                        .frame(width: \(canvasW), height: \(canvasH))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .gesture(
                            DragGesture(minimumDistance: 2)
                                .onChanged { value in
                                    dragStart = value.startLocation
                                    dragCurrent = value.location
                                }
                                .onEnded { value in
                                    launchBody(from: value.startLocation, to: value.location)
                                    dragStart = nil
                                    dragCurrent = nil
                                }
                        )

                        HStack(spacing: 12) {
                            Text("Speed \\(timeScale.formatted(.number.precision(.fractionLength(1))))x")
                                .font(.caption)
                                .monospacedDigit()
                            Slider(value: $timeScale, in: 0.2...2.5, step: 0.1)
                            Toggle("Trails", isOn: $showTrails)
                            Toggle("Vectors", isOn: $showVectors)
                        }
                        .font(.caption)

                        if energyHistory.count > 2 {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Live System Energy (Kinetic vs Potential)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Chart(energyHistory) { sample in
                                    LineMark(
                                        x: .value("Tick", sample.step),
                                        y: .value("Energy", sample.kinetic)
                                    )
                                    .foregroundStyle(by: .value("Kind", "Kinetic"))

                                    LineMark(
                                        x: .value("Tick", sample.step),
                                        y: .value("Energy", sample.potential)
                                    )
                                    .foregroundStyle(by: .value("Kind", "Potential"))
                                }
                                .frame(height: 110)
                            }
                            .padding(10)
                            .background(.secondary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
                        }

                        HStack {
                            Button("Reset System") {
                                loadPreset(preset)
                            }
                            .buttonStyle(.bordered)
                            Button("Copy State") {
                                Task {
                                    let desc = "Orbit Sandbox: \\(bodies.count) bodies, preset \\(preset), tick \\(tickCount)"
                                    try? await Host.copy(desc)
                                    copiedStatus = "Copied!"
                                }
                            }
                            .buttonStyle(.bordered)
                            Spacer()
                            if !copiedStatus.isEmpty {
                                Text(copiedStatus)
                                    .font(.caption)
                                    .foregroundStyle(.green)
                            }
                        }
                    }
                    .padding(16)
                }
                .onReceive(timer) { _ in
                    if isRunning {
                        stepPhysics()
                    }
                }
            }
        }
        """

        return ShowcaseDemo(
            id: "challenge-orbit-lab",
            title: "N-Body Orbit Sandbox",
            subtitle: "25fps VM gravity engine, slingshot DragGesture & energy Charts",
            symbol: "sparkles",
            section: .engineChallenges,
            badges: ["25fps Timer", "N-Body Physics", "DragGesture", "Canvas + Charts"],
            macOSFitNote: "Challenges the bytecode VM and Canvas bridge with live O(N²) gravity integration, orbital trails, slingshot DragGesture launching, and a live energy conservation chart.",
            preferredStyle: .window,
            chatPrompt: "Create an interactive N-body gravitational orbit simulator where I can slingshot planets into orbit.",
            files: [SourceFile(name: "OrbitSandbox.swift", content: source)],
            defaultHostData: [:],
            defaultLocationFixture: nil,
            allowedNetworkHosts: []
        )
    }

    static func graphPathfindingStudio(compact: Bool) -> ShowcaseDemo {
        let cols = compact ? 14 : 18
        let rows = compact ? 10 : 12
        let cellSize = compact ? 23 : 27
        let canvasW = cols * cellSize
        let canvasH = rows * cellSize

        let librarySource = """
        import SwiftUI

        struct GridCoord: Equatable {
            let col: Int
            let row: Int
        }

        struct SearchOutcome {
            let algorithm: String
            let visitedOrder: [Int]
            let path: [Int]
            let totalCost: Int
        }

        func gridIndex(col: Int, row: Int, cols: Int) -> Int {
            row * cols + col
        }

        func makeCorridorMaze(cols: Int, rows: Int, seed: Int) -> [Int] {
            var cells = Array(repeating: 0, count: cols * rows)
            var state = seed * 48271 + 12345
            for r in 0..<rows {
                for c in 0..<cols {
                    if (c == 1 && r == rows / 2) || (c == cols - 2 && r == rows / 2) {
                        continue
                    }
                    state = (state * 48271 + 12345) % 2_147_483_647
                    let roll = abs(state) % 100
                    if roll < 24 {
                        cells[gridIndex(col: c, row: r, cols: cols)] = 1
                    } else if roll < 38 {
                        cells[gridIndex(col: c, row: r, cols: cols)] = 2
                    }
                }
            }
            for r in 1..<(rows - 1) {
                let wallCol = cols / 2
                if r != rows / 2 && r != 2 && r != rows - 3 {
                    cells[gridIndex(col: wallCol, row: r, cols: cols)] = 1
                }
            }
            cells[gridIndex(col: 1, row: rows / 2, cols: cols)] = 0
            cells[gridIndex(col: cols - 2, row: rows / 2, cols: cols)] = 0
            return cells
        }

        func runPathSearch(
            cells: [Int],
            cols: Int,
            rows: Int,
            start: GridCoord,
            goal: GridCoord,
            mode: Int
        ) -> SearchOutcome {
            let total = cols * rows
            let startIdx = gridIndex(col: start.col, row: start.row, cols: cols)
            let goalIdx = gridIndex(col: goal.col, row: goal.row, cols: cols)
            let big = 999_999
            var gScore = Array(repeating: big, count: total)
            var parent = Array(repeating: -1, count: total)
            var closed = Array(repeating: false, count: total)
            var open: [Int] = [startIdx]
            var visitedOrder: [Int] = []
            gScore[startIdx] = 0

            let dCols = [1, -1, 0, 0]
            let dRows = [0, 0, 1, -1]
            let name = mode == 0 ? "A*" : (mode == 1 ? "Dijkstra" : "BFS")

            while !open.isEmpty {
                var pickPos = 0
                if mode == 0 || mode == 1 {
                    var bestScore = big * 2
                    for i in 0..<open.count {
                        let idx = open[i]
                        let c = idx % cols
                        let r = idx / cols
                        let h = mode == 0 ? (abs(c - goal.col) + abs(r - goal.row)) : 0
                        let f = gScore[idx] + h
                        if f < bestScore {
                            bestScore = f
                            pickPos = i
                        }
                    }
                }
                let current = open.remove(at: pickPos)
                if closed[current] { continue }
                closed[current] = true
                visitedOrder.append(current)

                if current == goalIdx {
                    break
                }

                let cx = current % cols
                let cy = current / cols
                for dIdx in 0..<4 {
                    let nx = cx + dCols[dIdx]
                    let ny = cy + dRows[dIdx]
                    if nx < 0 || ny < 0 || nx >= cols || ny >= rows { continue }
                    let nIdx = gridIndex(col: nx, row: ny, cols: cols)
                    if closed[nIdx] || cells[nIdx] == 1 { continue }
                    let stepCost = mode == 2 ? 1 : (cells[nIdx] == 2 ? 5 : 1)
                    let tentative = gScore[current] + stepCost
                    if tentative < gScore[nIdx] {
                        gScore[nIdx] = tentative
                        parent[nIdx] = current
                        open.append(nIdx)
                    }
                }
            }

            var path: [Int] = []
            var actualCost = 0
            if parent[goalIdx] != -1 || goalIdx == startIdx {
                var cur = goalIdx
                while cur != -1 {
                    path.append(cur)
                    if cur != startIdx {
                        actualCost += (cells[cur] == 2 ? 5 : 1)
                    }
                    cur = parent[cur]
                }
                path = path.reversed()
            }
            return SearchOutcome(algorithm: name, visitedOrder: visitedOrder, path: path, totalCost: actualCost)
        }
        """

        let entrySource = """
        import SwiftUI
        import Charts
        import Capabilities

        struct AlgoBench: Identifiable {
            let id: String
            let name: String
            let visited: Int
            let cost: Int
        }

        struct ContentView: View {
            let timer = Timer.publish(every: 0.04, on: .main, in: .common).autoconnect()
            private let cols = \(cols)
            private let rows = \(rows)
            private let cellSize = \(cellSize).0

            @State private var cells: [Int] = makeCorridorMaze(cols: \(cols), rows: \(rows), seed: 7)
            @State private var seed = 7
            @State private var start = GridCoord(col: 1, row: \(rows / 2))
            @State private var goal = GridCoord(col: \(cols - 2), row: \(rows / 2))
            @State private var algorithm = 0
            @State private var brush = 1
            @State private var outcome: SearchOutcome = SearchOutcome(algorithm: "A*", visitedOrder: [], path: [], totalCost: 0)
            @State private var revealStep = 0
            @State private var isAnimating = false
            @State private var benchmarks: [AlgoBench] = []

            private func recompute(animate: Bool) {
                let res = runPathSearch(cells: cells, cols: cols, rows: rows, start: start, goal: goal, mode: algorithm)
                outcome = res
                let astar = runPathSearch(cells: cells, cols: cols, rows: rows, start: start, goal: goal, mode: 0)
                let dijkstra = runPathSearch(cells: cells, cols: cols, rows: rows, start: start, goal: goal, mode: 1)
                let bfs = runPathSearch(cells: cells, cols: cols, rows: rows, start: start, goal: goal, mode: 2)
                benchmarks = [
                    AlgoBench(id: "A*", name: "A*", visited: astar.visitedOrder.count, cost: astar.totalCost),
                    AlgoBench(id: "Dijkstra", name: "Dijkstra", visited: dijkstra.visitedOrder.count, cost: dijkstra.totalCost),
                    AlgoBench(id: "BFS", name: "BFS", visited: bfs.visitedOrder.count, cost: bfs.totalCost),
                ]
                if animate {
                    revealStep = 0
                    isAnimating = true
                } else {
                    revealStep = res.visitedOrder.count + res.path.count
                    isAnimating = false
                }
            }

            private func paint(at location: CGPoint) {
                let c = min(max(Int(location.x / cellSize), 0), cols - 1)
                let r = min(max(Int(location.y / cellSize), 0), rows - 1)
                let idx = gridIndex(col: c, row: r, cols: cols)
                if brush == 3 {
                    if cells[idx] != 1 && !(c == goal.col && r == goal.row) {
                        start = GridCoord(col: c, row: r)
                        recompute(animate: false)
                    }
                    return
                }
                if brush == 4 {
                    if cells[idx] != 1 && !(c == start.col && r == start.row) {
                        goal = GridCoord(col: c, row: r)
                        recompute(animate: false)
                    }
                    return
                }
                if (c == start.col && r == start.row) || (c == goal.col && r == goal.row) {
                    return
                }
                if cells[idx] != brush {
                    cells[idx] = brush
                    recompute(animate: false)
                }
            }

            var body: some View {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Graph & Pathfinding Studio")
                                    .font(.title3)
                                    .bold()
                                Text("Paint walls/mud directly on the grid • compare A*, Dijkstra & BFS live")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Animate") {
                                recompute(animate: true)
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                        }

                        Picker("Algorithm", selection: $algorithm) {
                            Text("A* (Heuristic)").tag(0)
                            Text("Dijkstra").tag(1)
                            Text("BFS (Unweighted)").tag(2)
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: algorithm) { _, _ in
                            recompute(animate: true)
                        }

                        Picker("Brush", selection: $brush) {
                            Text("Wall").tag(1)
                            Text("Mud (5x)").tag(2)
                            Text("Erase").tag(0)
                            Text("Start").tag(3)
                            Text("Goal").tag(4)
                        }
                        .pickerStyle(.segmented)

                        Canvas { context, size in
                            let bg = CGRect(x: 0, y: 0, width: size.width, height: size.height)
                            context.fill(Path(roundedRect: bg, cornerRadius: 12), with: .color(.secondary.opacity(0.08)))

                            let visitedShown = min(revealStep, outcome.visitedOrder.count)
                            var visitedRank = Array(repeating: -1, count: cols * rows)
                            for step in 0..<visitedShown {
                                visitedRank[outcome.visitedOrder[step]] = step
                            }

                            var onPath = Array(repeating: false, count: cols * rows)
                            let pathShown = max(0, min(revealStep - outcome.visitedOrder.count, outcome.path.count))
                            for p in 0..<pathShown {
                                onPath[outcome.path[p]] = true
                            }

                            for r in 0..<rows {
                                for c in 0..<cols {
                                    let idx = gridIndex(col: c, row: r, cols: cols)
                                    let cellRect = CGRect(
                                        x: Double(c) * cellSize + 1.5,
                                        y: Double(r) * cellSize + 1.5,
                                        width: cellSize - 3,
                                        height: cellSize - 3
                                    )
                                    var fill: Color = .secondary.opacity(0.09)
                                    if cells[idx] == 1 {
                                        fill = .primary.opacity(0.82)
                                    } else if cells[idx] == 2 {
                                        fill = .brown.opacity(0.42)
                                    }
                                    if visitedRank[idx] >= 0 && cells[idx] != 1 {
                                        let ratio = Double(visitedRank[idx]) / Double(max(outcome.visitedOrder.count, 1))
                                        fill = cells[idx] == 2
                                            ? Color.orange.opacity(0.32 + ratio * 0.35)
                                            : Color.cyan.opacity(0.22 + ratio * 0.45)
                                    }
                                    if onPath[idx] {
                                        fill = .yellow
                                    }
                                    if c == start.col && r == start.row {
                                        fill = .green
                                    } else if c == goal.col && r == goal.row {
                                        fill = .red
                                    }
                                    context.fill(Path(roundedRect: cellRect, cornerRadius: 4), with: .color(fill))
                                }
                            }

                            if pathShown > 1 {
                                var line = Path()
                                let first = outcome.path[0]
                                line.move(to: CGPoint(x: (Double(first % cols) + 0.5) * cellSize, y: (Double(first / cols) + 0.5) * cellSize))
                                for p in 1..<pathShown {
                                    let idx = outcome.path[p]
                                    line.addLine(to: CGPoint(x: (Double(idx % cols) + 0.5) * cellSize, y: (Double(idx / cols) + 0.5) * cellSize))
                                }
                                context.stroke(line, with: .color(.orange), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                            }
                        }
                        .frame(width: \(canvasW), height: \(canvasH))
                        .onTapGesture(coordinateSpace: .local) { location in
                            paint(at: location)
                        }
                        .simultaneousGesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    paint(at: value.location)
                                }
                        )

                        HStack(spacing: 10) {
                            VStack(alignment: .leading) {
                                Text("Visited").font(.caption2).foregroundStyle(.secondary)
                                Text("\\(outcome.visitedOrder.count) cells").font(.subheadline).bold().monospacedDigit()
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(.cyan.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))

                            VStack(alignment: .leading) {
                                Text("Path Cost").font(.caption2).foregroundStyle(.secondary)
                                Text(outcome.path.isEmpty ? "Blocked" : "\\(outcome.totalCost)").font(.subheadline).bold().monospacedDigit()
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))

                            VStack(alignment: .leading) {
                                Text("Steps").font(.caption2).foregroundStyle(.secondary)
                                Text("\\(outcome.path.count)").font(.subheadline).bold().monospacedDigit()
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(.green.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
                        }

                        if !benchmarks.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Algorithm Comparison on Current Maze (Cells Explored)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Chart(benchmarks) { item in
                                    BarMark(
                                        x: .value("Algorithm", item.name),
                                        y: .value("Visited", item.visited)
                                    )
                                    .foregroundStyle(item.name == outcome.algorithm ? Color.blue : Color.secondary.opacity(0.4))
                                    .cornerRadius(6)
                                }
                                .frame(height: 110)
                            }
                            .padding(10)
                            .background(.secondary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
                        }

                        HStack {
                            Button("New Maze") {
                                seed += 1
                                cells = makeCorridorMaze(cols: cols, rows: rows, seed: seed)
                                recompute(animate: true)
                            }
                            .buttonStyle(.bordered)
                            Button("Clear Grid") {
                                cells = Array(repeating: 0, count: cols * rows)
                                recompute(animate: false)
                            }
                            .buttonStyle(.bordered)
                            Spacer()
                        }
                    }
                    .padding(16)
                }
                .onAppear {
                    recompute(animate: true)
                }
                .onReceive(timer) { _ in
                    if isAnimating {
                        let maxStep = outcome.visitedOrder.count + outcome.path.count
                        revealStep = min(revealStep + 4, maxStep)
                        if revealStep >= maxStep {
                            isAnimating = false
                        }
                    }
                }
            }
        }
        """

        return ShowcaseDemo(
            id: "challenge-pathfinder",
            title: "Graph & Pathfinding Studio",
            subtitle: "2-file A*/Dijkstra/BFS solver + DragGesture maze painter",
            symbol: "point.topleft.down.to.point.bottomright.curvepath.fill",
            section: .engineChallenges,
            badges: ["Multi-File", "A* / Dijkstra / BFS", "Drag Paint", "Canvas + Charts"],
            macOSFitNote: "Two-file architecture (GraphAlgorithms.swift + PathfinderApp.swift): paint walls and 5x-cost mud directly onto the Canvas, watch waves expand at 25fps, and benchmark all 3 algorithms live.",
            preferredStyle: .window,
            chatPrompt: "Build an interactive A*, Dijkstra, and BFS pathfinding visualizer where I can draw walls and weighted terrain.",
            files: [
                SourceFile(name: "GraphAlgorithms.swift", content: librarySource, isLibrary: true),
                SourceFile(name: "PathfinderApp.swift", content: entrySource),
            ],
            defaultHostData: [:],
            defaultLocationFixture: nil,
            allowedNetworkHosts: []
        )
    }

    static func quantOptionsWorkbench(compact: Bool) -> ShowcaseDemo {
        let canvasW = compact ? 330 : 490
        let canvasH = compact ? 190 : 220

        let modelsSource = """
        import SwiftUI

        protocol OptionStrategy {
            var title: String { get }
            var tagline: String { get }
            func expiryPayoff(spot: Double, strike: Double, premium: Double) -> Double
            func theoreticalValue(spot: Double, strike: Double, rate: Double, vol: Double, years: Double) -> Double
        }

        func normalPDF(_ x: Double) -> Double {
            exp(-0.5 * x * x) / sqrt(2.0 * Double.pi)
        }

        func normalCDF(_ x: Double) -> Double {
            let sign = x < 0 ? -1.0 : 1.0
            let ax = abs(x) / sqrt(2.0)
            let t = 1.0 / (1.0 + 0.3275911 * ax)
            let a1 = 0.254829592
            let a2 = -0.284496736
            let a3 = 1.421413741
            let a4 = -1.453152027
            let a5 = 1.061405429
            let poly = ((((a5 * t + a4) * t + a3) * t + a2) * t + a1) * t
            let erf = 1.0 - poly * exp(-ax * ax)
            return 0.5 * (1.0 + sign * erf)
        }

        func blackScholesCall(spot: Double, strike: Double, rate: Double, vol: Double, years: Double) -> Double {
            let t = max(years, 0.0001)
            let v = max(vol, 0.01)
            let sqrtT = sqrt(t)
            let d1 = (log(spot / strike) + (rate + 0.5 * v * v) * t) / (v * sqrtT)
            let d2 = d1 - v * sqrtT
            return spot * normalCDF(d1) - strike * exp(-rate * t) * normalCDF(d2)
        }

        func blackScholesPut(spot: Double, strike: Double, rate: Double, vol: Double, years: Double) -> Double {
            let call = blackScholesCall(spot: spot, strike: strike, rate: rate, vol: vol, years: years)
            return call - spot + strike * exp(-rate * max(years, 0.0001))
        }

        struct LongCallStrategy: OptionStrategy {
            let title = "Long Call"
            let tagline = "Unlimited upside, capped premium risk"

            func expiryPayoff(spot: Double, strike: Double, premium: Double) -> Double {
                max(spot - strike, 0.0) - premium
            }

            func theoreticalValue(spot: Double, strike: Double, rate: Double, vol: Double, years: Double) -> Double {
                blackScholesCall(spot: spot, strike: strike, rate: rate, vol: vol, years: years)
            }
        }

        struct BullCallSpreadStrategy: OptionStrategy {
            let title = "Bull Call Spread"
            let tagline = "Long K call + Short K+20 call"

            func expiryPayoff(spot: Double, strike: Double, premium: Double) -> Double {
                let longLeg = max(spot - strike, 0.0)
                let shortLeg = max(spot - (strike + 20.0), 0.0)
                return longLeg - shortLeg - premium
            }

            func theoreticalValue(spot: Double, strike: Double, rate: Double, vol: Double, years: Double) -> Double {
                let longLeg = blackScholesCall(spot: spot, strike: strike, rate: rate, vol: vol, years: years)
                let shortLeg = blackScholesCall(spot: spot, strike: strike + 20.0, rate: rate, vol: vol, years: years)
                return longLeg - shortLeg
            }
        }

        struct LongStraddleStrategy: OptionStrategy {
            let title = "Long Straddle"
            let tagline = "Profits from large moves in either direction"

            func expiryPayoff(spot: Double, strike: Double, premium: Double) -> Double {
                abs(spot - strike) - premium
            }

            func theoreticalValue(spot: Double, strike: Double, rate: Double, vol: Double, years: Double) -> Double {
                blackScholesCall(spot: spot, strike: strike, rate: rate, vol: vol, years: years)
                    + blackScholesPut(spot: spot, strike: strike, rate: rate, vol: vol, years: years)
            }
        }

        struct MonteCarloStep: Identifiable {
            let id: String
            let day: Int
            let series: String
            let price: Double
        }

        func simulatePaths(spot: Double, rate: Double, vol: Double, days: Int) -> [MonteCarloStep] {
            var rows: [MonteCarloStep] = []
            let totalSteps = 12
            let dt = (Double(days) / 365.0) / Double(totalSteps)
            let drift = (rate - 0.5 * vol * vol) * dt
            let diffusion = vol * sqrt(dt)
            var state = 42197

            for path in 1...4 {
                var price = spot
                rows.append(MonteCarloStep(id: "\\(path)-0", day: 0, series: "Path \\(path)", price: price))
                for step in 1...totalSteps {
                    state = (state * 48271 + 12345) % 2_147_483_647
                    let u1 = max(Double(abs(state) % 10000) / 10000.0, 0.0001)
                    state = (state * 48271 + 12345) % 2_147_483_647
                    let u2 = Double(abs(state) % 10000) / 10000.0
                    let z = sqrt(-2.0 * log(u1)) * cos(2.0 * Double.pi * u2)
                    price = price * exp(drift + diffusion * z)
                    let dayMark = Int((Double(step) / Double(totalSteps)) * Double(days))
                    rows.append(MonteCarloStep(id: "\\(path)-\\(step)", day: dayMark, series: "Path \\(path)", price: price))
                }
            }
            return rows
        }
        """

        let componentsSource = """
        import SwiftUI

        struct QuantCard<Content: View>: View {
            let title: String
            let caption: String
            @ViewBuilder let content: () -> Content

            var body: some View {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(title)
                            .font(.subheadline)
                            .bold()
                        Spacer()
                        Text(caption)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    content()
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
            }
        }

        struct GreekPill: View {
            let symbol: String
            let label: String
            let value: String
            let tint: Color

            var body: some View {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\\(symbol) \\(label)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(value)
                        .font(.subheadline)
                        .bold()
                        .foregroundStyle(tint)
                        .monospacedDigit()
                }
                .padding(9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(tint.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
            }
        }
        """

        let entrySource = """
        import SwiftUI
        import Charts
        import Capabilities

        struct ContentView: View {
            @State private var strategyIndex = 0
            @State private var spot = 100.0
            @State private var strike = 100.0
            @State private var volatility = 32.0
            @State private var daysToExpiry = 60.0
            @State private var scrubSpot: Double? = nil
            @State private var copied = false

            private var activeStrategy: any OptionStrategy {
                if strategyIndex == 0 {
                    return LongCallStrategy()
                } else if strategyIndex == 1 {
                    return BullCallSpreadStrategy()
                } else {
                    return LongStraddleStrategy()
                }
            }

            private var years: Double { daysToExpiry / 365.0 }
            private var vol: Double { volatility / 100.0 }
            private var rate: Double { 0.045 }

            private var entryPremium: Double {
                activeStrategy.theoreticalValue(spot: spot, strike: strike, rate: rate, vol: vol, years: years)
            }

            private var inspectedSpot: Double {
                scrubSpot ?? spot
            }

            private var inspectedValue: Double {
                activeStrategy.theoreticalValue(spot: inspectedSpot, strike: strike, rate: rate, vol: vol, years: years) - entryPremium
            }

            private var inspectedExpiryPnL: Double {
                activeStrategy.expiryPayoff(spot: inspectedSpot, strike: strike, premium: entryPremium)
            }

            private var delta: Double {
                let h = 0.5
                let up = activeStrategy.theoreticalValue(spot: inspectedSpot + h, strike: strike, rate: rate, vol: vol, years: years)
                let down = activeStrategy.theoreticalValue(spot: max(inspectedSpot - h, 1.0), strike: strike, rate: rate, vol: vol, years: years)
                return (up - down) / (2.0 * h)
            }

            private var gamma: Double {
                let h = 1.0
                let up = activeStrategy.theoreticalValue(spot: inspectedSpot + h, strike: strike, rate: rate, vol: vol, years: years)
                let mid = activeStrategy.theoreticalValue(spot: inspectedSpot, strike: strike, rate: rate, vol: vol, years: years)
                let down = activeStrategy.theoreticalValue(spot: max(inspectedSpot - h, 1.0), strike: strike, rate: rate, vol: vol, years: years)
                return (up - 2.0 * mid + down) / (h * h)
            }

            private var vega: Double {
                let up = activeStrategy.theoreticalValue(spot: inspectedSpot, strike: strike, rate: rate, vol: vol + 0.01, years: years)
                let mid = activeStrategy.theoreticalValue(spot: inspectedSpot, strike: strike, rate: rate, vol: vol, years: years)
                return up - mid
            }

            private var thetaDaily: Double {
                let earlier = activeStrategy.theoreticalValue(spot: inspectedSpot, strike: strike, rate: rate, vol: vol, years: years)
                let later = activeStrategy.theoreticalValue(spot: inspectedSpot, strike: strike, rate: rate, vol: vol, years: max(years - 1.0 / 365.0, 0.0001))
                return later - earlier
            }

            private var mcPaths: [MonteCarloStep] {
                simulatePaths(spot: spot, rate: rate, vol: vol, days: Int(daysToExpiry))
            }

            var body: some View {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Quant Options Workbench")
                                    .font(.title3)
                                    .bold()
                                Text("3-file Black-Scholes + Greeks + Monte Carlo • \\(activeStrategy.tagline)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("Fair: $\\(entryPremium.formatted(.number.precision(.fractionLength(2))))")
                                .font(.caption)
                                .bold()
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(.blue.opacity(0.12), in: Capsule())
                                .foregroundStyle(.blue)
                                .monospacedDigit()
                        }

                        Picker("Strategy", selection: $strategyIndex) {
                            Text("Long Call").tag(0)
                            Text("Bull Spread").tag(1)
                            Text("Straddle").tag(2)
                        }
                        .pickerStyle(.segmented)

                        HStack(spacing: 8) {
                            GreekPill(symbol: "Δ", label: "Delta", value: delta.formatted(.number.precision(.fractionLength(2))), tint: .blue)
                            GreekPill(symbol: "Γ", label: "Gamma", value: gamma.formatted(.number.precision(.fractionLength(3))), tint: .purple)
                            GreekPill(symbol: "ν", label: "Vega", value: vega.formatted(.number.precision(.fractionLength(2))), tint: .teal)
                            GreekPill(symbol: "Θ", label: "Theta/d", value: thetaDaily.formatted(.number.precision(.fractionLength(2))), tint: .orange)
                        }

                        QuantCard(
                            title: "Payoff & Live Black-Scholes Curve",
                            caption: "Drag across chart • Spot $\\(Int(inspectedSpot)) • Expiry \\(inspectedExpiryPnL >= 0 ? "+" : "")$\\(inspectedExpiryPnL.formatted(.number.precision(.fractionLength(1))))"
                        ) {
                            Canvas { context, size in
                                let w = size.width
                                let h = size.height
                                let pad = 16.0
                                let minS = max(strike * 0.55, 20.0)
                                let maxS = strike * 1.45
                                let zeroY = h * 0.58
                                let scaleY = (h * 0.36) / max(strike * 0.35, 15.0)

                                var axis = Path()
                                axis.move(to: CGPoint(x: pad, y: zeroY))
                                axis.addLine(to: CGPoint(x: w - pad, y: zeroY))
                                context.stroke(axis, with: .color(.secondary.opacity(0.35)), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))

                                var expiryPath = Path()
                                var nowPath = Path()
                                let samples = 48
                                for i in 0...samples {
                                    let frac = Double(i) / Double(samples)
                                    let s = minS + (maxS - minS) * frac
                                    let x = pad + (w - 2 * pad) * frac
                                    let pnl = activeStrategy.expiryPayoff(spot: s, strike: strike, premium: entryPremium)
                                    let live = activeStrategy.theoreticalValue(spot: s, strike: strike, rate: rate, vol: vol, years: years) - entryPremium
                                    let yExp = min(max(zeroY - pnl * scaleY, 10), h - 10)
                                    let yNow = min(max(zeroY - live * scaleY, 10), h - 10)
                                    if i == 0 {
                                        expiryPath.move(to: CGPoint(x: x, y: yExp))
                                        nowPath.move(to: CGPoint(x: x, y: yNow))
                                    } else {
                                        expiryPath.addLine(to: CGPoint(x: x, y: yExp))
                                        nowPath.addLine(to: CGPoint(x: x, y: yNow))
                                    }
                                }
                                context.stroke(expiryPath, with: .color(.green), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                                context.stroke(nowPath, with: .color(.blue), style: StrokeStyle(lineWidth: 2, dash: [5, 3]))

                                let curFrac = min(max((inspectedSpot - minS) / (maxS - minS), 0), 1)
                                let cx = pad + (w - 2 * pad) * curFrac
                                var marker = Path()
                                marker.move(to: CGPoint(x: cx, y: 8))
                                marker.addLine(to: CGPoint(x: cx, y: h - 8))
                                context.stroke(marker, with: .color(.orange.opacity(0.8)), lineWidth: 1.5)

                                let cy = min(max(zeroY - inspectedExpiryPnL * scaleY, 10), h - 10)
                                let dot = CGRect(x: cx - 5, y: cy - 5, width: 10, height: 10)
                                context.fill(Path(ellipseIn: dot), with: .color(.orange))

                                context.draw(
                                    Text("Green: Expiry • Blue: T+0").font(.caption2).foregroundStyle(.secondary),
                                    at: CGPoint(x: w / 2, y: 12),
                                    anchor: .center
                                )
                            }
                            .frame(width: \(canvasW), height: \(canvasH))
                            .gesture(
                                DragGesture(minimumDistance: 0)
                                    .onChanged { value in
                                        let minS = max(strike * 0.55, 20.0)
                                        let maxS = strike * 1.45
                                        let frac = min(max((value.location.x - 16.0) / (\(canvasW).0 - 32.0), 0), 1)
                                        scrubSpot = minS + (maxS - minS) * frac
                                    }
                                    .onEnded { _ in
                                        scrubSpot = nil
                                    }
                            )
                        }

                        QuantCard(title: "Monte Carlo Underlying Paths", caption: "Box-Muller GBM (4 paths)") {
                            Chart(mcPaths) { row in
                                LineMark(
                                    x: .value("Day", row.day),
                                    y: .value("Price", row.price)
                                )
                                .foregroundStyle(by: .value("Path", row.series))
                                .interpolationMethod(.catmullRom)
                            }
                            .frame(height: 135)
                        }

                        QuantCard(title: "Model Parameters", caption: "Instant live recalculation") {
                            VStack(spacing: 8) {
                                HStack {
                                    Text("Spot $\\(Int(spot))").frame(width: 92, alignment: .leading)
                                    Slider(value: $spot, in: 50...160, step: 1)
                                }
                                HStack {
                                    Text("Strike $\\(Int(strike))").frame(width: 92, alignment: .leading)
                                    Slider(value: $strike, in: 50...160, step: 1)
                                }
                                HStack {
                                    Text("IV \\(Int(volatility))%").frame(width: 92, alignment: .leading)
                                    Slider(value: $volatility, in: 10...90, step: 1)
                                }
                                HStack {
                                    Text("Expiry \\(Int(daysToExpiry))d").frame(width: 92, alignment: .leading)
                                    Slider(value: $daysToExpiry, in: 7...365, step: 1)
                                }
                            }
                            .font(.caption)
                            .monospacedDigit()
                        }

                        HStack {
                            Button(copied ? "Copied!" : "Copy Greeks") {
                                Task {
                                    let text = "\\(activeStrategy.title) S=\\(Int(spot)) K=\\(Int(strike)) IV=\\(Int(volatility))% Fair=$\\(entryPremium.formatted(.number.precision(.fractionLength(2)))) Δ=\\(delta.formatted(.number.precision(.fractionLength(2))))"
                                    try? await Host.copy(text)
                                    copied = true
                                }
                            }
                            .buttonStyle(.bordered)
                            Spacer()
                            Button("Ask AI Hedge Plan") {
                                Task {
                                    try? await Host.sendPrompt("How can I delta-hedge a \\(activeStrategy.title) with spot $\\(Int(spot)), strike $\\(Int(strike)), \\(Int(volatility))% IV, and \\(Int(daysToExpiry)) days to expiry?")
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
            id: "challenge-quant-workbench",
            title: "Quant Options Workbench",
            subtitle: "3-file Black-Scholes, Greeks, Monte Carlo & Canvas scrubber",
            symbol: "function",
            section: .engineChallenges,
            badges: ["3-File", "Protocols", "Black-Scholes", "Canvas + Charts"],
            macOSFitNote: "3-file Swift architecture (QuantModels.swift + QuantComponents.swift + QuantWorkbench.swift) combining custom protocols/existentials, generic views, analytical Black-Scholes + finite-difference Greeks, Box-Muller Monte Carlo paths, and interactive Canvas payoff scrubbing.",
            preferredStyle: .window,
            chatPrompt: "Build a Black-Scholes options workbench with Greeks, payoff scrubber, and Monte Carlo price simulations.",
            files: [
                SourceFile(name: "QuantModels.swift", content: modelsSource, isLibrary: true),
                SourceFile(name: "QuantComponents.swift", content: componentsSource, isLibrary: true),
                SourceFile(name: "QuantWorkbench.swift", content: entrySource),
            ],
            defaultHostData: [:],
            defaultLocationFixture: nil,
            allowedNetworkHosts: []
        )
    }
}
