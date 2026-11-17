import SwiftUI

struct ContentView: View {
    let names = ["Design", "App Dev", "Web Dev"]
    let colors: [Color] = [.yellow, .orange, .mint]

    var body: some View {
        List {
            ForEach(names.indices, id: \.self) { index in
                Text(names[index])
                    .listRowBackground(colors[index])
            }
            Text("Card")
                .listRowBackground(RoundedRectangle(cornerRadius: 8).fill(Color.blue.opacity(0.3)))
            Text("Plain")
        }
        .frame(width: 320, height: 260)
    }
}
