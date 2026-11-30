public indirect enum CapturedShape: Sendable, Equatable {
    case word
    case real
    case text
    case object
    case array(element: CapturedShape, stride: DescribedStride)
    case arrayOfLiveValues(element: CapturedShape, stride: DescribedStride)
    case unordered(element: CapturedShape, stride: DescribedStride)
    case optional(CapturedShape)
    case structure([CapturedPart])
    case enumeration([[CapturedPart]])
    case box(CapturedShape, stride: DescribedStride)
    case closure
    case unknown
}

public struct CapturedPart: Sendable, Equatable {
    public let offset: DescribedStride
    public let shape: CapturedShape

    public init(offset: DescribedStride, shape: CapturedShape) {
        self.offset = offset
        self.shape = shape
    }
}

public struct RowCaptureComparison: Sendable, Equatable {
    public let parts: [CapturedPart]

    public init(parts: [CapturedPart]) {
        self.parts = parts
    }
}

public let maximumComparedCaptureValues = 4_096
public let maximumComparedCaptureDepth = 64
public let maximumComparedCaptureTextBytes = 1 << 20
