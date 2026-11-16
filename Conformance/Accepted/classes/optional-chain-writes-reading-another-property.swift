struct Note {
    var name = "a"
    var tags: [String] = []
}

final class Editor {
    var selection: Note? = Note()
    var draftName = "renamed"

    func rename() {
        selection?.name = draftName
        selection?.tags.append(draftName)
    }
}

let editor = Editor()
editor.rename()
print(editor.selection?.name ?? "none", editor.selection?.tags ?? [])
