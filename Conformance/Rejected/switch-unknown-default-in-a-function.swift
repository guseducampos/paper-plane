enum Mode { case a, b }

func describe(_ mode: Mode) -> String {
    switch mode {
    case .a: return "a"
    case .b: return "b"
    @unknown default: return "other"
    }
}

print(describe(.a))
