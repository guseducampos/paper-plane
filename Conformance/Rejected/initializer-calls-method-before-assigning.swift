struct S {
    var text: String
    init() {
        show()
        text = "x"
    }
    func show() { print(text) }
}
print(S().text)
