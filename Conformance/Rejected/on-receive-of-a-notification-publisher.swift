import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        Text("\(count)")
            .onReceive(NotificationCenter.default.publisher(for: Notification.Name("tick"))) { _ in
                count += 1
            }
    }
}
