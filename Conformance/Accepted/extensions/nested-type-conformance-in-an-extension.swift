struct Library {
    struct Book {
        let title: String
    }
    enum Shelf {
        case top, bottom
    }
}

extension Library.Book: Hashable {}
extension Library.Shelf: CaseIterable {}

let books: Set<Library.Book> = [Library.Book(title: "a"), Library.Book(title: "a")]
print(books.count)
print(Library.Shelf.allCases.count)
print(Library.Book(title: "x") == Library.Book(title: "x"))
