struct S {
    var text: String
    init(early: Bool) {
        if early {
            return
        }
        text = "x"
    }
}
print(S(early: true).text.count)
