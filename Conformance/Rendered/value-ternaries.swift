import SwiftUI

struct ContentView: View {
    let urgent = true
    let quiet = false
    let count = 3

    var body: some View {
        VStack(alignment: .leading) {
            Text("Urgent").foregroundStyle(urgent ? .red : .blue)
            Text("Quiet").foregroundStyle(quiet ? .red : .blue)
            Text("Count").foregroundStyle(count > 2 ? .green : .orange)
            Text("Nested").foregroundStyle(quiet ? .red : count == 3 ? .purple : .gray)
            Text("Parenthesized").foregroundStyle(urgent ? (quiet ? .red : .mint) : .blue)
            Text("Qualified").foregroundStyle(urgent ? Color.pink : Color.teal)
            VStack(alignment: .leading) {
                Text("Hierarchical").foregroundStyle(quiet ? .primary : .secondary)
                Text("Mixed means colors").foregroundStyle(quiet ? .red : .secondary)
                Text("Mixed nested").foregroundStyle(urgent ? .orange : quiet ? .blue : .secondary)
                Text("Mixed nested taken").foregroundStyle(quiet ? .orange : quiet ? .blue : .secondary)
            }
            .foregroundStyle(.red)
            Text("Font").font(urgent ? .title : .body)
            Text("Padded")
                .padding(quiet ? .horizontal : .vertical, 12)
                .background(urgent ? Color.yellow : Color.clear)
        }
        .padding()
    }
}
