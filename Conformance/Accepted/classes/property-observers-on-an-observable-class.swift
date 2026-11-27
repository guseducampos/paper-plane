import SwiftUI

@Observable
final class Settings {
    var volume = 5 {
        didSet {
            print("volume", oldValue, volume)
            if volume > 10 { volume = 10 }
            label = "Volume \(volume)"
        }
    }
    var label = "Volume 5"
    var history: [Int] = [] {
        willSet { print("history willSet", newValue) }
    }
}

let settings = Settings()
settings.volume = 7
settings.volume = 30
settings.history.append(settings.volume)
print(settings.volume, settings.label, settings.history)
