import SwiftUI

struct Address {
    var city: String
    var zip: Int
}

struct Profile {
    var name: String
    var subscribed: Bool
    var address: Address
}

struct Settings {
    var count = 2
    var volume = 0.5
}

struct ContentView: View {
    @State private var profile = Profile(name: "Ada", subscribed: false, address: Address(city: "London", zip: 1))
    @State private var settings = Settings()

    var body: some View {
        VStack {
            Toggle("Subscribed", isOn: $profile.subscribed)
            TextField("Name", text: $profile.name)
            TextField("City", text: $profile.address.city)
            Stepper("Count", value: $settings.count, in: 0...10)
            Slider(value: $settings.volume)
            Text("\(profile.name) in \(profile.address.city) \(profile.subscribed ? "yes" : "no")")
            Text("\(settings.count) \(settings.volume)")
            Button("Bump") {
                settings.count += 1
                profile.address.zip += 1
            }
            Text("zip \(profile.address.zip)")
        }
        .frame(width: 260)
    }
}
