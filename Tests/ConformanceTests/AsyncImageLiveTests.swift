import AppKit
import CoreGraphics
import Engine
import EngineHarness
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

private final class ImageTransport: NetworkTransport, @unchecked Sendable {
    private struct Done: NetworkCancellable {
        func cancel() {}
    }

    private let lock = NSLock()
    private let body: Data
    private var requested: [String] = []

    init(body: Data) {
        self.body = body
    }

    var urls: [String] { lock.withLock { requested } }

    func send(
        _ request: NetworkRequest,
        limits: NetworkLimits,
        allowsRedirect: @escaping @Sendable (URL) -> Bool,
        completion: @escaping @Sendable (NetworkResponse) -> Void
    ) -> any NetworkCancellable {
        lock.withLock { requested.append(request.url.absoluteString) }
        let body = body
        let url = request.url
        DispatchQueue.global().async { completion(.success(status: 200, body: body, url: url)) }
        return Done()
    }

    func invalidate() {}
}

private func redPNG(side: Int) -> Data {
    let context = CGContext(
        data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )
    context?.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1))
    context?.fill(CGRect(x: 0, y: 0, width: side, height: side))
    let data = NSMutableData()
    guard let image = context?.makeImage(),
          let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else { return Data() }
    CGImageDestinationAddImage(destination, image, nil)
    CGImageDestinationFinalize(destination)
    return data as Data
}

private let asyncImageProgram = """
import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 0) {
            AsyncImage(url: URL(string: "https://images.example.com/red.png")) { image in
                image.resizable()
            } placeholder: {
                Color.blue
            }
            .frame(width: 60, height: 60)
            AsyncImage(url: URL(string: "https://elsewhere.example.com/red.png")) { image in
                image.resizable()
            } placeholder: {
                Color.blue
            }
            .frame(width: 60, height: 60)
        }
    }
}
"""

private func pixel(_ data: Data?, x: Int, y: Int) -> (red: Int, green: Int, blue: Int)? {
    guard let data, let bitmap = NSBitmapImageRep(data: data), let color = bitmap.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) else { return nil }
    return (Int(color.redComponent * 255), Int(color.greenComponent * 255), Int(color.blueComponent * 255))
}

@MainActor
func checkAsyncImageLoadsThroughTheProgramsPolicy() async throws {
    let transport = ImageTransport(body: redPNG(side: 8))
    let access = NetworkAccess(policy: NetworkPolicy(allowedHosts: ["images.example.com"]), transport: transport)
    guard case .compiled(let compiled) = compileProgram(source: asyncImageProgram), let live = LiveProgram(compiled, network: access) else {
        Issue.record("engine did not draw the program")
        return
    }
    #expect(await live.waitUntilIdle())
    let deadline = ContinuousClock.now + .seconds(10)
    var top = pixel(live.image(), x: 30, y: 30)
    while (top?.red ?? 0) < 200, ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(20))
        top = pixel(live.image(), x: 30, y: 30)
    }
    let scale = Int((NSBitmapImageRep(data: live.image() ?? Data())?.pixelsHigh ?? 120) / 120)
    let topPixel = pixel(live.image(), x: 30 * scale, y: 30 * scale)
    let bottomPixel = pixel(live.image(), x: 30 * scale, y: 90 * scale)
    #expect((topPixel?.red ?? 0) > 200 && (topPixel?.blue ?? 255) < 60, "the allowed image did not draw: \(String(describing: topPixel))")
    #expect((bottomPixel?.blue ?? 0) > 200 && (bottomPixel?.red ?? 255) < 120, "the refused image did not keep its placeholder: \(String(describing: bottomPixel))")
    #expect(transport.urls == ["https://images.example.com/red.png"])
    #expect(live.session.networkRefusals.map(\.url) == ["https://elsewhere.example.com/red.png"])
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}
