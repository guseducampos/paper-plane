struct Box { let value: Int }
@available(macOS 14, *) extension Box { func hello() -> Int { value } }
print(Box(value: 1).hello())
