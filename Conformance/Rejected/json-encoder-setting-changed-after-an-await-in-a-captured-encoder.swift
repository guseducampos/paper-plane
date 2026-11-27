import SwiftUI

@MainActor
func run() async {
    let encoder = JSONEncoder()
    let encode = { (value: Int) -> Int in (try? encoder.encode([value]))?.count ?? 0 }
    try? await Task.sleep(for: .milliseconds(1))
    encoder.outputFormatting = .prettyPrinted
    print(encode(1))
}

await run()
