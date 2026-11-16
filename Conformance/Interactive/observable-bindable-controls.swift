import SwiftUI

@Observable
final class Settings {
    var name = "Ana"
    var notify = false
    var volume = 3
}

struct Editor: View {
    @Bindable var settings: Settings

    var body: some View {
        VStack {
            TextField("Name", text: $settings.name)
            Toggle("Notify", isOn: $settings.notify)
            Stepper("Volume \(settings.volume)", value: $settings.volume)
        }
    }
}

struct Summary: View {
    let settings: Settings

    var body: some View {
        Text("\(settings.name) \(settings.notify ? "on" : "off") \(settings.volume)")
    }
}

struct ContentView: View {
    @State private var settings = Settings()

    var body: some View {
        VStack {
            Editor(settings: settings)
            Summary(settings: settings)
        }
        .frame(width: 260)
    }
}
