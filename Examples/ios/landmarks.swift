import SwiftUI

enum Category: String, CaseIterable, Identifiable {
    case lakes = "Lakes"
    case mountains = "Mountains"
    case rivers = "Rivers"

    var id: String { rawValue }
}

struct Landmark: Identifiable, Hashable {
    let id: Int
    let name: String
    let park: String
    let state: String
    let description: String
    let category: Category
    let symbol: String
    let color: Color
    var isFavorite: Bool
    var isFeatured: Bool
}

@MainActor
@Observable
final class ModelData {
    var landmarks: [Landmark] = [
        Landmark(id: 1, name: "Silver Lake", park: "Cedar Valley Park", state: "Oregon", description: "A calm alpine lake ringed by pines, best at sunrise when the water is still.", category: .lakes, symbol: "water.waves", color: .teal, isFavorite: true, isFeatured: true),
        Landmark(id: 2, name: "Granite Peak", park: "High Ridge Reserve", state: "Montana", description: "A steep granite summit with a long ridge walk and views across three valleys.", category: .mountains, symbol: "mountain.2.fill", color: .gray, isFavorite: false, isFeatured: true),
        Landmark(id: 3, name: "Mirror Pond", park: "Fern Hollow", state: "Vermont", description: "A small pond that reflects the maples in autumn.", category: .lakes, symbol: "drop.fill", color: .blue, isFavorite: false, isFeatured: false),
        Landmark(id: 4, name: "Red Canyon River", park: "Sandstone Basin", state: "Utah", description: "A slow river that winds through red rock walls, popular for rafting.", category: .rivers, symbol: "water.waves", color: .orange, isFavorite: true, isFeatured: false),
        Landmark(id: 5, name: "Cloud Spire", park: "North Range", state: "Washington", description: "A tall spire often wrapped in cloud, reached by a two day climb.", category: .mountains, symbol: "cloud.fill", color: .indigo, isFavorite: false, isFeatured: false),
        Landmark(id: 6, name: "Willow Bend", park: "Prairie Commons", state: "Kansas", description: "A shaded bend in a prairie river with a long gravel beach.", category: .rivers, symbol: "leaf.fill", color: .green, isFavorite: false, isFeatured: false),
    ]

    var featured: [Landmark] { landmarks.filter(\.isFeatured) }

    var categories: [Category: [Landmark]] {
        Dictionary(grouping: landmarks, by: \.category)
    }
}

struct CircleImage: View {
    let landmark: Landmark
    var size: CGFloat = 160

    var body: some View {
        Image(systemName: landmark.symbol)
            .font(.system(size: size * 0.4))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(landmark.color.gradient, in: .circle)
            .overlay {
                Circle().stroke(.white, lineWidth: 4)
            }
            .shadow(radius: 7)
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
    }
}

struct LandmarkDetail: View {
    @Environment(ModelData.self) private var modelData
    let landmark: Landmark

    var index: Int? {
        modelData.landmarks.firstIndex(where: { $0.id == landmark.id })
    }

    var body: some View {
        @Bindable var modelData = modelData
        ScrollView {
            Rectangle()
                .fill(landmark.color.opacity(0.35).gradient)
                .frame(height: 260)
                .ignoresSafeArea(edges: .top)
            CircleImage(landmark: landmark)
                .offset(y: -130)
                .padding(.bottom, -130)
            VStack(alignment: .leading) {
                HStack {
                    Text(landmark.name)
                        .font(.title)
                    if let index {
                        FavoriteButton(isSet: $modelData.landmarks[index].isFavorite)
                    }
                }
                HStack {
                    Text(landmark.park)
                    Spacer()
                    Text(landmark.state)
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                Divider()
                Text("About \(landmark.name)")
                    .font(.title2)
                Text(landmark.description)
            }
            .padding()
        }
        .navigationTitle(landmark.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct LandmarkRow: View {
    let landmark: Landmark

    var body: some View {
        HStack {
            Image(systemName: landmark.symbol)
                .foregroundStyle(.white)
                .frame(width: 50, height: 50)
                .background(landmark.color.gradient, in: .rect(cornerRadius: 8))
            Text(landmark.name)
            Spacer()
            if landmark.isFavorite {
                Image(systemName: "star.fill")
                    .foregroundStyle(.yellow)
            }
        }
    }
}

struct LandmarkList: View {
    @Environment(ModelData.self) private var modelData
    @State private var showFavoritesOnly = false
    @State private var searchText = ""

    var filteredLandmarks: [Landmark] {
        modelData.landmarks.filter { landmark in
            (!showFavoritesOnly || landmark.isFavorite)
                && (searchText.isEmpty || landmark.name.localizedCaseInsensitiveContains(searchText))
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Toggle(isOn: $showFavoritesOnly.animation()) {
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
            .navigationTitle("Landmarks")
            .searchable(text: $searchText, prompt: "Search landmarks")
        }
    }
}

struct CategoryItem: View {
    let landmark: Landmark

    var body: some View {
        VStack(alignment: .leading) {
            Image(systemName: landmark.symbol)
                .font(.largeTitle)
                .foregroundStyle(.white)
                .frame(width: 155, height: 155)
                .background(landmark.color.gradient, in: .rect(cornerRadius: 5))
            Text(landmark.name)
                .foregroundStyle(.primary)
                .font(.caption)
        }
        .padding(.leading, 15)
    }
}

struct CategoryHome: View {
    @Environment(ModelData.self) private var modelData

    var body: some View {
        NavigationStack {
            List {
                if let first = modelData.featured.first {
                    Image(systemName: first.symbol)
                        .font(.system(size: 80))
                        .foregroundStyle(.white)
                        .frame(height: 200)
                        .frame(maxWidth: .infinity)
                        .background(first.color.gradient)
                        .listRowInsets(EdgeInsets())
                }
                ForEach(modelData.categories.keys.sorted(by: { $0.rawValue < $1.rawValue })) { category in
                    VStack(alignment: .leading) {
                        Text(category.rawValue)
                            .font(.headline)
                            .padding(.leading, 15)
                            .padding(.top, 5)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .top, spacing: 0) {
                                ForEach(modelData.categories[category] ?? []) { landmark in
                                    NavigationLink {
                                        LandmarkDetail(landmark: landmark)
                                    } label: {
                                        CategoryItem(landmark: landmark)
                                    }
                                }
                            }
                        }
                        .frame(height: 185)
                    }
                }
                .listRowInsets(EdgeInsets())
            }
            .listStyle(.inset)
            .navigationTitle("Featured")
        }
    }
}

struct ContentView: View {
    @State private var modelData = ModelData()

    var body: some View {
        TabView {
            Tab("Featured", systemImage: "star") {
                CategoryHome()
            }
            Tab("List", systemImage: "list.bullet") {
                LandmarkList()
            }
        }
        .environment(modelData)
    }
}
