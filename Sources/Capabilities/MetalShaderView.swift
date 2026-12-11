import Foundation
#if canImport(SwiftUI)
import SwiftUI

public struct MetalShaderView: View {
    public let fragment: String
    public let time: Double
    public let touch: CGPoint
    public let parameters: [Double]

    public init(
        fragment: String,
        time: Double = 0,
        touch: CGPoint = .zero,
        parameters: [Double] = []
    ) {
        self.fragment = fragment
        self.time = time
        self.touch = touch
        self.parameters = parameters
    }

    public var body: some View {
        Rectangle().fill(Color.black)
    }
}
#endif
