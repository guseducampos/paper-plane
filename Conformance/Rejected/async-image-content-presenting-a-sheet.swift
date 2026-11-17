import SwiftUI

struct ContentView: View {
    @State private var showsLarge = false

    var body: some View {
        AsyncImage(url: URL(string: "https://example.com/a.png")) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .onTapGesture { showsLarge = true }
                    .sheet(isPresented: $showsLarge) {
                        image.resizable()
                    }
            default:
                ProgressView()
            }
        }
    }
}
