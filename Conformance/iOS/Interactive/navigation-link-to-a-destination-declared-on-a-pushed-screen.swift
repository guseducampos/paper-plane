import SwiftUI

struct SecondScreen: View {
    var body: some View {
        NavigationLink("Word", value: "word")
            .onAppear { print("appear second") }
    }
}

struct FirstScreen: View {
    var body: some View {
        VStack(spacing: 6) {
            Text("First screen")
            NavigationLink("Second", value: 2)
        }
        .navigationDestination(for: String.self) { word in
            Text("Word \(word)").onAppear { print("appear \(word)") }
        }
    }
}

struct ContentView: View {
    var body: some View {
        NavigationStack {
            NavigationLink("First", value: 1)
                .navigationDestination(for: Int.self) { number in
                    if number == 1 { FirstScreen() } else { SecondScreen() }
                }
        }
        .frame(width: 320, height: 200)
    }
}
