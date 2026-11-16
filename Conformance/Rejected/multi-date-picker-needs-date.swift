import SwiftUI

struct ContentView: View {
    @State private var days: Set<DateComponents> = []
    var body: some View {
        MultiDatePicker("Days", selection: $days)
    }
}
