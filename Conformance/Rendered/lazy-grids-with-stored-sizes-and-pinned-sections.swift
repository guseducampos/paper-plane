import SwiftUI

struct ContentView: View {
    let sizes: [GridItem.Size] = [.fixed(30), .flexible(minimum: 20, maximum: 80)]
    let spacing = 6.0

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(sizes[0]), GridItem(sizes[1], spacing: spacing)], spacing: spacing, pinnedViews: [.sectionHeaders]) {
                Section {
                    Text("a").background(.yellow)
                    Text("b").background(.mint)
                } header: {
                    Text("Header").bold()
                }
            }
            .frame(width: 160)
        }
        .frame(height: 120)
    }
}
