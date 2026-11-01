struct User {
    let id: Int
    let name: String
    var score: Int

    func describe() -> String {
        return "\(id):\(name):\(score)"
    }

    func withScore(_ newScore: Int) -> User {
        return User(id: id, name: name, score: newScore)
    }
}
var users = [User(id: 1, name: "ann", score: 10), User(id: 2, name: "bob", score: 20)]
users[0].score += 5
users[1] = users[1].withScore(99)
users.append(User(id: 3, name: "cy", score: 0))
for user in users {
    print(user.describe())
}
let frozen = User(id: 9, name: "z", score: 1)
let updated = frozen.withScore(2)
print(frozen.score, updated.score, frozen.id == updated.id)
