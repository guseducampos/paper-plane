struct Article {
    var title: String
    var isRead = false
    var tags: [String] = []
}

struct Library {
    var articles = [Article(title: "One"), Article(title: "Two"), Article(title: "Three")]

    mutating func update(_ title: String, _ change: (inout Article) -> Void) {
        guard let index = articles.firstIndex(where: { $0.title == title }) else { return }
        change(&articles[index])
    }

    mutating func updateAll(_ change: (inout Article) -> Void) {
        for index in articles.indices {
            change(&articles[index])
        }
    }
}

func apply(_ count: Int, to value: Int, _ step: (inout Int) -> Void) -> Int {
    var result = value
    for _ in 0..<count {
        step(&result)
    }
    return result
}

var library = Library()
library.update("Two") { $0.isRead = true }
library.update("Three") { article in
    article.tags.append("new")
    if article.tags.count > 5 {
        return
    }
    article.title += "!"
}
library.update("Missing") { $0.isRead = true }
library.updateAll { $0.tags.append("all") }
for article in library.articles {
    print(article.title, article.isRead, article.tags)
}
print(apply(3, to: 1) { $0 *= 2 })
print(apply(2, to: 10) { value in
    if value > 10 {
        value -= 1
        return
    }
    value += 5
})
let doubler: (inout Int) -> Void = { $0 *= 2 }
var number = 7
doubler(&number)
doubler(&number)
print(number)
var counts = ["a": 1]
let bump: (inout Int) -> Void = { $0 += 1 }
bump(&counts["a", default: 0])
bump(&counts["b", default: 0])
print(counts.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" })
var words = ["x", "y"]
let shout: (inout String) -> Void = { $0 = $0.uppercased() }
shout(&words[1])
print(words)
