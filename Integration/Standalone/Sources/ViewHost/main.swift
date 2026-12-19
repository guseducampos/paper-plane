import PaperPlane
import Foundation
import SwiftUI

@MainActor
func pixels(of model: ProgramModel) -> Data {
    let view = ProgramView(model: model)
        .buttonStyle(.plain)
        .frame(width: 160, height: 60)
        .foregroundStyle(.black)
        .background(.white)
    guard let image = ImageRenderer(content: view).cgImage,
          let data = image.dataProvider?.data else {
        fatalError("Could not draw the counter")
    }
    return data as Data
}

let source = #"""
import SwiftUI
struct ContentView: View {
    @State private var count = 0

    var body: some View {
        Button("Count \(count)") {
            count += 1
            print(count)
        }
    }
}
"""#

var card = CardSession()
card.replace(with: source)
guard let session = card.session, let model = card.model else {
    fatalError("Could not mount the counter")
}
var previous = pixels(of: model)
guard session.makeProgramModel() == nil else {
    fatalError("A second model took over the session")
}
for expected in 1...2 {
    guard let before = model.node, let action = before.arguments.compactMap({ argument -> Int? in
        if case .action(let id) = argument { return id }
        return nil
    }).first else { fatalError("Missing button action") }
    model.perform(action)
    let current = pixels(of: model)
    guard current != previous, session.takeOutput() == "\(expected)\n", model.node != before, model.failure == nil else {
        fatalError("Counter did not update")
    }
    previous = current
}
guard let report = card.close(), report.liveObjects == 0, report.liveBytes == 0 else {
    fatalError("The closed session kept program memory")
}
card.replace(with: "print(42)")
guard card.error == "Missing ContentView", card.session == nil else {
    fatalError("Expected a missing root diagnostic")
}

card.replace(with: """
import SwiftUI
struct ContentView: View {
    let values = [1, 2]
    var body: some View { Text(String(values[9])) }
}
""")
guard card.error == "index out of range", card.session == nil else {
    fatalError("Lost the first render failure")
}

card.replace(with: source)
guard card.model != nil, card.error == nil else {
    fatalError("Could not recover from the failed render")
}
card.replace(with: "actor Counter {}")
guard card.session == nil, card.model == nil, card.error != nil else {
    fatalError("Rejected source kept the previous card")
}
print("Counter reached 2")
