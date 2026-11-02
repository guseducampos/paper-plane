import SwiftUI

struct ContentView: View {
    var body: some View {
        Button(action: { }) { VStack { Button("Inner") { } } }
    }
}
