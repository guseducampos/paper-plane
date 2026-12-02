import SwiftUI

struct ContentView: View {
    @State private var amount = 1
    @State private var isEditing = true

    var body: some View {
        VStack {
            if isEditing {
                TextField("Amount", value: $amount, format: .number)
                    .frame(width: 200)
                    .onDisappear { print("field gone with \(amount)") }
            }
            Button(isEditing ? "Done" : "Edit") {
                print("button sees \(amount)")
                isEditing.toggle()
            }
            Text("Amount \(amount)")
        }
        .padding()
        .onChange(of: amount) { old, new in
            print("amount \(old) to \(new)")
        }
    }
}
