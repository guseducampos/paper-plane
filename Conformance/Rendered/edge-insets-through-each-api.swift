import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 8) {
            Text("Padded")
                .padding(EdgeInsets(top: 4, leading: 20, bottom: 12, trailing: 2))
                .background(Color.yellow)
            Text("Safe area")
                .safeAreaPadding(EdgeInsets(top: 6, leading: 10, bottom: 6, trailing: 30))
                .background(Color.mint)
            Text("Empty insets")
                .padding(EdgeInsets())
                .background(Color.orange)
            Image(systemName: "star.fill")
                .resizable(capInsets: EdgeInsets(top: 2, leading: 2, bottom: 2, trailing: 2))
                .frame(width: 40, height: 24)
            ScrollView {
                Text("Margins")
            }
            .contentMargins(.all, EdgeInsets(top: 8, leading: 16, bottom: 0, trailing: 0), for: .scrollContent)
            .frame(height: 40)
            List {
                Text("Row inset")
                    .listRowInsets(EdgeInsets(top: 0, leading: 40, bottom: 0, trailing: 0))
                Text("Row default")
            }
            .frame(height: 120)
        }
        .frame(width: 300)
    }
}
