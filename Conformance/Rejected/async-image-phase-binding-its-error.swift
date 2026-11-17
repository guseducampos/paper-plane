import SwiftUI

struct ContentView: View {
    var body: some View {
        AsyncImage(url: URL(string: "https://example.com/a.png")) { phase in
            switch phase {
            case .success(let image):
                image
            case .failure(let error):
                Text(error.localizedDescription)
            default:
                ProgressView()
            }
        }
    }
}
