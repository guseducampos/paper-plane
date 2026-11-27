import SwiftUI

@MainActor
func run() async {
    let made = JSONEncoder()
    Task {
        made.outputFormatting = .prettyPrinted
    }
    try? await Task.sleep(for: .milliseconds(5))
    print((try? made.encode([1]))?.count ?? 0)
}

await run()
