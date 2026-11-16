import SwiftUI

enum SaveError: Error {
    case full
}

func save() throws {
    throw SaveError.full
}

struct ContentView: View {
    var body: some View {
        Button("Save") {
            try save()
        }
    }
}
