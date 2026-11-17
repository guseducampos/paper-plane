import SwiftUI

struct Photo: Identifiable, Decodable {
    let id: String
    let author: String
    let download_url: String
}

struct ContentView: View {
    @State private var photos: [Photo] = []
    @State private var selected: Photo?

    let columns = [GridItem(.adaptive(minimum: 100), spacing: 4)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 4) {
                    ForEach(photos) { photo in
                        AsyncImage(url: URL(string: photo.download_url)) { phase in
                            switch phase {
                            case .success(let image):
                                image.resizable().scaledToFill()
                            case .failure:
                                Color.red.opacity(0.2)
                            default:
                                ProgressView()
                            }
                        }
                        .frame(height: 100)
                        .clipped()
                        .onTapGesture { selected = photo }
                    }
                }
            }
            .navigationTitle("Photos")
            .sheet(item: $selected) { photo in
                VStack {
                    AsyncImage(url: URL(string: photo.download_url)) { image in
                        image.resizable().scaledToFit()
                    } placeholder: {
                        ProgressView()
                    }
                    Text(photo.author)
                }
                .padding()
            }
            .task {
                do {
                    let url = URL(string: "https://picsum.photos/v2/list?limit=24")!
                    let (data, _) = try await URLSession.shared.data(from: url)
                    photos = try JSONDecoder().decode([Photo].self, from: data)
                } catch {
                    photos = []
                }
            }
        }
    }
}
