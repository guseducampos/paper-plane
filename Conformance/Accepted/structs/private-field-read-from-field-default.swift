struct Box {
    private var value = 1
    var read: (Box) -> Int = { $0.value }
}
print(Box().read(Box()))
