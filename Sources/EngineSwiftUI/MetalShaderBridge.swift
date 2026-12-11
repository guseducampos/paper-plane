import CoreGraphics
import EngineBytecode
import EngineVM
import Foundation
import Metal
import SwiftUI

let metalShaderAPI = metalShaderViewAPI

private let maximumMetalTextureDimension = 960
private let metalRenderScale: Double = 1.5
private let maximumCachedPipelines = 32

private struct MetalUniformBuffer {
    var header: SIMD4<Float>
    var meta: SIMD4<Float>
    var params0: SIMD4<Float>
    var params1: SIMD4<Float>
}

private enum MetalRenderOutcome {
    case image(CGImage)
    case error(String)
}

private enum PipelineEntry {
    case ready(any MTLRenderPipelineState)
    case failed(String)
}

@MainActor
private final class MetalShaderEngine {
    static let shared = MetalShaderEngine()

    private let device: (any MTLDevice)?
    private let queue: (any MTLCommandQueue)?
    private var pipelineCache: [String: PipelineEntry] = [:]
    private var cacheOrder: [String] = []
    private var texture: (any MTLTexture)?
    private var textureWidth = 0
    private var textureHeight = 0
    private var pixelBuffer: [UInt8] = []
    private let colorSpace = CGColorSpaceCreateDeviceRGB()

    private init() {
        let dev = MTLCreateSystemDefaultDevice()
        self.device = dev
        self.queue = dev?.makeCommandQueue()
    }

    func render(
        fragment: String,
        width: Double,
        height: Double,
        time: Double,
        touchX: Double,
        touchY: Double,
        parameters: [Double]
    ) -> MetalRenderOutcome {
        guard let device, let queue else {
            return .error("Metal device is unavailable on this machine.")
        }
        guard parameters.count <= maximumMetalShaderParameters else {
            return .error("MetalShaderView accepts at most \(maximumMetalShaderParameters) parameters.")
        }

        let pipeline: any MTLRenderPipelineState
        switch pipelineFor(fragment: fragment, device: device) {
        case .ready(let state):
            pipeline = state
        case .failed(let message):
            return .error(message)
        }

        let pixelW = min(max(Int((width * metalRenderScale).rounded()), 16), maximumMetalTextureDimension)
        let pixelH = min(max(Int((height * metalRenderScale).rounded()), 16), maximumMetalTextureDimension)
        guard let target = ensureTexture(device: device, width: pixelW, height: pixelH) else {
            return .error("Could not allocate Metal render target.")
        }

        var padded: [Float] = [0, 0, 0, 0, 0, 0, 0, 0]
        for idx in 0..<min(parameters.count, maximumMetalShaderParameters) {
            let v = parameters[idx]
            padded[idx] = v.isFinite ? Float(v) : 0
        }

        var uniforms = MetalUniformBuffer(
            header: SIMD4<Float>(Float(max(width, 1)), Float(max(height, 1)), Float(touchX), Float(touchY)),
            meta: SIMD4<Float>(Float(time.isFinite ? time : 0), 0, 0, 0),
            params0: SIMD4<Float>(padded[0], padded[1], padded[2], padded[3]),
            params1: SIMD4<Float>(padded[4], padded[5], padded[6], padded[7])
        )

        let descriptor = MTLRenderPassDescriptor()
        descriptor.colorAttachments[0].texture = target
        descriptor.colorAttachments[0].loadAction = .clear
        descriptor.colorAttachments[0].storeAction = .store
        descriptor.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)

