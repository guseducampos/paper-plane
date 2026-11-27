import SwiftUI

@Observable
final class Settings {
    var volume = 5 {
        didSet { print("volume", oldValue, volume) }
    }
    var name: String
    var level: Int {
        didSet { print("level", oldValue, level) }
    }

    init() {
        volume = 3
        level = 1
        name = "x"
    }
}

let settings = Settings()
print(settings.volume, settings.level, settings.name)
settings.volume = 4
