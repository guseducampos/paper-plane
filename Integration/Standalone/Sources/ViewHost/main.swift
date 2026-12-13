import DynamicUI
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

guard case .compiled(let program) = compileProgram(source: source) else {
    fatalError("Could not compile the counter")
}
let session = ProgramSession(program, lazyRows: .onDemand)
guard let model = session.makeProgramModel() else {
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
let leftAfterClosing = session.close()
guard leftAfterClosing.liveObjects == 0, leftAfterClosing.liveBytes == 0, session.makeProgramModel() == nil else {
    fatalError("The closed session kept program memory or mounted again")
}
print("Counter reached 2")
