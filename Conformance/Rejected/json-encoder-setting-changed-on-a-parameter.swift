import SwiftUI

func configure(_ encoder: JSONEncoder) {
    encoder.outputFormatting = .sortedKeys
}

configure(JSONEncoder())
print("made")
