struct Profile {
    var bio: String?
}

struct Account {
    var profile: Profile?
}

final class Note {
    var title: String? = "Draft"
}

var nickname: String? = "Ada"
nickname?.append("!")
print(nickname ?? "-")
var profile = Profile(bio: "hi")
profile.bio?.append(contentsOf: " there")
print(profile.bio ?? "-")
var tags: [Substring?] = ["a"]
tags[0]?.append("b")
print(tags)
var account: Account? = Account(profile: Profile(bio: "x"))
account?.profile?.bio?.append("y")
account?.profile?.bio? += "z"
print(account?.profile?.bio ?? "-")
let note = Note()
note.title?.append(" 1")
print(note.title ?? "-")
var missing: String? = nil
missing?.append("never")
print(missing ?? "nil")
var numbers: [Int]? = [3, 1, 2]
numbers?.removeAll(where: { $0 == 1 })
numbers?.sort()
print(numbers ?? [])
