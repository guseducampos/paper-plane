import SwiftUI

let fixed = UUID(uuidString: "e621e1f8-c36c-495a-93fc-0c247a3e6e5f")
print(fixed)
print([fixed, nil])
if let fixed {
    print(fixed)
    print(fixed.uuidString)
    print("id \(fixed) end")
    print(fixed.uuidString == "E621E1F8-C36C-495A-93FC-0C247A3E6E5F")
    print([fixed, fixed])
}
let fresh = UUID()
let text = fresh.uuidString
print(text.count, text == text.uppercased(), "\(fresh)" == text, UUID(uuidString: text) == fresh)
print(UUID(uuidString: text.lowercased()) == fresh)
let inputs = [
    "E621E1F8-C36C-495A-93FC-0C247A3E6E5F",
    "e621e1f8c36c495a93fc0c247a3e6e5f",
    "{E621E1F8-C36C-495A-93FC-0C247A3E6E5F}",
    " E621E1F8-C36C-495A-93FC-0C247A3E6E5F",
    "E621E1F8-C36C-495A-93FC-0C247A3E6E5F ",
    "E621E1F8-C36C-495A-93FC-0C247A3E6E5",
    "E621E1F8-C36C-495A-93FC-0C247A3E6E5FF",
    "G621E1F8-C36C-495A-93FC-0C247A3E6E5F",
    "00000000-0000-0000-0000-000000000000",
    "ffffffff-ffff-ffff-ffff-ffffffffffff",
    "E621E1F8_C36C-495A-93FC-0C247A3E6E5F",
    "+621E1F8-C36C-495A-93FC-0C247A3E6E5F",
    "E621E1F8-C36C-495A-93FC-0C247A3E6Eé",
    "E621E1F8-C36C-495A-93FC-0C247A3E6E5\u{0}",
    "E621E1F8-C36C-495A-93FC0-C247A3E6E5F",
    "",
]
for input in inputs {
    if let value = UUID(uuidString: input) {
        print(value)
    } else {
        print("nil")
    }
}
let parsed = inputs.compactMap { UUID(uuidString: $0) }
print(parsed.count, parsed)
print(UUID(uuidString: "00000000-0000-0000-0000-000000000000") == UUID(uuidString: "00000000-0000-0000-0000-000000000000"))
print(UUID(uuidString: "00000000-0000-0000-0000-000000000001") == UUID(uuidString: "00000000-0000-0000-0000-000000000000"))
print(UUID(uuidString: "00000000-0000-0001-0000-000000000000") == UUID(uuidString: "00000000-0000-0000-0000-000000000000"))