        guard let commandBuffer = queue.makeCommandBuffer(),
              let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: descriptor) else {
            return .error("Could not create Metal command encoder.")
        }

        encoder.setRenderPipelineState(pipeline)
        encoder.setFragmentBytes(&uniforms, length: MemoryLayout<MetalUniformBuffer>.stride, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()
        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()

        if let error = commandBuffer.error {
            return .error("Metal execution failed: \(error.localizedDescription)")
        }

        let bytesPerRow = pixelW * 4
        let totalBytes = bytesPerRow * pixelH
        if pixelBuffer.count != totalBytes {
            pixelBuffer = Array(repeating: 0, count: totalBytes)
        }
        target.getBytes(
            &pixelBuffer,
            bytesPerRow: bytesPerRow,
            from: MTLRegionMake2D(0, 0, pixelW, pixelH),
            mipmapLevel: 0
        )

        let data = Data(pixelBuffer)
        guard let provider = CGDataProvider(data: data as CFData) else {
            return .error("Could not create image provider from Metal output.")
        }
        let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        guard let cgImage = CGImage(
            width: pixelW,
            height: pixelH,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: bitmapInfo,
            provider: provider,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
        ) else {
            return .error("Could not decode Metal render target into CGImage.")
        }
        return .image(cgImage)
    }

    private func ensureTexture(device: any MTLDevice, width: Int, height: Int) -> (any MTLTexture)? {
        if let existing = texture, textureWidth == width, textureHeight == height {
            return existing
        }
        let desc = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .bgra8Unorm,
            width: width,
            height: height,
            mipmapped: false
        )
        desc.usage = [.renderTarget]
        desc.storageMode = .shared
        guard let created = device.makeTexture(descriptor: desc) else { return nil }
        texture = created
        textureWidth = width
        textureHeight = height
        return created
    }

    private func pipelineFor(fragment: String, device: any MTLDevice) -> PipelineEntry {
        if let cached = pipelineCache[fragment] {
            return cached
        }
        let outcome: PipelineEntry
        switch MetalShaderValidator.validate(fragment) {
        case .failure(let error):
            let suffix = error.alternative.map { " (\($0))" } ?? ""
            outcome = .failed("Shader rejected: \(error.item)\(suffix)")
        case .success(let sanitized):
            outcome = compilePipeline(sanitizedBody: sanitized, device: device)
        }

        if pipelineCache.count >= maximumCachedPipelines, let oldest = cacheOrder.first {
            cacheOrder.removeFirst()
            pipelineCache.removeValue(forKey: oldest)
        }
        pipelineCache[fragment] = outcome
        cacheOrder.append(fragment)
        return outcome
    }

    private func compilePipeline(sanitizedBody: String, device: any MTLDevice) -> PipelineEntry {
        let source = wrapMSL(body: sanitizedBody)
        let options = MTLCompileOptions()
        options.mathMode = .fast
        let library: any MTLLibrary
        do {
            library = try device.makeLibrary(source: source, options: options)
        } catch {
            return .failed("Metal compile error: \(error.localizedDescription)")
        }
        guard let vertexFunction = library.makeFunction(name: "dui_fullscreen_vertex"),
              let fragmentFunction = library.makeFunction(name: "dui_fullscreen_fragment") else {
            return .failed("Metal shader entry functions could not be loaded.")
        }
        let desc = MTLRenderPipelineDescriptor()
        desc.vertexFunction = vertexFunction
        desc.fragmentFunction = fragmentFunction
        desc.colorAttachments[0].pixelFormat = .bgra8Unorm
        do {
            let state = try device.makeRenderPipelineState(descriptor: desc)
            return .ready(state)
        } catch {
            return .failed("Metal pipeline error: \(error.localizedDescription)")
        }
    }

    private func wrapMSL(body: String) -> String {
        """
        #include <metal_stdlib>
        using namespace metal;

        struct DUIShaderUniforms {
            float4 header;
            float4 meta;
            float4 params0;
            float4 params1;
        };

        struct DUIVertexOut {
            float4 position [[position]];
            float2 uv;
        };

        vertex DUIVertexOut dui_fullscreen_vertex(uint vid [[vertex_id]]) {
            float2 pos[3] = { float2(-1.0, -1.0), float2(3.0, -1.0), float2(-1.0, 3.0) };
            float2 uvs[3] = { float2(0.0, 1.0), float2(2.0, 1.0), float2(0.0, -1.0) };
            DUIVertexOut out;
            out.position = float4(pos[vid], 0.0, 1.0);
            out.uv = uvs[vid];
            return out;
        }

        inline float4 dui_user_shade(
            float2 uv,
            float2 fragCoord,
            float2 size,
            float2 touch,
            float2 touchUV,
            float time,
            float p0, float p1, float p2, float p3,
            float p4, float p5, float p6, float p7
        ) {
        \(body)
        }

        fragment float4 dui_fullscreen_fragment(
            DUIVertexOut in [[stage_in]],
            constant DUIShaderUniforms &u [[buffer(0)]]
        ) {
            float2 safeSize = max(u.header.xy, float2(1.0, 1.0));
            float2 uv = clamp(in.uv, 0.0, 1.0);
            float2 fragCoord = uv * safeSize;
            float2 touch = u.header.zw;
            float2 touchUV = clamp(touch / safeSize, 0.0, 1.0);
            float4 col = dui_user_shade(
                uv, fragCoord, safeSize, touch, touchUV, u.meta.x,
                u.params0.x, u.params0.y, u.params0.z, u.params0.w,
                u.params1.x, u.params1.y, u.params1.z, u.params1.w
            );
            float4 c = clamp(col, 0.0, 1.0);
            return float4(c.rgb * c.a, c.a);
        }
        """
    }
}

struct EngineMetalShaderView: View {
    let fragment: String
    let time: Double
    let touchX: Double
    let touchY: Double
    let parameters: [Double]

    var body: some View {
        GeometryReader { geo in
            if geo.size.width >= 2 && geo.size.height >= 2 {
                switch MetalShaderEngine.shared.render(
                    fragment: fragment,
                    width: geo.size.width,
                    height: geo.size.height,
                    time: time,
                    touchX: touchX,
                    touchY: touchY,
                    parameters: parameters
                ) {
                case .image(let cgImage):
                    Image(decorative: cgImage, scale: metalRenderScale)
                        .resizable()
                        .interpolation(.medium)
                case .error(let message):
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Metal Shader Error", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .bold()
                            .foregroundStyle(.orange)
                        Text(message)
                            .font(.caption2)
                            .monospaced()
                            .foregroundStyle(.white.opacity(0.85))
                            .lineLimit(6)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .background(Color.black.opacity(0.9))
                }
            } else {
                Color.black
            }
        }
    }
}

@MainActor
func engineMetalShader(_ node: ViewNode) -> AnyView {
    AnyView(
        EngineMetalShaderView(
            fragment: node.string(0) ?? "",
            time: node.double(1) ?? 0,
            touchX: node.double(2) ?? 0,
            touchY: node.double(3) ?? 0,
            parameters: node.numbers(4)
        )
    )
}
