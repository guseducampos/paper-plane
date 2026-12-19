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
private let maximumFailedCompileCache = 8
private let maximumPooledTextures = 8
private let maximumCachedFrames = 16

private struct MetalUniformBuffer: Equatable, Hashable {
    var header: SIMD4<Float>
    var meta: SIMD4<Float>
    var params0: SIMD4<Float>
    var params1: SIMD4<Float>

    func hash(into hasher: inout Hasher) {
        hasher.combine(header.x.bitPattern)
        hasher.combine(header.y.bitPattern)
        hasher.combine(header.z.bitPattern)
        hasher.combine(header.w.bitPattern)
        hasher.combine(meta.x.bitPattern)
        hasher.combine(params0.x.bitPattern)
        hasher.combine(params0.y.bitPattern)
        hasher.combine(params0.z.bitPattern)
        hasher.combine(params0.w.bitPattern)
        hasher.combine(params1.x.bitPattern)
        hasher.combine(params1.y.bitPattern)
        hasher.combine(params1.z.bitPattern)
        hasher.combine(params1.w.bitPattern)
    }
}

private struct TextureSizeKey: Hashable {
    let width: Int
    let height: Int
}

private struct FrameCacheKey: Hashable {
    let sanitizedBody: String
    let pixelW: Int
    let pixelH: Int
    let uniforms: MetalUniformBuffer
}

private enum MetalRenderOutcome {
    case image(CGImage)
    case error(String)
}

private enum PipelineLookup {
    case ready(any MTLRenderPipelineState, sanitized: String)
    case failed(String)
}

@MainActor
private final class MetalShaderEngine {
    static let shared = MetalShaderEngine()

    private let device: (any MTLDevice)?
    private let queue: (any MTLCommandQueue)?
    private var pipelineCache: [String: any MTLRenderPipelineState] = [:]
    private var pipelineOrder: [String] = []
    private var failedCompileCache: [String: String] = [:]
    private var failedCompileOrder: [String] = []
    private var texturePool: [TextureSizeKey: any MTLTexture] = [:]
    private var textureOrder: [TextureSizeKey] = []
    private var frameCache: [FrameCacheKey: CGImage] = [:]
    private var frameOrder: [FrameCacheKey] = []
    private let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()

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
        guard width.isFinite, height.isFinite, width > 0, height > 0 else {
            return .error("MetalShaderView received invalid dimensions.")
        }
        guard parameters.count <= maximumMetalShaderParameters else {
            return .error("MetalShaderView accepts at most \(maximumMetalShaderParameters) parameters.")
        }

        let pipeline: any MTLRenderPipelineState
        let sanitized: String
        switch pipelineFor(fragment: fragment, device: device) {
        case .ready(let state, let body):
            pipeline = state
            sanitized = body
        case .failed(let message):
            return .error(message)
        }

        let maxDim = Double(maximumMetalTextureDimension)
        let scaledW = min(max((width * metalRenderScale).rounded(), 16.0), maxDim)
        let scaledH = min(max((height * metalRenderScale).rounded(), 16.0), maxDim)
        let pixelW = Int(scaledW)
        let pixelH = Int(scaledH)

        var padded: [Float] = [0, 0, 0, 0, 0, 0, 0, 0]
        for idx in 0..<min(parameters.count, maximumMetalShaderParameters) {
            padded[idx] = finiteFloat(parameters[idx])
        }

        var uniforms = MetalUniformBuffer(
            header: SIMD4<Float>(
                max(finiteFloat(width), 1),
                max(finiteFloat(height), 1),
                finiteFloat(touchX),
                finiteFloat(touchY)
            ),
            meta: SIMD4<Float>(finiteFloat(time), 0, 0, 0),
            params0: SIMD4<Float>(padded[0], padded[1], padded[2], padded[3]),
            params1: SIMD4<Float>(padded[4], padded[5], padded[6], padded[7])
        )

        let frameKey = FrameCacheKey(sanitizedBody: sanitized, pixelW: pixelW, pixelH: pixelH, uniforms: uniforms)
        if let cachedImage = cachedFrame(for: frameKey) {
            return .image(cachedImage)
        }

