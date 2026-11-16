import SwiftUI

print(UserDefaults.standard.string(forKey: "name") ?? "none")
