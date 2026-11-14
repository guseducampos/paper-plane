import SwiftUI

struct ContentView: View {
    let flag = true
    var body: some View {
        flag ? Color.red : Color.blue
    }
}
