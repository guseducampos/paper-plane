import SwiftUI

let encoder = JSONEncoder()

func usePrettyOutput() {
    encoder.outputFormatting = .prettyPrinted
}

usePrettyOutput()
print("made")
