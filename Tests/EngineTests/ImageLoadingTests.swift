import CoreGraphics
import Engine
import EngineVM
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

private func pngData(width: Int, height: Int, bitsPerComponent: Int = 8, space: CGColorSpace = CGColorSpaceCreateDeviceRGB()) -> Data {
    let context = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: bitsPerComponent, bytesPerRow: 0,
        space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )
    context?.setFillColor(CGColor(red: 0.9, green: 0.2, blue: 0.1, alpha: 1))
    context?.fill(CGRect(x: 0, y: 0, width: width, height: height))
    let data = NSMutableData()
    guard let image = context?.makeImage(),
          let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else { return Data() }
    CGImageDestinationAddImage(destination, image, nil)
    CGImageDestinationFinalize(destination)
    return data as Data
}

private let imageProgram = """
struct ContentView: View {
    var body: some View {
        Text("images")
    }
}
"""

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized, .timeLimit(.minutes(1)))
struct ImageLoadingTests {
    private func session(serving reply: @escaping @Sendable (LoopbackRequest) -> LoopbackReply) throws -> (ProgramSession, LoopbackServer) {
        let server = try #require(LoopbackServer(reply: reply))
        let policy = NetworkPolicy(allowedHosts: [], httpLoopbackOrigins: [LoopbackOrigin(host: "127.0.0.1", port: server.port)].compactMap { $0 })
        let harness = try #require(NetworkHarness(imageProgram, policy: policy, transport: nil))
        return (harness.session, server)
    }

    @Test func anImageFromTheServerIsDecodedOffTheMainThreadAtItsPixelSize() async throws {
        let png = pngData(width: 40, height: 24)
        let (session, server) = try session { _ in .respond(status: 200, headers: [("Content-Type", "image/png")], body: png) }
        defer { server.stop() }
        let loaded = await session.loadImage("\(server.base)/avatar.png")
        #expect(loaded?.image.width == 40)
        #expect(loaded?.image.height == 24)
        #expect(server.requests.map(\.path) == ["/avatar.png"])
        #expect(session.networkRefusals.isEmpty)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test(arguments: [(5000, 10), (10, 5000), (4096, 4097)])
    func anImageBeyondThePixelCapIsNotDecoded(width: Int, height: Int) async throws {
        let png = pngData(width: width, height: height)
        let (session, server) = try session { _ in .respond(status: 200, headers: [], body: png) }
        defer { server.stop() }
        #expect(await session.loadImage("\(server.base)/huge.png") == nil)
        _ = session.close()
    }

    @Test func bytesThatAreNotAnImageAndErrorStatusesLoadNothing() async throws {
        let png = pngData(width: 4, height: 4)
        let (session, server) = try session { request in
            request.path == "/text" ? .respond(status: 200, headers: [], body: Data("not an image".utf8)) : .respond(status: 404, headers: [], body: png)
        }
        defer { server.stop() }
        #expect(await session.loadImage("\(server.base)/text") == nil)
        #expect(await session.loadImage("\(server.base)/missing.png") == nil)
        _ = session.close()
    }

    @Test func aHostOutsideThePolicyIsRefusedWithoutARequest() async throws {
        let (session, server) = try session { _ in .respond(status: 200, headers: [], body: pngData(width: 4, height: 4)) }
        defer { server.stop() }
        #expect(await session.loadImage("https://images.example.com/a.png") == nil)
        #expect(await session.loadImage("http://127.0.0.1:1/a.png") == nil)
        #expect(session.networkRefusals.map(\.url) == ["https://images.example.com/a.png", "http://127.0.0.1:1/a.png"])
        #expect(server.requests.isEmpty)
        _ = session.close()
    }

    @Test func aRedirectOutsideThePolicyIsRefusedAndRecorded() async throws {
        let (session, server) = try session { _ in .respond(status: 302, headers: [("Location", "https://elsewhere.example.com/a.png")], body: Data()) }
        defer { server.stop() }
        #expect(await session.loadImage("\(server.base)/moved.png") == nil)
        #expect(session.networkRefusals.map(\.url) == ["https://elsewhere.example.com/a.png"])
        _ = session.close()
    }

    @Test func imageLoadsCountTowardTheRequestsPerMinute() async throws {
        let png = pngData(width: 2, height: 2)
        let server = try #require(LoopbackServer { _ in .respond(status: 200, headers: [], body: png) })
        defer { server.stop() }
        var limits = NetworkLimits()
        limits.maximumRequestsPerMinute = 3
        let policy = NetworkPolicy(allowedHosts: [], limits: limits, httpLoopbackOrigins: [LoopbackOrigin(host: "127.0.0.1", port: server.port)].compactMap { $0 })
        let harness = try #require(NetworkHarness(imageProgram, policy: policy, transport: nil))
        var loaded = 0
        for index in 0..<5 where await harness.session.loadImage("\(server.base)/\(index).png") != nil {
            loaded += 1
        }
        #expect(loaded == 3)
        #expect(harness.session.networkRefusals.count == 2)
        _ = harness.session.close()
    }

    @Test func decodedImagesShareAMemoryBudgetThatReleasedImagesReturnTo() async throws {
        let png = pngData(width: 400, height: 400)
        let server = try #require(LoopbackServer { _ in .respond(status: 200, headers: [], body: png) })
        defer { server.stop() }
        var limits = NetworkLimits()
        limits.maximumDecodedImageBytes = 1_000_000
        let policy = NetworkPolicy(allowedHosts: [], limits: limits, httpLoopbackOrigins: [LoopbackOrigin(host: "127.0.0.1", port: server.port)].compactMap { $0 })
        let harness = try #require(NetworkHarness(imageProgram, policy: policy, transport: nil))
        var first = await harness.session.loadImage("\(server.base)/1.png")
        #expect(first != nil)
        #expect(await harness.session.loadImage("\(server.base)/2.png") == nil)
        first = nil
        #expect(await harness.session.loadImage("\(server.base)/3.png") != nil)
        _ = harness.session.close()
    }
}
}

