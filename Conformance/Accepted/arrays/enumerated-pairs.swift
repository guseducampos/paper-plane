struct Choice {
    let id: Int
    let text: String
}

let answers = ["Venus", "Mars", "Jupiter"]
let choices = answers.enumerated().map { Choice(id: $0.offset, text: $0.element) }
print(choices.map { "\($0.id):\($0.text)" })

for (index, answer) in answers.enumerated() {
    print(index, answer)
}
for (_, answer) in answers.enumerated() where answer.hasPrefix("M") {
    print(answer)
}
for pair in answers.enumerated() {
    print(pair.offset + 10, pair.element.count)
}
let evens = answers.enumerated().filter { index, _ in index % 2 == 0 }.map { $0.element }
print(evens)
let labels = Array(answers.enumerated()).map { index, answer in "\(index + 1). \(answer)" }
print(labels)
var total = 0
[5, 6, 7].enumerated().forEach { index, value in
    total += index * value
}
print(total)
