struct Kind {
    let label = "global kind"
}

struct Weather {
    struct Current {
        let temperature: Double
        let kind: Kind
    }

    struct Hourly {
        let temperatures: [Double]

        var peak: Double { temperatures.max() ?? 0 }
    }

    enum Kind: String, CaseIterable {
        case sunny, rainy

        var symbol: String { self == .sunny ? "sun" : "cloud" }
    }

    let current: Current
    let hourly: Hourly

    static let sample = Weather(current: Current(temperature: 21.5, kind: .sunny), hourly: Hourly(temperatures: [18, 22, 20]))

    func summary() -> String {
        let kind: Kind = current.kind
        return "\(current.temperature) \(kind.rawValue) \(kind.symbol) peak \(hourly.peak)"
    }

    static func make(_ kind: Kind) -> Weather {
        Weather(current: Current(temperature: 10, kind: kind), hourly: Hourly(temperatures: []))
    }
}

struct Outer {
    struct Middle {
        struct Inner {
            var value: Int
            func doubled() -> Middle.Inner { Inner(value: value * 2) }
        }

        var inner: Inner
    }

    var middle = Middle(inner: Middle.Inner(value: 3))
}

enum Screen {
    case list
    case detail(Detail)

    struct Detail {
        let id: Int
        let mode: Mode
    }

    enum Mode {
        case read, edit
    }
}

let weather = Weather.sample
print(weather.summary())
print(Weather.make(.rainy).summary())
let current: Weather.Current = Weather.Current(temperature: 3, kind: Weather.Kind.rainy)
print(current.kind.rawValue, Weather.Kind.allCases.map { $0.symbol })
print(Kind().label)
var outer = Outer()
outer.middle.inner = outer.middle.inner.doubled()
print(outer.middle.inner.value)
let deep = Outer.Middle.Inner(value: 7).doubled()
print(deep.value)
let screens: [Screen] = [.list, .detail(Screen.Detail(id: 4, mode: .edit))]
for screen in screens {
    switch screen {
    case .list:
        print("list")
    case .detail(let detail):
        print("detail", detail.id, detail.mode == .edit)
    }
}
let modes: [Screen.Mode] = [.read, .edit]
print(modes.count)

extension Weather {
    func kindName() -> String {
        let kind: Kind = current.kind
        return kind.rawValue
    }
}

extension Weather.Hourly {
    var low: Double { temperatures.min() ?? 0 }

    static func flat(_ value: Double) -> Self {
        Self(temperatures: [value, value])
    }
}

print(weather.kindName(), weather.hourly.low, Weather.Hourly.flat(4).peak)
