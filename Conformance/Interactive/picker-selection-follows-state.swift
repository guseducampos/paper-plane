import SwiftUI

enum Speed: String, CaseIterable {
    case slow, normal, fast
}

struct ContentView: View {
    @State private var speed = Speed.normal
    @State private var level: Int? = nil
    @State private var name = "Ann"
    let noLevel: Int? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("Speed", selection: $speed) {
                ForEach(Speed.allCases, id: \.self) { speed in
                    Text(speed.rawValue).tag(speed)
                }
            }
            .pickerStyle(.segmented)
            Picker("Level", selection: $level) {
                Text("None").tag(noLevel)
                ForEach(1..<4) { value in
                    Text("Level \(value)").tag(value)
                }
            }
            .pickerStyle(.radioGroup)
            Picker("Name", selection: $name) {
                ForEach(["Ann", "Bea", "Cy"], id: \.self) { name in
                    Text(name)
                }
            }
            .pickerStyle(.menu)
            Button("Faster") {
                speed = .fast
                print("speed \(speed.rawValue)")
            }
            Button("Level two") { level = 2 }
            Button("Clear level") { level = nil }
            Button("Next name") { name = name == "Ann" ? "Bea" : "Zed" }
        }
        .onChange(of: speed) { print("speed changed") }
        .onChange(of: level) { print("level changed") }
        .padding()
        .frame(width: 360)
    }
}
