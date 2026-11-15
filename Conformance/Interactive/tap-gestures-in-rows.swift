import SwiftUI

enum Mood: String, CaseIterable, Identifiable {
    case happy, calm, tired, sad

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .happy: .yellow
        case .calm: .green
        case .tired: .purple
        case .sad: .blue
        }
    }
}

struct ContentView: View {
    @State private var mood: Mood = .calm
    @State private var picks = 0

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                ForEach(Mood.allCases) { option in
                    Text(option.rawValue)
                        .padding(8)
                        .background(mood == option ? option.color.opacity(0.5) : Color.clear, in: Capsule())
                        .onTapGesture {
                            mood = option
                            picks += 1
                            print("picked", option.rawValue, picks)
                        }
                }
            }
            Text("Feeling \(mood.rawValue) after \(picks) picks")
        }
        .padding()
    }
}
