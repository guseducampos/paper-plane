import CoreGraphics
import Engine
import EngineBytecode
import EngineSwiftUI
import Foundation
import ImageIO
import SwiftUI
import Testing
import ViewSnapshot

@Suite struct MetalShaderTests {
    @Test func validatorAcceptsSafeBoundedFragmentShadersAndCRLFComments() {
        let valid = """
        // header comment with CRLF\r
        float2 p = uv * 2.0 - 1.0;\r
        float acc = 0.0;\r
        for (int i = 0; i < 32; i++) {\r
            acc += sin(p.x * float(i + 1) + time) * 0.02;\r
        }\r
        return float4(0.5 + acc, uv.y, p0, 1.0);
        """
        let result = MetalShaderValidator.validate(valid)
        guard case .success = result else {
            Issue.record("expected valid bounded shader to pass, got \(result)")
            return
        }
    }

    @Test func validatorRejectsUnsafeConstructsAndSecurityBypasses() {
        let siblingLoops = String(repeating: "for (int i = 0; i < 128; i++) { x += 0.001; }\n", count: 5) + "return float4(x);"
        let cases: [String] = [
            "",
            "float x = 1.0;",
            "while (true) {} return float4(1.0);",
            "do { } while (false); return float4(1.0);",
            "goto end; end: return float4(1.0);",
            "#include <metal_stdlib>\nreturn float4(1.0);",
            "device float *ptr; return float4(1.0);",
            "thread float x = 1.0; return float4(x);",
            "float x = 1.0; float y = &x; return float4(y);",
            "for (int i = 0; i < 500; i++) { } return float4(1.0);",
            "for (int i = 0; i < int(time); i++) { } return float4(1.0);",
            "for (int i = 0; i < 32; i++) { for (int j = 0; j < 32; j++) { } } return float4(1.0);",
            "for (int i = 0; i < 4; i++) { for (int j = 0; j < 4; j++) { for (int k = 0; k < 4; k++) { } } } return float4(1.0);",
            String(repeating: " ", count: maximumMetalShaderSourceBytes + 10) + "return float4(1.0);",
            "%:define DEV de%:%:vice\nreturn float4(1.0);",
            "for (int i = 0; i < 128; i++) { <% } for (int j = 0; j < 128; j++) {} } return float4(1.0);",
            "<: :> return float4(1.0);",
            "wh\\\nile (uv.x < 2.0) {} return float4(1.0);",
            "for (int i = 0; i < 10; i++) { /\\\n/ }\n } return float4(1.0);",
            "return float4(1.0); } float4 evil() { return float4(1.0);",
            "struct A { float f() { return 1.0; } }; return float4(1.0);",
            "float a = uv.x; for (int i = 0; i < 10; i++) { i = 0; } return float4(a);",
            "float a = uv.x; for (int i = 0; i < 10; i++) { i--; } return float4(a);",
            "float a = uv.x; for (int i = 0; i < 10; i++) { i -= 1; } return float4(a);",
            "float a = uv.x; for (int i = 0; i < 10; i++) { ++i; } return float4(a);",
            "float a = uv.x; for (int i = 0; i < 10; i++) { (i) = 0; } return float4(a);",
            "float a = uv.x; for (int i = 0; i < 10; i++) { --(i); } return float4(a);",
            "for (int i = 0; i <= 9223372036854775807; i++) {} return float4(1.0);",
            "for (int i = 0; i < 10; i += 9223372036854775807) {} return float4(1.0);",
            "for (int i = 2147483640; i <= 2147483647; i++) {} return float4(1.0);",
            "for (int i = 2147483648; i < 1000000000; i++) {} return float4(1.0);",
            "for (int i = 010000000; i < 9000000; i++) {} return float4(1.0);",
            "float a[4]; return float4(a[0]);",
            "float x = uv.x; auto p = bitand x; return float4(x);",
            "int expVal = 0; float m = frexp(uv.x, expVal); return float4(m);",
            "for (int i = 0; i < 4; i++) { for (int i = 0; i < 4; i++) {} } return float4(1.0);",
            "float x = 0.0;\n" + siblingLoops,
        ]
        for snippet in cases {
            if case .success = MetalShaderValidator.validate(snippet) {
                Issue.record("expected validator to reject unsafe shader: \(snippet.prefix(70))")
            }
        }
    }