@Test(arguments: [8, 16])
func aDecodedImageIsChargedAtLeastWhatItHolds(bitsPerComponent: Int) throws {
    let space = CGColorSpace(name: CGColorSpace.displayP3) ?? CGColorSpaceCreateDeviceRGB()
    let png = pngData(width: 300, height: 200, bitsPerComponent: bitsPerComponent, space: space)
    try #require(!png.isEmpty)
    let budget = DecodedImageBudget(limit: 10_000_000)
    let loaded = try #require(decodedProgramImage(png, budget: budget))
    let held = loaded.image.bitsPerPixel / 8 * loaded.image.width * loaded.image.height
    #expect(loaded.image.bitsPerComponent == bitsPerComponent || bitsPerComponent == 8, "decoded at \(loaded.image.bitsPerComponent) bits")
    #expect(budget.usedBytes >= held, "charged \(budget.usedBytes), holds \(held) at \(loaded.image.bitsPerPixel) bits per pixel")
}

@Test(arguments: [(1, 4096), (3, 2000), (4096, 1), (8, 8), (60, 60)])
func aDecodedImageIsChargedForItsPaddedRows(width: Int, height: Int) throws {
    let png = pngData(width: width, height: height)
    try #require(!png.isEmpty)
    let budget = DecodedImageBudget(limit: 100_000_000)
    let loaded = try #require(decodedProgramImage(png, budget: budget), "\(String(describing: decodedProgramImage(png)?.image.bytesPerRow))")
    let held = loaded.image.bytesPerRow * loaded.image.height
    #expect(budget.usedBytes >= held, "charged \(budget.usedBytes), holds \(held) in rows of \(loaded.image.bytesPerRow) bytes")
}
