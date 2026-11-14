import SwiftUI

enum Tag: String, CaseIterable, Identifiable {
    case swift = "Swift"
    case design = "Design"
    case data = "Data"
    case travel = "Travel"

    var id: String { rawValue }

    var tint: Color {
        switch self {
        case .swift: return .orange
        case .design: return .pink
        case .data: return .indigo
        case .travel: return .teal
        }
    }
}

struct Chip: View {
    let tag: Tag
    let selected: Bool

    var body: some View {
        Text(tag.rawValue)
            .font(.caption.weight(.medium))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .foregroundStyle(selected ? Color.white : tag.tint)
            .background(selected ? tag.tint : tag.tint.opacity(0.15))
            .clipShape(Capsule())
    }
}

struct ContentView: View {
    let selected: [Tag] = [.swift, .data]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Interests").font(.headline)
            HStack {
                ForEach(Tag.allCases) { tag in
                    Chip(tag: tag, selected: selected.contains(tag))
                }
            }
            Text("\(selected.count) of \(Tag.allCases.count) selected")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}
