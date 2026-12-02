import SwiftUI

struct ContentView: View {
    @State private var amount = 1

    var body: some View {
        VStack {
            TextField("Amount", value: Binding(get: { amount }, set: { amount = $0 }), format: .number)
                .frame(width: 200)
            Text("Amount \(amount)")
        }
        .padding()
        .onChange(of: amount) { old, new in
            print("amount \(old) to \(new)")
        }
    }
}
