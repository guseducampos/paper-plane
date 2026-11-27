import SwiftUI

@Observable
final class Settings {
    var volume = 5 {
        didSet { print("volume", oldValue, volume) }
    }

    init(volume: Int) {
        self.volume = volume
    }
}

print(Settings(volume: 3).volume)
