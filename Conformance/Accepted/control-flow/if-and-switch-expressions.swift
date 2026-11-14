enum Mood {
    case calm, busy, alert

    var symbol: String {
        switch self {
        case .calm: "leaf"
        case .busy: "clock"
        case .alert: "bell"
        }
    }

    var weight: Int {
        if self == .alert { 3 } else if self == .busy { 2 } else { 1 }
    }

    var label: String {
        switch self {
        case .calm: return "Calm"
        case .busy, .alert: return "Active"
        }
    }
}

func grade(_ score: Int) -> String {
    let letter = switch score {
    case 90...100: "A"
    case 80..<90: "B"
    default: "C"
    }
    return letter
}

func describe(_ value: Int?) -> String {
    return if let value { "value \(value)" } else { "none" }
}

func traced(_ text: String) -> String {
    print("evaluating \(text)")
    return text
}

var status = "start"
status = if grade(95) == "A" { traced("top") } else { traced("rest") }
let ratio: Double = switch status {
case "top": 1
default: 0.5
}

print(Mood.busy.symbol, Mood.alert.weight, Mood.calm.weight, Mood.alert.label)
print(grade(95), grade(85), grade(10))
print(describe(4), describe(nil))
print(status, ratio)
