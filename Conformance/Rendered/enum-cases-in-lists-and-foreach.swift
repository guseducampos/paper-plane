import SwiftUI

enum Theme: String, CaseIterable {
    case light
    case dark
    case system = "Automatic"
}

enum Category: String, CaseIterable, Identifiable {
    case food = "Food"
    case travel = "Travel"
    case home = "Home"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .food: return .orange
        case .travel: return .blue
        case .home: return .green
        }
    }
}

enum Step: CaseIterable, Hashable {
    case one, two, three
}

struct ContentView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Theme.allCases, id: \.self) { theme in
                Text(theme.rawValue.uppercased())
            }
            ForEach(Theme.allCases, id: \.rawValue) { theme in
                Text(theme.rawValue).font(.caption)
            }
            HStack {
                ForEach(Category.allCases) { category in
                    Label(category.rawValue, systemImage: "circle.fill")
                        .foregroundStyle(category.color)
                }
            }
            List(Category.allCases) { category in
                Text(category.id)
            }
            .frame(height: 120)
            HStack {
                ForEach(Step.allCases, id: \.self) { step in
                    Circle().fill(step == .two ? Color.red : Color.gray).frame(width: 12, height: 12)
                }
            }
        }
        .padding()
        .frame(width: 300)
    }
}
