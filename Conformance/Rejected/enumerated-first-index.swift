let letters = ["a", "b"]
if let index = letters.enumerated().firstIndex(where: { $0.element == "b" }) {
    print(index)
}
