import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Primary").foregroundStyle(.primary)
            Text("Secondary").foregroundStyle(.secondary)
            Text("Tertiary").foregroundStyle(.tertiary)
            Text("Quaternary").foregroundStyle(.quaternary)
            Text("Tint").foregroundStyle(.tint)
            Text("Separator").foregroundStyle(.separator)
            Text("Two levels").foregroundStyle(.red, .secondary)
            Text("Color primary").foregroundStyle(Color.primary)
            Text("Color secondary").foregroundStyle(Color.secondary)
            Text("Accent").foregroundStyle(Color.accentColor)
            Text("Qualified red").foregroundStyle(Color.red)
            VStack(alignment: .leading) {
                Text("Hierarchical under red").foregroundStyle(.secondary)
                Text("Color under red").foregroundStyle(Color.secondary)
                Text("Tertiary under red").foregroundStyle(.tertiary)
            }
            .foregroundStyle(.red)
            HStack {
                Text("Material")
                    .padding(6)
                    .background(.ultraThinMaterial)
                Text("Regular")
                    .padding(6)
                    .background(.regularMaterial)
            }
            .padding(8)
            .background(Color.orange)
            Text("Bordered")
                .padding(4)
                .border(.secondary)
            Text("Tinted")
                .foregroundStyle(.tint)
                .tint(.purple)
            Text("Background style")
                .padding(4)
                .background(.background)
        }
        .padding()
    }
}
