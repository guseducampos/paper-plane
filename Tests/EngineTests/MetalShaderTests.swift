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
    @Test func validatorAcceptsSafeBoundedFragmentShaders() {
        let valid = """
        float2 p = uv * 2.0 - 1.0;
        float acc = 0.0;
        for (int i = 0; i < 32; i++) {
            acc += sin(p.x * float(i + 1) + time) * 0.02;
        }
        return float4(0.5 + acc, uv.y, p0, 1.0);
        """
        let result = MetalShaderValidator.validate(valid)
        guard case .success = result else {
            Issue.record("expected valid bounded shader to pass, got \(result)")
            return
        }
    }

    @Test func validatorRejectsUnsafeConstructsAndUnboundedLoops() {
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
        ]
        for snippet in cases {
            if case .success = MetalShaderValidator.validate(snippet) {
                Issue.record("expected validator to reject unsafe shader: \(snippet.prefix(60))")
            }
        }
    }

    @Test func resolverRejectsMissingCapabilitiesAndUnsafeLiteralShaders() {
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
            Issue.record("expected > 8 parameters to be rejected at compile time")
        case .rejected(let diagnostics):
            #expect(diagnostics.contains { $0.code == .wrongArguments })
        }
    }

    @MainActor
    @Test func rendersRealMetalShaderPixelsWithUniforms() throws {
        let source = """
        import SwiftUI
        import Capabilities

        struct ContentView: View {
            var body: some View {
                MetalShaderView(
                    fragment: "return float4(uv.x, uv.y, p0, 1.0);",
                    time: 1.5,
                    touch: CGPoint(x: 40, y: 20),
                    parameters: [0.8]
                )
                .frame(width: 120, height: 80)
            }
        }
        """

        guard case .compiled(let compiled) = compileProgram(source: source) else {
            Issue.record("expected MetalShaderView program to compile")
            return
        }
        let session = ProgramSession(compiled)
        guard case .rendered(let first) = session.outcome else {
            Issue.record("expected MetalShaderView program to render")
            return
        }
        let model = ProgramModel(
            node: first,
            updates: session.updates,
            liveTasks: { session.liveTaskCount },
            failure: { session.failure }
        )
        let pngData = try #require(snapshotPNG(
            of: ProgramView(model: model).frame(width: 120, height: 80),
            inFixedSize: CGSize(width: 120, height: 80)
        ))
        let sourceImage = try #require(CGImageSourceCreateWithData(pngData as CFData, nil))
        let cg = try #require(CGImageSourceCreateImageAtIndex(sourceImage, 0, nil))
        let width = cg.width
        let height = cg.height
        #expect(width >= 100 && height >= 60)

        var rgba = Array(repeating: UInt8(0), count: width * height * 4)
        let ctx = try #require(CGContext(
            data: &rgba,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))

        let topLeftOffset = (10 * width + 10) * 4
        let bottomRightOffset = ((height - 10) * width + (width - 10)) * 4
        let tlRed = rgba[topLeftOffset]
        let brRed = rgba[bottomRightOffset]
        let tlBlue = rgba[topLeftOffset + 2]

        #expect(brRed > tlRed + 100, "expected horizontal red gradient from Metal fragment uv.x (left=\(tlRed), right=\(brRed))")
        #expect(tlBlue > 150, "expected blue channel from p0=0.8 uniform (blue=\(tlBlue))")
        _ = session.close()
    }
}
