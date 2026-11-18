import EngineBytecode
import EngineVM
import SwiftUI

let pathAPI = -60

private struct PathReader {
    let numbers: [Double]
    var position = 0

    mutating func next() -> CGFloat {
        guard position < numbers.count else { return 0 }
        defer { position += 1 }
        return CGFloat(numbers[position])
    }

    mutating func point() -> CGPoint {
        let x = next()
        return CGPoint(x: x, y: next())
    }

    mutating func size() -> CGSize {
        let width = next()
        return CGSize(width: width, height: next())
    }

    mutating func rect() -> CGRect {
        let origin = point()
        return CGRect(origin: origin, size: size())
    }

    mutating func angle() -> Angle {
        let isRadians = next() != 0
        let value = Double(next())
        return isRadians ? .radians(value) : .degrees(value)
    }

    var hasMore: Bool { position < numbers.count }
}

@MainActor
func enginePath(_ node: ViewNode, _ tokens: RenderContext) -> Path {
    replayedPath(node.numbers(0))
}

func replayedPath(_ numbers: [Double]) -> Path {
    var reader = PathReader(numbers: numbers)
    var path = Path()
    while reader.hasMore {
        let command = Int(reader.next())
        switch command {
        case 0: path.move(to: reader.point())
        case 1: path.addLine(to: reader.point())
        case 2:
            let end = reader.point()
            path.addQuadCurve(to: end, control: reader.point())
        case 3:
            let end = reader.point()
            let first = reader.point()
            path.addCurve(to: end, control1: first, control2: reader.point())
        case 4:
            let center = reader.point()
            let radius = reader.next()
            let start = reader.angle()
            let end = reader.angle()
            path.addArc(center: center, radius: radius, startAngle: start, endAngle: end, clockwise: reader.next() != 0)
        case 5: path.addRect(reader.rect())
        case 6:
            let rect = reader.rect()
            path.addRoundedRect(in: rect, cornerSize: reader.size())
        case 7: path.addEllipse(in: reader.rect())
        case 8: path.closeSubpath()
        case 9: path = Path(reader.rect())
        case 10:
            let rect = reader.rect()
            path = Path(roundedRect: rect, cornerRadius: reader.next())
        case 11:
            let rect = reader.rect()
            path = Path(roundedRect: rect, cornerSize: reader.size())
        case 12: path = Path(ellipseIn: reader.rect())
        case 13:
            let count = Int(reader.next())
            path.addLines((0..<max(count, 0)).map { _ in reader.point() })
        default:
            return path
        }
    }
    return path
}
