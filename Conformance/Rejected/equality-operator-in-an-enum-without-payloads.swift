enum Mode {
    case light, dark, system

    static func == (lhs: Mode, rhs: Mode) -> Bool {
        print("custom ==")
        return true
    }
}

print(Mode.light != .dark)
