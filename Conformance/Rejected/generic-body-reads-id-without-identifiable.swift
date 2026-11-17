struct Row<T> {
    let value: T

    func key() -> String {
        "\(value.id)"
    }
}

struct Item: Identifiable {
    let id: Int
}

let row: Row<Item> = Row(value: Item(id: 1))
print(row.key())
