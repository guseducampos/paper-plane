import SwiftUI

struct Counter {
    var value = 0

    mutating func add(_ amount: () -> Int) {
        value += amount()
    }
}

@MainActor @Observable final class Settings {
    var name = "Ana"
    var counter = Counter()
}

struct ContentView: View {
    @State private var settings = Settings()

    var body: some View {
        Button("Add \(settings.counter.value)") {
            settings.counter.add { $settings.name.wrappedValue.count }
            print("value", settings.counter.value)
        }
    }
}
