func shout(_ text: String) -> String {
    text + "!"
}

extension String {
    var shouted: String { shout(self) }
}
print("a".shouted)
