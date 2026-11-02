import SwiftUI

func Font() -> Int { 1 }

struct ContentView: View {
    var body: some View {
        Text("a").font(Font.title)
    }
}
