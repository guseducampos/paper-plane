import SwiftUI

struct Leaf: View {
    @Binding var showing: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button("Dismiss leaf and read") {
            dismiss()
            print("after dismiss showing \(showing)")
        }
        .onAppear { print("appear leaf") }
        .onDisappear { print("disappear leaf") }
    }
}

struct NumberScreen: View {
    let number: Int
    @State private var showing = false

    var body: some View {
        Button("Show leaf") { showing = true }
            .navigationDestination(isPresented: $showing) {
                Leaf(showing: $showing)
            }
            .onChange(of: showing) { print("number \(number) showing \(showing)") }
            .onAppear { print("appear number \(number)") }
            .onDisappear { print("disappear number \(number)") }
    }
}

struct ContentView: View {
    var body: some View {
        NavigationStack {
            NavigationLink("Seven", value: 7)
                .navigationDestination(for: Int.self) { number in
                    NumberScreen(number: number)
                }
        }
        .frame(width: 320, height: 200)
    }
}
