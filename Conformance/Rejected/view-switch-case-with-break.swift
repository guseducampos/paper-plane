import SwiftUI

struct ContentView: View {
    let value = 2

    var body: some View {
        VStack {
            switch value {
            case 1: Text("One")
            default: break
            }
        }
    }
}
