import SwiftUI

struct ContentView: View {
    @State private var percent = 40
    @State private var title = "draft"
    @State private var item: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Slider(value: Binding(get: { Double(percent) / 100 }, set: { percent = Int($0 * 100) }))
            Stepper("Percent \(percent)", value: Binding(get: { percent }, set: { percent = $0 }), in: 0...100, step: 5)
            Toggle("Half or more", isOn: Binding(get: { percent >= 50 }, set: { percent = $0 ? 50 : 0 }))
            TextField("Title", text: Binding(get: { title.uppercased() }, set: { title = $0.lowercased() }))
            Text("Item \(item ?? "none")")
                .sheet(isPresented: Binding(get: { item != nil }, set: { if !$0 { item = nil } })) {
                    Text("Sheet")
                }
        }
        .padding()
        .frame(width: 280)
    }
}
