import SwiftUI

struct ContentView: View {
    let missing = URL(string: "")
    let avatars: [URL?] = [nil, URL(string: "")]

    var body: some View {
        VStack(spacing: 8) {
            AsyncImage(url: missing)
                .frame(width: 80, height: 40)
            AsyncImage(url: nil) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                Circle().fill(.quaternary)
            }
            .frame(width: 40, height: 40)
            .clipShape(Circle())
            AsyncImage(url: missing, content: { image in
                image.resizable()
            }, placeholder: {
                ProgressView()
            })
            .frame(width: 40, height: 40)
            AsyncImage(url: missing) { phase in
                switch phase {
                case .empty:
                    Text("Loading")
                case .success(let image):
                    image.resizable()
                case .failure:
                    Text("Failed")
                @unknown default:
                    Text("Unknown")
                }
            }
            AsyncImage(url: missing) { phase in
                switch phase {
                case .success(let image):
                    image
                default:
                    Color.gray.frame(width: 30, height: 10)
                }
            }
            HStack {
                ForEach(0..<avatars.count, id: \.self) { index in
                    AsyncImage(url: avatars[index]) { $0.resizable() } placeholder: { Color.orange }
                        .frame(width: 20, height: 20)
                }
            }
        }
        .padding()
    }
}
