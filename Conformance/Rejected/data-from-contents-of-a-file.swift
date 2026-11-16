import SwiftUI

let data = try? Data(contentsOf: URL(fileURLWithPath: "/etc/hosts"))
print(data?.count ?? 0)
