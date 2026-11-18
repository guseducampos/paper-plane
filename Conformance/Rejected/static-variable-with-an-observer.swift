struct Settings {
    static var x = 0 {
        didSet {
            print("set", x)
        }
    }
}

Settings.x = 2
print(Settings.x)
