import SwiftUI

let data = try? JSONEncoder().encode(Data("hi".utf8))
print(data?.count ?? 0)
