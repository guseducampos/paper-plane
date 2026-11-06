struct Profile {
    var nickname: String?
    var age: Int?

    func describe() -> String {
        if let nickname, let age {
            return "\(nickname) is \(age)"
        }
        guard let nickname else {
            return "anonymous"
        }
        return nickname
    }
}

print(Profile(nickname: "Ada", age: 36).describe())
print(Profile(nickname: "Bo", age: nil).describe())
print(Profile(nickname: nil, age: 3).describe())
