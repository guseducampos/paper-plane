import SwiftUI

struct Landmark: Identifiable, Hashable {
    enum Category: String, CaseIterable, Identifiable {
        case lakes = "Lakes"
        case rivers = "Rivers"
        case mountains = "Mountains"
        var id: String { rawValue }
    }

    let id: Int
    let name: String
    let park: String
    let state: String
    let description: String
    let category: Category
    var isFavorite: Bool
    let isFeatured: Bool
    let color: Color
    let symbol: String
}

@Observable
final class ModelData {
    var landmarks: [Landmark] = [
        Landmark(id: 1001, name: "Turtle Rock", park: "Joshua Tree National Park", state: "California", description: "A granite formation shaped by wind and time, popular at sunset.", category: .mountains, isFavorite: true, isFeatured: true, color: .orange, symbol: "mountain.2.fill"),
        Landmark(id: 1002, name: "Silver Salmon Creek", park: "Lake Clark National Park", state: "Alaska", description: "A coastal creek where bears fish for salmon in late summer.", category: .rivers, isFavorite: false, isFeatured: false, color: .teal, symbol: "water.waves"),
        Landmark(id: 1003, name: "Chilkoot Trail", park: "Klondike Gold Rush", state: "Alaska", description: "A historic route over the mountains used during the gold rush.", category: .mountains, isFavorite: true, isFeatured: false, color: .brown, symbol: "figure.hiking"),
        Landmark(id: 1004, name: "St. Mary Lake", park: "Glacier National Park", state: "Montana", description: "A long glacial lake framed by steep peaks.", category: .lakes, isFavorite: false, isFeatured: true, color: .blue, symbol: "drop.fill"),
        Landmark(id: 1005, name: "Twin Lake", park: "Lake Clark National Park", state: "Alaska", description: "Two connected lakes with clear water and quiet camps.", category: .lakes, isFavorite: false, isFeatured: false, color: .cyan, symbol: "drop.halffull"),
        Landmark(id: 1006, name: "Lake McDonald", park: "Glacier National Park", state: "Montana", description: "Known for its colorful stones under very clear water.", category: .lakes, isFavorite: true, isFeatured: false, color: .indigo, symbol: "sparkles"),
        Landmark(id: 1007, name: "Charley Rivers", park: "Yukon-Charley Rivers", state: "Alaska", description: "A wild river reached mostly by small plane or boat.", category: .rivers, isFavorite: false, isFeatured: false, color: .green, symbol: "leaf.fill"),
    ]

    var categories: [String: [Landmark]] {
        Dictionary(grouping: landmarks, by: { $0.category.rawValue })
    }
}

struct LandmarkBadge: View {
    let landmark: Landmark
    var size: CGFloat = 50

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
    @Environment(ModelData.self) var modelData
    let landmark: Landmark

    var landmarkIndex: Int {
        modelData.landmarks.firstIndex(where: { $0.id == landmark.id })!
    }

    var body: some View {
        @Bindable var modelData = modelData
        ScrollView {
            LandmarkBadge(landmark: landmark, size: 160)
                .shadow(radius: 8)
                .padding(.top, 32)
            VStack(alignment: .leading) {
                HStack {
                    Text(landmark.name).font(.title)
                    FavoriteButton(isSet: $modelData.landmarks[landmarkIndex].isFavorite)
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
    @Environment(ModelData.self) var modelData
    @State private var showFavoritesOnly = false

    var filteredLandmarks: [Landmark] {
        modelData.landmarks.filter { !showFavoritesOnly || $0.isFavorite }
    }

    var body: some View {
        NavigationSplitView {
            List {
                Toggle(isOn: $showFavoritesOnly) {
                    Text("Favorites only")
                }
                ForEach(filteredLandmarks) { landmark in
                    NavigationLink {
                        LandmarkDetail(landmark: landmark)
                    } label: {
                        LandmarkRow(landmark: landmark)
                    }
                }
            }
            .animation(.default, value: filteredLandmarks)
            .navigationTitle("Landmarks")
        } detail: {
            Text("Select a Landmark")
        }
    }
}

struct CategoryRow: View {
    let name: String
    let items: [Landmark]

    var body: some View {
        VStack(alignment: .leading) {
            Text(name).font(.headline).padding(.leading, 15).padding(.top, 5)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 0) {
                    ForEach(items) { landmark in
                        VStack(alignment: .leading) {
                            LandmarkBadge(landmark: landmark, size: 120)
                            Text(landmark.name).font(.caption)
                        }
                        .padding(.leading, 15)
                    }
                }
            }
            .frame(height: 160)
        }
    }
}

struct CategoryHome: View {
    @Environment(ModelData.self) var modelData

    var body: some View {
        NavigationStack {
            List {
                ForEach(modelData.categories.keys.sorted(), id: \.self) { key in
                    CategoryRow(name: key, items: modelData.categories[key]!)
                }
                .listRowInsets(EdgeInsets())
            }
            .navigationTitle("Featured")
        }
    }
}

struct ContentView: View {
    @State private var modelData = ModelData()
    @State private var selection: Tab = .featured

    enum Tab {
        case featured
        case list
    }

    var body: some View {
        TabView(selection: $selection) {
            CategoryHome()
                .tabItem { Label("Featured", systemImage: "star") }
                .tag(Tab.featured)
            LandmarkList()
                .tabItem { Label("List", systemImage: "list.bullet") }
                .tag(Tab.list)
        }
        .environment(modelData)
    }
}
