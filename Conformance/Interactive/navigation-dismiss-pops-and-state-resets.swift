import SwiftUI

struct Deeper: View {
    @Environment(\.dismiss) var dismiss
    @State private var count = 0

    var body: some View {
        VStack(spacing: 6) {
            Text("Deeper \(count)")
            Button("Add") { count += 1 }
            Button("Close") {
                print("close deeper at \(count)")
                dismiss()
            }
        }
        .padding()
        .onAppear { print("appear deeper") }
        .onDisappear { print("disappear deeper") }
    }
}

struct Detail: View {
    let name: String
    @Environment(\.dismiss) private var dismiss
    @State private var taps = 0

    var body: some View {
        VStack(spacing: 6) {
            Text("\(name) taps \(taps)")
            Button("Tap") {
                taps += 1
                print("tap \(taps)")
            }
            Button("Done") {
                print("done \(name)")
                dismiss()
            }
            NavigationLink("Deeper") { Deeper() }
        }
        .padding()
        .navigationTitle(name)
        .onAppear { print("appear \(name)") }
        .onDisappear { print("disappear \(name)") }
    }
}

struct ContentView: View {
    @State private var visits = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                Text("Visits \(visits)")
                Button("Visit") { visits += 1 }
                NavigationLink("Open") { Detail(name: "A") }
            }
            .padding()
            .onAppear { print("root appear") }
        }
    }
}