        guard let target = ensureTexture(device: device, width: pixelW, height: pixelH) else {
            return .error("Could not allocate Metal render target.")
        }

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

#if os(macOS)
        if target.storageMode == .managed, let blit = commandBuffer.makeBlitCommandEncoder() {
            blit.synchronize(resource: target)
            blit.endEncoding()
        }
#endif

        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()

        if let error = commandBuffer.error {
            return .error("Metal execution failed: \(error.localizedDescription)")
        }
        guard commandBuffer.status == .completed else {
            return .error("Metal command buffer did not complete.")
        }

        let bytesPerRow = pixelW * 4
        let totalBytes = bytesPerRow * pixelH
        var data = Data(count: totalBytes)
        data.withUnsafeMutableBytes { rawBuffer in
            guard let baseAddress = rawBuffer.baseAddress else { return }
            target.getBytes(
                baseAddress,
                bytesPerRow: bytesPerRow,
                from: MTLRegionMake2D(0, 0, pixelW, pixelH),
                mipmapLevel: 0
            )
        }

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

        storeFrame(cgImage, for: frameKey)
        return .image(cgImage)
    }

    private func finiteFloat(_ value: Double) -> Float {
        guard value.isFinite else { return 0 }
        let narrowed = Float(value)
        return narrowed.isFinite ? narrowed : 0
    }

    private func cachedFrame(for key: FrameCacheKey) -> CGImage? {
        guard let image = frameCache[key] else { return nil }
        if let idx = frameOrder.firstIndex(of: key) {
            frameOrder.remove(at: idx)
            frameOrder.append(key)
        }
        return image
    }

    private func storeFrame(_ image: CGImage, for key: FrameCacheKey) {
        if let idx = frameOrder.firstIndex(of: key) {
            frameOrder.remove(at: idx)
        } else if frameCache.count >= maximumCachedFrames, let oldest = frameOrder.first {
            frameOrder.removeFirst()
            frameCache.removeValue(forKey: oldest)
        }
        frameCache[key] = image
        frameOrder.append(key)
    }

    private func ensureTexture(device: any MTLDevice, width: Int, height: Int) -> (any MTLTexture)? {
        let key = TextureSizeKey(width: width, height: height)
        if let existing = texturePool[key] {
            if let idx = textureOrder.firstIndex(of: key) {
                textureOrder.remove(at: idx)
                textureOrder.append(key)
            }
            return existing
        }
        let desc = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .bgra8Unorm,
            width: width,
            height: height,
            mipmapped: false
        )
        desc.usage = [.renderTarget]
#if os(macOS)
        desc.storageMode = device.hasUnifiedMemory ? .shared : .managed
#else
        desc.storageMode = .shared