    @Test func resolverEnforcesContractAndDiagnostics() {
        let withoutImport = """
        import SwiftUI
        struct ContentView: View {
            var body: some View {
                MetalShaderView(fragment: "return float4(uv.x, uv.y, 0.5, 1.0);")
            }
        }
        """
        if case .compiled = compileProgram(source: withoutImport) {
            Issue.record("expected MetalShaderView without import Capabilities to be rejected")
        }

        let unsafeLiteral = """
        import SwiftUI
        import Capabilities
        struct ContentView: View {
            var body: some View {
                MetalShaderView(fragment: "while (true) {} return float4(1.0);")
            }
        }
        """
        switch compileProgram(source: unsafeLiteral) {
        case .compiled:
            Issue.record("expected unsafe literal shader to be rejected at compile time")
        case .rejected(let diagnostics):
            #expect(diagnostics.contains { $0.code == .unsupportedSyntax && $0.item.contains("while") })
        }

        let outOfOrder = """
        import SwiftUI
        import Capabilities
        struct ContentView: View {
            var body: some View {
                MetalShaderView(time: 1.0, fragment: "return float4(1.0);")
            }
        }
        """
        switch compileProgram(source: outOfOrder) {
        case .compiled:
            Issue.record("expected out-of-order arguments to be rejected")
        case .rejected(let diagnostics):
            #expect(diagnostics.contains { $0.code == .wrongArguments && $0.item.contains("out of order") })
        }

        let duplicateLabel = """
        import SwiftUI
        import Capabilities
        struct ContentView: View {
            var body: some View {
                MetalShaderView(fragment: "return float4(1.0);", time: 1.0, time: 2.0)
            }
        }
        """
        switch compileProgram(source: duplicateLabel) {
        case .compiled:
            Issue.record("expected duplicate label to be rejected")
        case .rejected(let diagnostics):
            #expect(diagnostics.contains { $0.code == .wrongArguments && $0.item.contains("duplicate") })
        }

        let tooManyParams = """
        import SwiftUI
        import Capabilities
        struct ContentView: View {
            var body: some View {
                MetalShaderView(
                    fragment: "return float4(uv.x, uv.y, p0, 1.0);",
                    parameters: [1, 2, 3, 4, 5, 6, 7, 8, 9]
                )
            }
        }
        """
        switch compileProgram(source: tooManyParams) {
        case .compiled:
            Issue.record("expected > 8 literal parameters to be rejected")
        case .rejected(let diagnostics):
            #expect(diagnostics.contains { $0.code == .wrongArguments })
        }

        let hugeTime = """
        import SwiftUI
        import Capabilities
        struct ContentView: View {
            var body: some View {
                MetalShaderView(fragment: "return float4(1.0);", time: 1e12)
            }
        }
        """
        if case .compiled = compileProgram(source: hugeTime) {
            Issue.record("expected literal time beyond 1e9 to be rejected")
        }

        let hugeParam = """
        import SwiftUI
        import Capabilities
        struct ContentView: View {
            var body: some View {
                MetalShaderView(fragment: "return float4(1.0);", parameters: [1e12])
            }
        }
        """
        if case .compiled = compileProgram(source: hugeParam) {
            Issue.record("expected literal parameter beyond 1e9 to be rejected")
        }

        let inBackground = """
        import SwiftUI
        import Capabilities
        struct ContentView: View {
            var body: some View {
                Text("Hi")
                    .background(MetalShaderView(fragment: "return float4(uv.x, uv.y, 0.5, 1.0);"))
            }
        }
        """
        if case .rejected(let diagnostics) = compileProgram(source: inBackground) {
            Issue.record("expected MetalShaderView inside .background(...) to compile, got \(diagnostics)")
        }

        let outsideViewBuilder = """
        import SwiftUI
        import Capabilities
        struct ContentView: View {
            var body: some View {
                let _ = MetalShaderView(fragment: "return float4(1.0);")
                Text("Hi")
            }
        }
        """
        switch compileProgram(source: outsideViewBuilder) {
        case .compiled:
            Issue.record("expected MetalShaderView outside view builder to be rejected")
        case .rejected(let diagnostics):
            #expect(diagnostics.contains { $0.code == .unsupportedSyntax && $0.item.contains("outside a view builder") })
        }

        let moduleQualified = """
        import SwiftUI
        import Capabilities
        struct ContentView: View {
            var body: some View {
                Capabilities.MetalShaderView(fragment: "return float4(1.0);")
            }
        }
        """
        switch compileProgram(source: moduleQualified) {
        case .compiled:
            Issue.record("expected Capabilities.MetalShaderView to be rejected")
        case .rejected(let diagnostics):
            #expect(diagnostics.contains { $0.code == .unsupportedSyntax && $0.item.contains("module-qualified") })
        }
    }

