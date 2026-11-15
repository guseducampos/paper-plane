import SwiftUI

struct Contact: Identifiable {
    let id: UUID
    let name: String
}

struct Note: Identifiable {
    let id = UUID()
    var text: String
}

struct ContentView: View {
    let contacts = [
        Contact(id: UUID(uuidString: "E621E1F8-C36C-495A-93FC-0C247A3E6E5F")!, name: "Ada"),
        Contact(id: UUID(uuidString: "00000000-0000-4000-8000-00000000000A")!, name: "Grace"),
    ]
    let notes = [Note(text: "First"), Note(text: "Second")]
    let pinned = UUID(uuidString: "00000000-0000-4000-8000-00000000000A")

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            List(contacts) { contact in
                HStack {
                    Text(contact.name)
                    if contact.id == pinned {
                        Image(systemName: "pin")
                    }
                }
            }
            .frame(height: 90)
            ForEach(contacts) { contact in
                Text(contact.id.uuidString)
                    .font(.caption)
            }
            ForEach(contacts.map { $0.id }, id: \.self) { id in
                Text("\(id)")
                    .font(.caption2)
            }
            ForEach(notes) { note in
                Label(note.text, systemImage: "note.text")
            }
            List(notes, id: \.id) { note in
                Text(note.text)
            }
            .frame(height: 90)
        }
        .padding()
        .frame(width: 360)
    }
}
