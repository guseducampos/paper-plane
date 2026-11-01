enum Light {
    case red
    case yellow
    case green

    var next: Light {
        switch self {
        case .red: return .green
        case .green: return .yellow
        case .yellow: return .red
        }
    }

    var duration: Int {
        switch self {
        case .red:
            return 30
        case .yellow:
            return 5
        case .green:
            return 25
        }
    }

    var label: String {
        switch self {
        case .red: return "red"
        case .yellow: return "yellow"
        case .green: return "green"
        }
    }

    mutating func advance() {
        self = self.next
    }

    func total(cycles: Int) -> Int {
        var light = self
        var sum = 0
        var i = 0
        while i < cycles {
            sum += light.duration
            light.advance()
            i += 1
        }
        return sum
    }
}
var light = Light.red
var line = ""
for _ in 0..<6 {
    line += light.label + " "
    light.advance()
}
print(line)
print(Light.red.total(cycles: 3), Light.yellow.total(cycles: 3), Light.green.total(cycles: 4))
print(light.label, light.next.label, light.next.next.duration)
