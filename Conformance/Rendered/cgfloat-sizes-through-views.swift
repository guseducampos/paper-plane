import SwiftUI

struct Badge: View {
    let label: String
    var size: CGFloat = 40

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.2)
            .fill(.orange)
            .frame(width: size, height: size)
            .overlay {
                Text(label)
                    .font(.system(size: size * 0.4))
            }
    }
}

struct ContentView: View {
    let spacing: CGFloat = 12
    let padding = CGFloat(6)

    var body: some View {
        HStack(spacing: spacing) {
            Badge(label: "A")
            Badge(label: "B", size: 60)
            Badge(label: "C", size: spacing * 4)
        }
        .padding(padding)
    }
}