#endif
        guard let created = device.makeTexture(descriptor: desc) else { return nil }
        if texturePool.count >= maximumPooledTextures, let oldest = textureOrder.first {
            textureOrder.removeFirst()
            texturePool.removeValue(forKey: oldest)
        }
        texturePool[key] = created
        textureOrder.append(key)
        return created
    }

    private func pipelineFor(fragment: String, device: any MTLDevice) -> PipelineLookup {
        guard fragment.utf8.count <= maximumMetalShaderSourceBytes else {
            return .failed("Shader rejected: Metal shader fragment exceeds \(maximumMetalShaderSourceBytes) bytes (keep the shader fragment compact)")
        }

        let sanitized: String
        switch MetalShaderValidator.validate(fragment) {
        case .failure(let error):
            let suffix = error.alternative.map { " (\($0))" } ?? ""
            return .failed("Shader rejected: \(error.item)\(suffix)")
        case .success(let body):
            sanitized = body
        }

        if let cached = pipelineCache[sanitized] {
            if let idx = pipelineOrder.firstIndex(of: sanitized) {
                pipelineOrder.remove(at: idx)
                pipelineOrder.append(sanitized)
            }
            return .ready(cached, sanitized: sanitized)
        }

        if let cachedError = failedCompileCache[sanitized] {
            if let idx = failedCompileOrder.firstIndex(of: sanitized) {
                failedCompileOrder.remove(at: idx)
                failedCompileOrder.append(sanitized)
            }
            return .failed(cachedError)
        }

        switch compilePipeline(sanitizedBody: sanitized, device: device) {
        case .ready(let state, _):
            if pipelineCache.count >= maximumCachedPipelines, let oldest = pipelineOrder.first {
                pipelineOrder.removeFirst()
                pipelineCache.removeValue(forKey: oldest)
            }
            pipelineCache[sanitized] = state
            pipelineOrder.append(sanitized)
            return .ready(state, sanitized: sanitized)
        case .failed(let message):
            if failedCompileCache.count >= maximumFailedCompileCache, let oldest = failedCompileOrder.first {
                failedCompileOrder.removeFirst()
                failedCompileCache.removeValue(forKey: oldest)
            }
            failedCompileCache[sanitized] = message
            failedCompileOrder.append(sanitized)
            return .failed(message)
        }
    }

    private func compilePipeline(sanitizedBody: String, device: any MTLDevice) -> PipelineLookup {
        let source = wrapMSL(body: sanitizedBody)
        let options = MTLCompileOptions()
        options.mathMode = .safe
        let library: any MTLLibrary
        do {
            library = try device.makeLibrary(source: source, options: options)
        } catch {
            return .failed("Metal compile error: \(error.localizedDescription)")
        }
        guard let vertexFunction = library.makeFunction(name: "paperplane_fullscreen_vertex"),
              let fragmentFunction = library.makeFunction(name: "paperplane_fullscreen_fragment") else {
            return .failed("Metal shader entry functions could not be loaded.")
        }
        let desc = MTLRenderPipelineDescriptor()
        desc.vertexFunction = vertexFunction
        desc.fragmentFunction = fragmentFunction
        desc.colorAttachments[0].pixelFormat = .bgra8Unorm
        do {
            let state = try device.makeRenderPipelineState(descriptor: desc)
            return .ready(state, sanitized: sanitizedBody)
        } catch {
            return .failed("Metal pipeline error: \(error.localizedDescription)")
        }
    }

    private func wrapMSL(body: String) -> String {
        """
        #include <metal_stdlib>
        using namespace metal;

        struct PaperPlaneShaderUniforms {
            float4 header;
            float4 meta;
            float4 params0;
            float4 params1;
        };

        struct PaperPlaneVertexOut {
            float4 position [[position]];
            float2 uv;
        };

        vertex PaperPlaneVertexOut paperplane_fullscreen_vertex(uint vid [[vertex_id]]) {
            float2 pos[3] = { float2(-1.0, -1.0), float2(3.0, -1.0), float2(-1.0, 3.0) };
            float2 uvs[3] = { float2(0.0, 1.0), float2(2.0, 1.0), float2(0.0, -1.0) };
            PaperPlaneVertexOut out;
            out.position = float4(pos[vid], 0.0, 1.0);
            out.uv = uvs[vid];
            return out;
        }

        inline float4 paperplane_user_shade(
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

        fragment float4 paperplane_fullscreen_fragment(
            PaperPlaneVertexOut in [[stage_in]],
            constant PaperPlaneShaderUniforms &u [[buffer(0)]]
        ) {
            float2 safeSize = max(u.header.xy, float2(1.0, 1.0));
            float2 uv = clamp(in.uv, 0.0, 1.0);
            float2 fragCoord = uv * safeSize;
            float2 touch = u.header.zw;
            float2 touchUV = clamp(touch / safeSize, 0.0, 1.0);
            float4 col = paperplane_user_shade(
                uv, fragCoord, safeSize, touch, touchUV, u.meta.x,
                u.params0.x, u.params0.y, u.params0.z, u.params0.w,
                u.params1.x, u.params1.y, u.params1.z, u.params1.w
            );
            float4 finiteCol = select(float4(0.0, 0.0, 0.0, 1.0), col, isfinite(col));
            float4 c = clamp(finiteCol, 0.0, 1.0);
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
            if geo.size.width.isFinite && geo.size.height.isFinite && geo.size.width > 0 && geo.size.height > 0 {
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
                        Label { systemTitle("Metal Shader Error") } icon: { Image(systemName: "exclamationmark.triangle.fill") }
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
                    .clipped()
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
