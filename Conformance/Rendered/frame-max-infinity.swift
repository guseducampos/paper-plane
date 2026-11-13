import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 6) {
            Text("Leading")
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.yellow)
            Text("Centered")
                .frame(maxWidth: .infinity)
                .background(Color.mint)
            Text("Trailing")
                .frame(minWidth: 0, maxWidth: CGFloat.infinity, alignment: .trailing)
                .background(Color.orange)
            HStack {
                Text("Fill")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.cyan)
                Text("Fixed")
                    .frame(width: 60)
                    .background(Color.pink)
            }
            .frame(height: 50)
            Text("Double")
                .frame(maxWidth: Double.infinity)
                .background(Color.green)
        }
        .frame(width: 240)
        .padding()
    }
}