    @Test func vmEnforcesNodeCapAndRuntimeArgumentLimits() {
        let tooManyNodes = """
        import SwiftUI
        import Capabilities
        struct ContentView: View {
            var body: some View {
                VStack {
                    ForEach(0..<20, id: \\.self) { _ in
                        MetalShaderView(fragment: "return float4(1.0);")
                    }
                }
            }
        }
        """
        guard case .compiled(let nodesProgram) = compileProgram(source: tooManyNodes) else {
            Issue.record("expected tooManyNodes to compile")
            return
        }
        let nodesSession = ProgramSession(nodesProgram)
        if case .rendered = nodesSession.outcome {
            Issue.record("expected > \(maximumMetalShaderNodes) MetalShaderView nodes to trap")
        }
        _ = nodesSession.close()

        let runtimeTooManyParams = """
        import SwiftUI
        import Capabilities
        struct ContentView: View {
            var body: some View {
                let extra = Array(repeating: 0.5, count: 10)
                MetalShaderView(fragment: "return float4(1.0);", parameters: extra)
            }
        }
        """
        guard case .compiled(let paramsProgram) = compileProgram(source: runtimeTooManyParams) else {
            Issue.record("expected runtimeTooManyParams to compile")
            return
        }
        let paramsSession = ProgramSession(paramsProgram)
        if case .rendered = paramsSession.outcome {
            Issue.record("expected runtime parameters.count > 8 to trap")
        }
        _ = paramsSession.close()

        let runtimeHugeTime = """
        import SwiftUI
        import Capabilities
        struct ContentView: View {
            var body: some View {
                let t = 1e12 * 2.0
                MetalShaderView(fragment: "return float4(1.0);", time: t)
            }
        }
        """
        guard case .compiled(let timeProgram) = compileProgram(source: runtimeHugeTime) else {
            Issue.record("expected runtimeHugeTime to compile")
            return
        }
        let timeSession = ProgramSession(timeProgram)
        if case .rendered = timeSession.outcome {
            Issue.record("expected runtime time > 1e9 to trap")
        }
        _ = timeSession.close()
    }
}

extension OneAtATimeOnTheMainActor {
    @MainActor
    @Suite(.serialized)
    struct MetalShaderRenderTests {
        @Test func rendersRealMetalShaderPixelsWithUniforms() throws {
            let source = """
            import SwiftUI
            import Capabilities

            struct ContentView: View {
                var body: some View {
                    MetalShaderView(
                        fragment: "return float4(uv.x, uv.y, p0, 1.0);",
                        time: 0.0,
                        touch: CGPoint(x: 100, y: 100),
                        parameters: [0.8]
                    )
                    .frame(width: 200, height: 200)
                }
            }
            """
            guard case .compiled(let program) = compileProgram(source: source) else {
                Issue.record("expected valid MetalShaderView program to compile")
                return
            }

            let session = ProgramSession(program)
            defer { _ = session.close() }
            guard case .rendered(let tree) = session.outcome else {
                Issue.record("expected MetalShaderView program to render")
                return
            }

            let model = ProgramModel(
                node: tree,
                updates: session.updates,
                liveTasks: { session.liveTaskCount },
                failure: { session.failure }
            )
            let pngData = try #require(snapshotPNG(
                of: ProgramView(model: model).frame(width: 200, height: 200),
                inFixedSize: CGSize(width: 200, height: 200)
            ))
            guard let cgImage = decodePNG(pngData) else {
                Issue.record("expected snapshotPNG to decode to CGImage")
                return
            }

            let topLeft = samplePixel(cgImage, u: 0.1, v: 0.1)
            let bottomRight = samplePixel(cgImage, u: 0.9, v: 0.9)

