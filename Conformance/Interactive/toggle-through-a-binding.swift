import SwiftUI

struct Setting: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(title, isOn: $isOn)
    }
}

struct ContentView: View {
    @State private var wifi = true
    @State private var bluetooth = false

    var body: some View {
        VStack {
            Setting(title: "Wi-Fi", isOn: $wifi)
            Setting(title: "Bluetooth", isOn: $bluetooth)
            if wifi {
                Text("Wi-Fi on")
            }
            if bluetooth {
                Text("Bluetooth on")
            }
        }
    }
}
