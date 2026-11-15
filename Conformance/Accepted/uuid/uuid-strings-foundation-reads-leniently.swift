import SwiftUI

print(UUID(uuidString: "+621E1F8-C36C-495A-93FC-0C247A3E6E5F")?.uuidString ?? "none")
print(UUID(uuidString: "E621E1F8-C36C-495A-93FC-0C247A3E6E 5")?.uuidString ?? "none")
print(UUID(uuidString: "-121E1F8-C36C-495A-93FC-0C247A3E6E5F")?.uuidString ?? "none")
print(UUID(uuidString: "e621e1f8-c36c-495a-93fc-0c247a3e6e5f")?.uuidString ?? "none")
print(UUID(uuidString: "E621E1F8C36C495A93FC0C247A3E6E5F")?.uuidString ?? "none")
print(UUID(uuidString: "")?.uuidString ?? "none")
