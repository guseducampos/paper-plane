import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 4) {
            Color.blue.frame(height: 10)
            Color.red.opacity(0.4).frame(height: 10)
            Color.green.opacity(0.5).opacity(0.5).frame(height: 10)
            Color.primary.frame(width: 40, height: 6)
            Color.accentColor.frame(width: 60, height: 6)
            ZStack {
                Color.yellow
                Text("On yellow")
            }
            .frame(height: 30)
            HStack {
                Color.orange
                Color.purple.opacity(0.3)
                Color.clear
            }
            .frame(height: 16)
        }
        .frame(width: 200)
        .padding()
    }
}
