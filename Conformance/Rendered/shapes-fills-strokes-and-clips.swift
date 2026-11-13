import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Circle().fill(.blue).frame(width: 30, height: 30)
                Circle().frame(width: 30, height: 30)
                Capsule().stroke(.red, lineWidth: 3).frame(width: 60, height: 24)
                Ellipse().fill(Color.green.opacity(0.5)).frame(width: 50, height: 24)
            }
            HStack {
                RoundedRectangle(cornerRadius: 8).fill(Color.orange).frame(width: 60, height: 30)
                RoundedRectangle(cornerRadius: 12, style: .circular).strokeBorder(.purple, lineWidth: 4).frame(width: 60, height: 30)
                Rectangle().fill(.tint).frame(width: 30, height: 30)
                Rectangle().frame(width: 40, height: 2)
            }
            HStack {
                Text("Clip")
                    .padding(8)
                    .background(Color.yellow)
                    .clipShape(Circle())
                Text("Rounded")
                    .padding(8)
                    .background(Color.mint)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                Circle().fill().frame(width: 20, height: 20).foregroundStyle(.pink)
            }
        }
        .padding()
    }
}
