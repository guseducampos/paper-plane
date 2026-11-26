import SwiftUI

extension Color {
    static let brand = Color(red: 0.2, green: 0.4, blue: 0.8)
    static var warning: Color { .orange }
}

struct ContentView: View {
    var body: some View {
        let accent = Color.brand
        VStack {
            Text("Stored").foregroundStyle(accent)
            Text("Faded").foregroundStyle(Color.brand.opacity(0.5))
            Text("Brand").foregroundStyle(Color.brand)
            Text("Warning").foregroundStyle(Color.warning)
        }
        .padding()
    }
}
