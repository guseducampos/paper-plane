import SwiftUI

struct Settings {
    var name = "" {
        didSet { print("settings", name) }
    }
}

struct Profile {
    var name = ""
}

struct Draft {
    var stored = ""
    var title: String {
        get { stored }
        set { stored = newValue.uppercased() }
    }
}

struct Note {
    var title = ""
}

struct ContentView: View {
    @State private var settings = Settings()
    @State private var profile = Profile()
    @State private var draft = Draft()
    @State private var note = Note()

    var body: some View {
        VStack {
            TextField("Settings", text: $settings.name)
            TextField("Profile", text: $profile.name)
            TextField("Draft", text: $draft.title)
            TextField("Note", text: $note.title)
            Text("\(settings.name) \(profile.name) \(draft.stored) \(note.title)")
        }
        .frame(width: 300)
    }
}
