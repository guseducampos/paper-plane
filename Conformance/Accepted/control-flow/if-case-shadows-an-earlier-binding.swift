enum Box {
    case full(Int)
    case empty
}

enum Note {
    case text(String)
    case none
}

func wrap(_ value: Int) -> Box {
    .full(value + 10)
}

func check(_ box: Box) {
    if case .full(let number) = box, case .full(let number) = wrap(number) {
        print(number)
    }
}

func label(_ note: Note) {
    if case .text(let text) = note, case .text(let text) = Note.text(text + "b") {
        print(text)
    }
}

check(.full(5))
label(.text("a"))
