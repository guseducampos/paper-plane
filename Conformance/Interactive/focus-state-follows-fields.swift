import SwiftUI

enum Field: Hashable {
    case name
    case email
}

struct ContentView: View {
    @State private var name = ""
    @State private var email = ""
    @State private var notes = ""
    @FocusState private var field: Field?
    @FocusState private var notesFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Name", text: $name)
                .focused($field, equals: .name)
                .onSubmit { field = .email }
                .frame(width: 200)
            TextField("Email", text: $email)
                .focused($field, equals: .email)
                .frame(width: 200)
            TextField("Notes", text: $notes)
                .focused($notesFocused)
                .onSubmit {
                    print("notes submitted while focused", notesFocused)
                    notesFocused = false
                }
                .frame(width: 200)
            Text("Name \(name), email \(email), notes \(notes)")
            Button("Focus email") { field = .email }
            Button("Focus notes") { notesFocused = true }
        }
        .padding()
        .onChange(of: field) { oldValue, newValue in
            print("field", describe(oldValue), "->", describe(newValue))
        }
        .onChange(of: notesFocused) {
            print("notes focused", notesFocused)
        }
    }

    func describe(_ value: Field?) -> String {
        if value == .name { return "name" }
        if value == .email { return "email" }
        return "none"
    }
}
