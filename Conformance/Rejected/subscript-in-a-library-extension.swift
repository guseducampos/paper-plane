extension String {
    subscript(offset: Int) -> Character {
        Array(self)[offset]
    }
}
print("abc"[1])
