struct Address {
    var city: String
    var zip: Int?
}
struct Friend {
    var name: String
    var address: Address?
}
struct Person {
    var name: String
    var address: Address?
    var nickname: String?
    var friend: Friend?
}
let nobody = Person(name: "nobody")
let ann = Person(name: "ann", address: Address(city: "Rio", zip: 123), nickname: "A")
let bob = Person(name: "bob", address: Address(city: "Lima"), friend: Friend(name: "ann", address: ann.address))
print(nobody.address == nil, ann.address != nil)
print(ann.address?.city)
print(nobody.address?.city)
print(ann.address?.zip)
print(bob.address?.zip)
print(bob.friend?.address?.zip)
print(bob.friend?.address?.city)
print(nobody.friend?.address?.city)
print(bob.friend?.name ?? "none")
print(nobody.friend?.name ?? "none")
print(ann.nickname ?? ann.name)
print(bob.nickname ?? bob.name)
var mutable = bob
mutable.address?.city = "Quito"
mutable.address?.zip = 5
mutable.friend?.name = "anna"
mutable.friend?.address?.zip = 999
print(mutable.address?.city, mutable.address?.zip, mutable.friend?.name, mutable.friend?.address?.zip)
print(bob.address?.city, bob.address?.zip, bob.friend?.name, bob.friend?.address?.zip)
print(ann.address?.zip)
var lonely = nobody
lonely.address?.city = "Nowhere"
lonely.friend?.name = "ghost"
print(lonely.address?.city, lonely.friend?.name)
if let city = mutable.address?.city, let zip = mutable.address?.zip {
    print(city, zip)
}
