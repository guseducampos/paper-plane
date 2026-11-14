struct Settings {
    nonisolated(unsafe) static var level = 1 { didSet { print(level) } }
}
print(Settings.level)
