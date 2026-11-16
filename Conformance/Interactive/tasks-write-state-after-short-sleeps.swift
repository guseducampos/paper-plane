import SwiftUI

struct ContentView: View {
    @State private var count = 0
    @State private var status = "waiting"
    @State private var log: [String] = []

    var body: some View {
        VStack(alignment: .leading) {
            Text("Count: \(count)")
            Text("Status: \(status)")
            Button("Add after a sleep") {
                log.append("pressed")
                Task {
                    try? await Task.sleep(for: .milliseconds(3))
                    count += 1
                    log.append("added \(count)")
                    print("added", count)
                }
            }
            Button("Load") {
                Task { await load() }
            }
            ForEach(log, id: \.self) { entry in
                Text(entry)
            }
        }
        .padding()
        .task {
            try? await Task.sleep(for: .milliseconds(2))
            status = "ready"
            print("ready")
        }
    }

    func load() async {
        status = "loading"
        try? await Task.sleep(for: .milliseconds(4))
        status = "loaded \(count)"
        print("loaded")
    }
}
