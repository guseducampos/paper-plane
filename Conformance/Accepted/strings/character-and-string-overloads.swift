func show(_ letter: Character) {
    print("character", letter)
}

func show(_ text: String) {
    print("string", text)
}

show("a")
let letter: Character = "b"
show(letter)
show("ab")
show(String(letter))
var text = "x"
text.append("y")
print(text, "abc".contains("b"), "abc".split(separator: "b"))
