import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            Text("Label color")
                .foregroundStyle(Color(.secondaryLabel))
            Text("Grouped background")
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
            Circle()
                .fill(Color(uiColor: .systemTeal))
                .frame(width: 40, height: 40)
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color(.separator), lineWidth: 2)
                .frame(width: 120, height: 30)
            Button("Tinted") { }
                .tint(Color(.systemIndigo))
                .buttonStyle(.borderedProminent)
            Color(.systemGray5)
                .frame(height: 30)
            Text("Overlay")
                .padding(8)
                .overlay(Capsule().stroke(Color(uiColor: .systemOrange)))
            HStack {
                Rectangle()
                    .fill(Color(.red))
                Rectangle()
                    .fill(Color(uiColor: .red))
            }
            .frame(width: 60, height: 10)
        }
        .padding()
        .background(Color(.systemGroupedBackground))
    }
}
