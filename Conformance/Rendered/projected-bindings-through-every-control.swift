import SwiftUI

struct Level {
    var name: String
    var amount: Double
    var steps: Int
    var enabled: Bool
}

struct Mixer {
    var master: Level
    var channels: [Level]
}

struct Notes: View {
    @Binding var note: String?
    @Binding var tags: [String]
    @Binding var level: Level

    var body: some View {
        VStack(alignment: .leading) {
            if let note {
                Text(note)
            } else {
                Text("no note")
            }
            TextField("First tag", text: $tags[0])
            Slider(value: $level.amount, in: 0...1)
            Stepper("Steps \(level.steps)", value: $level.steps, in: 0...20)
        }
    }
}

struct ContentView: View {
    @State private var mixer = Mixer(
        master: Level(name: "Master", amount: 0.8, steps: 3, enabled: true),
        channels: [Level(name: "Bass", amount: 0.2, steps: 1, enabled: false), Level(name: "Drums", amount: 0.6, steps: 5, enabled: true)]
    )
    @State private var note: String? = "hello"
    @State private var tags = ["live", "mix"]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle(mixer.master.name, isOn: $mixer.master.enabled)
            Slider(value: $mixer.master.amount)
            Stepper("Master \(mixer.master.steps)", value: $mixer.master.steps, in: 0...10)
            ForEach(mixer.channels.indices, id: \.self) { index in
                HStack {
                    TextField("Name", text: $mixer.channels[index].name)
                    Slider(value: $mixer.channels[index].amount, in: 0...1)
                    Stepper("\(mixer.channels[index].steps)", value: $mixer.channels[index].steps, step: 2)
                }
            }
            TextField("Tag", text: $tags[1], axis: .vertical)
            Notes(note: $note, tags: $tags, level: $mixer.channels[1])
        }
        .padding()
        .frame(width: 360)
    }
}
