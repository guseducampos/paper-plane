import SwiftUI

struct ContentView: View {
    let name = "Ada Lovelace"
    let role = "Analyst"
    let followers = 1_204

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(.blue)
                .frame(width: 40, height: 40)
                .overlay {
                    Text("AL")
                        .font(.headline)
                        .foregroundStyle(.white)
                }
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.headline)
                Text(role)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("\(followers) followers")
                    .font(.caption)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .foregroundStyle(.tertiary)
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .padding()
        .frame(width: 320)
    }
}
