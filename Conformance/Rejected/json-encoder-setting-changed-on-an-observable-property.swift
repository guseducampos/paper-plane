import SwiftUI

@Observable
final class Store {
    var encoder = JSONEncoder()
}

let store = Store()
store.encoder.outputFormatting = .sortedKeys
print("made")
