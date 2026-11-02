import SwiftUI

struct Config {
    let title = "Member **title**"
}

let config = Config()

struct ContentView: View {
    var body: some View {
        Text(config.title)
    }
}
