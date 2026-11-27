import SwiftUI

struct ContentView: View {
    @State private var sheet = false

    var body: some View {
        VStack {
            Button("Present then dismiss") {
                withAnimation(.linear(duration: 0.2)) { sheet = true }
                sheet = false
            }
        }
        .padding()
        .sheet(isPresented: $sheet) {
            Text("Sheet").onAppear { print("sheet appeared") }
        }
    }
}
