import Foundation
import SwiftUI

@main
struct PaperPlaneNativeHostApp: App {
    init() {
        setvbuf(stdout, nil, _IONBF, 0)
    }

    var body: some Scene {
        WindowGroup {
            PaperPlaneNativeHostRoot()
        }
    }
}

@MainActor
var paperPlaneNativeDriverStarted = false

struct PaperPlaneNativeHostRoot: View {
    var body: some View {
        ContentView()
            .onAppear {
                guard !paperPlaneNativeDriverStarted, let driver = IOSDriver.fromEnvironment() else { return }
                paperPlaneNativeDriverStarted = true
                Task { await driver.run() }
            }
    }
}