            #expect(bottomRight.r > topLeft.r + 120)
            #expect(bottomRight.g > topLeft.g + 120)
            #expect(topLeft.b > 170)
            #expect(bottomRight.b > 170)
        }

        @Test func rendersMultipleSizesDynamicErrorAndThinStripSafely() throws {
            let source = """
            import SwiftUI
            import Capabilities

            struct ContentView: View {
                var body: some View {
                    let bad = "while" + " (true) {} return float4(1.0);"
                    VStack(spacing: 4) {
                        MetalShaderView(fragment: "return float4(0.9, 0.2, 0.1, 1.0);")
                            .frame(width: 120, height: 40)
                        MetalShaderView(fragment: "return float4(0.1, 0.2, 0.9, 1.0);")
                            .frame(width: 80, height: 60)
                        MetalShaderView(fragment: "return float4(0.2, 0.9, 0.2, 1.0);")
                            .frame(width: 120, height: 1)
                        MetalShaderView(fragment: bad)
                            .frame(width: 120, height: 40)
                    }
                    .frame(width: 160, height: 180)
                }
            }
            """
            guard case .compiled(let program) = compileProgram(source: source) else {
                Issue.record("expected multi-shader program to compile")
                return
            }

            let session = ProgramSession(program)
            defer { _ = session.close() }
            guard case .rendered(let tree) = session.outcome else {
                Issue.record("expected multi-shader program to render")
                return
            }

            let model = ProgramModel(
                node: tree,
                updates: session.updates,
                liveTasks: { session.liveTaskCount },
                failure: { session.failure }
            )
            let pngData = try #require(snapshotPNG(
                of: ProgramView(model: model).frame(width: 160, height: 180),
                inFixedSize: CGSize(width: 160, height: 180)
            ))
            #expect(decodePNG(pngData) != nil)
        }

        @Test func compilesAndRendersRaymarchAndFractalShaders() throws {
            let source = """
            import SwiftUI
            import Capabilities

            struct ContentView: View {
                var body: some View {
                    MetalShaderView(
                        fragment: \"\"\"
                        float2 p = uv * 2.0 - 1.0;
                        float3 ro = float3(0.0, 0.0, 3.0);
                        float3 rd = normalize(float3(p, -1.7));
                        float dist = 0.0;
                        float hit = 0.0;
                        for (int i = 0; i < 32; i++) {
                            float3 pos = ro + rd * dist;
                            float d = length(pos) - 0.8;
                            if (d < 0.005) { hit = 1.0; break; }
                            dist += d;
                        }
                        return hit > 0.5 ? float4(0.2, 0.7, 0.95, 1.0) : float4(0.05, 0.05, 0.1, 1.0);
                        \"\"\",
                        time: 1.0,
                        touch: CGPoint(x: 80, y: 80),
                        parameters: [1.0, 0.5, 0.6, 0.2]
                    )
                    .frame(width: 160, height: 160)
                }
            }
            """
            guard case .compiled(let program) = compileProgram(source: source) else {
                Issue.record("expected raymarch shader to compile")
                return
            }
            let session = ProgramSession(program)
            defer { _ = session.close() }
            guard case .rendered(let tree) = session.outcome else {
                Issue.record("expected raymarch shader to render")
                return
            }
            let model = ProgramModel(
                node: tree,
                updates: session.updates,
                liveTasks: { session.liveTaskCount },
                failure: { session.failure }
            )
            let pngData = try #require(snapshotPNG(
                of: ProgramView(model: model).frame(width: 160, height: 160),
                inFixedSize: CGSize(width: 160, height: 160)
            ))
            guard let cgImage = decodePNG(pngData) else {
                Issue.record("expected raymarch PNG to decode")
                return
            }
            let center = samplePixel(cgImage, u: 0.5, v: 0.5)
            let corner = samplePixel(cgImage, u: 0.05, v: 0.05)
            #expect(center.b > corner.b + 120)
            #expect(center.g > corner.g + 100)
        }
    }
}

private func decodePNG(_ data: Data) -> CGImage? {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
    return CGImageSourceCreateImageAtIndex(source, 0, nil)
}

private func samplePixel(_ image: CGImage, u: Double, v: Double) -> (r: UInt8, g: UInt8, b: UInt8) {
    let width = image.width
    let height = image.height
    var bytes = [UInt8](repeating: 0, count: width * height * 4)
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
    guard let context = CGContext(
        data: &bytes,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: width * 4,
        space: colorSpace,
        bitmapInfo: bitmapInfo
    ) else {
        return (0, 0, 0)
    }
    context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
    let x = min(max(Int(Double(width) * u), 0), width - 1)
    let y = min(max(Int(Double(height) * v), 0), height - 1)
    let offset = (y * width + x) * 4
    return (bytes[offset], bytes[offset + 1], bytes[offset + 2])
}
