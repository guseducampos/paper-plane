import SwiftUI

func makeEncoder() -> JSONEncoder {
    JSONEncoder()
}

makeEncoder().outputFormatting = .sortedKeys
print("made")
