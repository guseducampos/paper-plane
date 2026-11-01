struct Profile {
    var nickname: String?
}
struct Account {
    var profile: Profile?
}
let complete = Account(profile: Profile(nickname: "ace"))
let partial = Account(profile: Profile(nickname: nil))
print("unwrapping")
print(complete.profile!.nickname!)
print(partial.profile!.nickname!)
print("unreachable")
