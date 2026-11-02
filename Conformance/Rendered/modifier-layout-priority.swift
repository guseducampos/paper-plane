import SwiftUI

struct ContentView: View {
    var body: some View {
        HStack { Text("A long first label"); Text("A long second label").layoutPriority(1) }.frame(width: 160)
    }
}
