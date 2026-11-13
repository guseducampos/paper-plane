import SwiftUI

struct ContentView: View {
    @State private var on = true

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            VStack {
                Text("Group style")
                Text("Second")
            }
            .foregroundStyle(Color.red.opacity(0.6))
            VStack {
                Text("Group color")
            }
            .foregroundColor(Color(red: 0.1, green: 0.5, blue: 0.3))
            Toggle("Implicit init tint", isOn: $on).tint(.init(red: 0.8, green: 0.2, blue: 0.6))
            Text("Color of opacity").foregroundStyle(Color(.red.opacity(0.5)))
            VStack {
                Text("Group font")
            }
            .font(.system(size: 13, weight: .black, design: .serif))
        }
        .padding()
    }
}
