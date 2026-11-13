import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Quinary").foregroundStyle(.quinary)
            Text("Fill").padding(2).background(.fill)
            Text("Foreground").foregroundStyle(.foreground)
            Text("Link").foregroundStyle(.link)
            Text("Placeholder").foregroundStyle(.placeholder)
            Text("Selection").padding(2).background(.selection)
            Text("Window").padding(2).background(.windowBackground)
            HStack {
                Text("Bar").padding(4).background(.bar)
                Text("Thin").padding(4).background(.thinMaterial)
                Text("Thick").padding(4).background(.thickMaterial)
                Text("Ultra").padding(4).background(.ultraThickMaterial)
            }
            .padding(6)
            .background(Color.green)
        }
        .padding()
    }
}
