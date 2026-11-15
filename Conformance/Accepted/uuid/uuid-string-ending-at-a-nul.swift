import SwiftUI

print(UUID(uuidString: "E621E1F8-C36C-495A-93FC-0C247A3E6E5F\u{0}x") == nil)
print(UUID(uuidString: "E621E1F8-C36C-495A-93FC-0C247A3E6E5\u{0}F") == nil)
print(UUID(uuidString: "E621E1F8-C36C-495A-93FC-0C247A3E6E5F\u{0}")?.uuidString ?? "none")
