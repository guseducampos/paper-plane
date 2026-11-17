import SwiftUI

struct ContentView: View {
    var body: some View {
        AsyncImage(url: URL(string: "https://example.com/back.png")) { back in
            ZStack {
                back.resizable()
                AsyncImage(url: URL(string: "https://example.com/front.png")) { front in
                    HStack {
                        back.resizable()
                        front.resizable()
                    }
                } placeholder: {
                    ProgressView()
                }
            }
        } placeholder: {
            ProgressView()
        }
    }
}
