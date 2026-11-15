let limit = 1
func describe() -> String { "global describe" }

struct Config {
    static let limit = 10
    static func describe() -> String { "config describe" }

    struct Rule {
        let name: String

        func check(_ value: Int) -> Bool {
            value <= limit
        }

        static func all() -> [Rule] {
            [Rule(name: describe())]
        }
    }

    enum Level: Int {
        case low = 1, high = 20

        var allowed: Bool { rawValue <= limit }
    }
}

print(Config.Rule(name: "r").check(5), Config.Rule(name: "r").check(11))
print(Config.Rule.all().map { $0.name })
print(Config.Level.low.allowed, Config.Level.high.allowed)
print(limit, describe())
