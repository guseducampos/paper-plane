import SwiftUI

enum Category: String, CaseIterable, Identifiable {
    case lakes = "Lakes"
    case rivers = "Rivers"
    case mountains = "Mountains"

    var id: String { rawValue }
}

struct Landmark: Identifiable, Hashable {
    let id: Int
    let name: String
    let park: String
    let state: String
    let description: String
    let category: Category
    var isFavorite: Bool
    let color: Color
    let symbol: String

    static let samples: [Landmark] = [
        Landmark(id: 1001, name: "Turtle Rock", park: "Joshua Tree National Park", state: "California", description: "A granite formation shaped by wind and time, popular at sunset.", category: .mountains, isFavorite: true, color: .orange, symbol: "mountain.2.fill"),
        Landmark(id: 1002, name: "Silver Salmon Creek", park: "Lake Clark National Park", state: "Alaska", description: "A coastal creek where bears fish for salmon in late summer.", category: .rivers, isFavorite: false, color: .teal, symbol: "water.waves"),
        Landmark(id: 1003, name: "Chilkoot Trail", park: "Klondike Gold Rush", state: "Alaska", description: "A historic route over the mountains used during the gold rush.", category: .mountains, isFavorite: true, color: .brown, symbol: "figure.hiking"),
        Landmark(id: 1004, name: "St. Mary Lake", park: "Glacier National Park", state: "Montana", description: "A long glacial lake framed by steep peaks.", category: .lakes, isFavorite: false, color: .blue, symbol: "drop.fill"),
        Landmark(id: 1005, name: "Twin Lake", park: "Lake Clark National Park", state: "Alaska", description: "Two connected lakes with clear water and quiet camps.", category: .lakes, isFavorite: false, color: .cyan, symbol: "drop.halffull"),
        Landmark(id: 1006, name: "Lake McDonald", park: "Glacier National Park", state: "Montana", description: "Known for its colorful stones under very clear water.", category: .lakes, isFavorite: true, color: .indigo, symbol: "sparkles"),
        Landmark(id: 1007, name: "Charley Rivers", park: "Yukon-Charley Rivers", state: "Alaska", description: "A wild river reached mostly by small plane or boat.", category: .rivers, isFavorite: false, color: .green, symbol: "leaf.fill"),
    ]
}

struct LandmarkBadge: View {
    let landmark: Landmark
    var size: Double = 50

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.2)
            .fill(landmark.color.gradient)
            .frame(width: size, height: size)
            .overlay {
                Image(systemName: landmark.symbol)
                    .font(.system(size: size * 0.45))
                    .foregroundStyle(.white)
            }
    }
}

struct FavoriteButton: View {
    @Binding var isSet: Bool

    var body: some View {
        Button {
            isSet.toggle()
        } label: {
            Label("Toggle Favorite", systemImage: isSet ? "star.fill" : "star")
                .labelStyle(.iconOnly)
                .foregroundStyle(isSet ? .yellow : .gray)
        }
        .buttonStyle(.plain)
    }
}

struct LandmarkRow: View {
    let landmark: Landmark

    var body: some View {
        HStack {
            LandmarkBadge(landmark: landmark)
            VStack(alignment: .leading) {
                Text(landmark.name).bold()
                Text(landmark.park).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if landmark.isFavorite {
                Image(systemName: "star.fill").foregroundStyle(.yellow)
            }
        }
        .padding(.vertical, 4)
    }
}

struct LandmarkDetail: View {
    @Binding var landmark: Landmark

    var body: some View {
        ScrollView {
            LandmarkBadge(landmark: landmark, size: 160)
                .shadow(radius: 8)
                .padding(.top, 32)
            VStack(alignment: .leading) {
                HStack {
                    Text(landmark.name).font(.title)
                    FavoriteButton(isSet: $landmark.isFavorite)
                }
                HStack {
                    Text(landmark.park)
                    Spacer()
                    Text(landmark.state)
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                Divider()
                Text("About \(landmark.name)").font(.title2)
                Text(landmark.description)
            }
            .padding()
        }
        .navigationTitle(landmark.name)
    }
}

struct LandmarkList: View {
    @Binding var landmarks: [Landmark]
    @State private var showFavoritesOnly = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    Toggle("Favorites only", isOn: $showFavoritesOnly)
                        .padding(.bottom, 8)
                    ForEach($landmarks) { $landmark in
                        if !showFavoritesOnly || landmark.isFavorite {
                            NavigationLink {
                                LandmarkDetail(landmark: $landmark)
                            } label: {
                                LandmarkRow(landmark: landmark)
                            }
                            .buttonStyle(.plain)
                            Divider()
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Landmarks")
        }
    }
}

struct CategoryRow: View {
    let category: Category
    let items: [Landmark]

    var body: some View {
        VStack(alignment: .leading) {
            Text(category.rawValue).font(.headline).padding(.leading, 15).padding(.top, 5)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 0) {
                    ForEach(items) { landmark in
                        VStack(alignment: .leading) {
                            LandmarkBadge(landmark: landmark, size: 110)
                            Text(landmark.name).font(.caption)
                        }
                        .padding(.leading, 15)
                    }
                }
            }
            .frame(height: 150)
        }
    }
}

struct CategoryHome: View {
    let landmarks: [Landmark]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    let grouped = Dictionary(grouping: landmarks, by: \.category)
                    ForEach(Category.allCases) { category in
                        CategoryRow(category: category, items: grouped[category] ?? [])
                    }
                }
            }
            .navigationTitle("Featured")
        }
    }
}

struct ContentView: View {
    @State private var landmarks = Landmark.samples

    var body: some View {
        TabView {
            Tab("List", systemImage: "list.bullet") {
                LandmarkList(landmarks: $landmarks)
            }
            Tab("Featured", systemImage: "star") {
                CategoryHome(landmarks: landmarks)
            }
        }
        .frame(minWidth: 560, minHeight: 640)
    }
}
