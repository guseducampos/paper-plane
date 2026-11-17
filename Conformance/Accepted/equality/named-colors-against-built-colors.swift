import SwiftUI

print(Color.red == Color(red: 1, green: 0, blue: 0), Color.blue == Color(.sRGB, red: 0, green: 0.478, blue: 1), Color.gray == Color(white: 0.5), Color.primary == Color.black)
print(Color.white == Color.white, Color.white == Color.black, Color.clear == .white, Color.black == .red)
let saved: Color = .white
print(saved == .white, saved == Color.black)
