import SwiftUI

struct Note: Codable {
    let noteTitle: String
    let path: String
}

@Observable
final class Store {
    let encoder: JSONEncoder = {
        let made = JSONEncoder()
        made.outputFormatting = .sortedKeys
        made.keyEncodingStrategy = .convertToSnakeCase
        return made
    }()
    let decoder: JSONDecoder = {
        let made = JSONDecoder()
        made.keyDecodingStrategy = .convertFromSnakeCase
        return made
    }()
    var notes = [Note(noteTitle: "first", path: "a/b")]

    func exported() -> String {
        String(decoding: (try? encoder.encode(notes)) ?? Data(), as: UTF8.self)
    }

    func imported(_ text: String) -> Int {
        (try? decoder.decode([Note].self, from: Data(text.utf8)))?.count ?? -1
    }
}

struct ContentView: View {
    let encoder: JSONEncoder = {
        let made = JSONEncoder()
        made.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return made
    }()
    @State private var store = Store()

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(decoding: (try? encoder.encode(store.notes)) ?? Data(), as: UTF8.self))
            Text(store.exported())
            Text("\(store.imported(store.exported()))")
        }
        .padding()
    }
}
