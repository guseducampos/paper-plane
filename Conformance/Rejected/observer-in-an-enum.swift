enum Mode {
    case on
    var level = 0 {
        didSet { print(level) }
    }
}
print(Mode.on)
