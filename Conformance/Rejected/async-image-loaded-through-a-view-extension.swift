import SwiftUI

extension View {
    func framed() -> some View {
        AsyncImage(url: URL(string: "https://example.com/frame.png")) { frame in
            ZStack {
                frame
                self
            }
        } placeholder: {
            ProgressView()
        }
    }
}

struct ContentView: View {
    var body: some View {
        AsyncImage(url: URL(string: "https://example.com/a.png")) { image in
            image
                .resizable()
                .framed()
        } placeholder: {
            ProgressView()
        }
    }
}
