import SwiftUI

struct ContentView: View {
    @State private var day = Date()
    var body: some View {
        DatePicker("Day", selection: $day)
    }
}
