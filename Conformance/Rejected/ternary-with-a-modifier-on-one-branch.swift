import SwiftUI

struct ContentView: View {
    let flag = true

    var body: some View {
        VStack {
            flag ? Circle() : Circle().fill(Color.red)
        }
    }
}
