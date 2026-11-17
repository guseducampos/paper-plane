import SwiftUI

struct Option: Identifiable {
    let id = UUID()
    let label: String
    var votes: Int
}

struct ContentView: View {
    @State private var options = [
        Option(label: "Swift", votes: 12),
        Option(label: "Kotlin", votes: 7),
        Option(label: "Rust", votes: 9)
    ]
    @State private var voted: UUID?

    var totalVotes: Int {
        options.map(\.votes).reduce(0, +)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Favorite language?").font(.title2).bold()
            ForEach($options) { $option in
                Button {
                    guard voted == nil else { return }
                    option.votes += 1
                    voted = option.id
                } label: {
                    ZStack(alignment: .leading) {
                        GeometryReader { geo in
                            Rectangle()
                                .fill(voted == option.id ? Color.green.opacity(0.4) : Color.blue.opacity(0.2))
                                .frame(width: geo.size.width * CGFloat(option.votes) / CGFloat(max(totalVotes, 1)))
                        }
                        HStack {
                            Text(option.label)
                            Spacer()
                            Text("\(option.votes)")
                        }
                        .padding(.horizontal)
                    }
                    .frame(height: 44)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
            }
            Text("\(totalVotes) votes").font(.footnote).foregroundStyle(.secondary)
        }
        .padding()
        .animation(.easeInOut, value: totalVotes)
    }
}
