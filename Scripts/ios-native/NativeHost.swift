import Foundation
import SwiftUI

@main
struct DUINativeHostApp: App {
    init() {
        setvbuf(stdout, nil, _IONBF, 0)
    }

    var body: some Scene {
        WindowGroup {
            DUINativeHostRoot()
        }
    }
}

@MainActor
var duiNativeDriverStarted = false

struct DUINativeHostRoot: View {
    var body: some View {
        ContentView()
            .onAppear {
                guard !duiNativeDriverStarted, let driver = IOSDriver.fromEnvironment() else { return }
                duiNativeDriverStarted = true
                Task { await driver.run() }
            }
    }
}
