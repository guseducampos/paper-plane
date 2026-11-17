import SwiftUI

struct BoostButton: View {
    @Binding var boosts: Int

    var body: some View {
        Button("Boost \(boosts)") {
            boosts += 1
            print("boosted", boosts)
        }
        .buttonStyle(.borderless)
    }
}

struct ContentView: View {
    @State private var boosts = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                NavigationLink {
                    Text("Thread")
                } label: {
                    HStack {
                        Text("Post")
                        BoostButton(boosts: $boosts)
                    }
                }
                Text("Total \(boosts)")
            }
            .padding()
        }
    }
}
