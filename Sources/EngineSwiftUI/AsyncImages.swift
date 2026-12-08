import EngineVM
import SwiftUI

let asyncImageAPI = -58
let loadedImageAPI = -59

private enum AsyncImageMode: Int {
    case plain
    case contentAndPlaceholder
    case phases
}

private enum PhaseBit: Int {
    case empty = 1
    case success = 2
    case failure = 4
}

private enum LoadState {
    case empty
    case success(LoadedImageBox, id: Int, charge: DecodedImageCharge?)
    case failure
}

@MainActor
private var nextLoadedImageID = 1

@MainActor
func imageLoadedForTheProgram(_ tokens: RenderContext) -> Image {
    tokens.loadedImage ?? Image(size: CGSize(width: 0, height: 0)) { _ in }
}

struct ProgramAsyncImage: View {
    let node: ViewNode
    let tokens: RenderContext
    @State private var loaded: (address: String, state: LoadState)?

    var body: some View {
        let address = node.string(0) ?? ""
        content(for: loaded?.address == address ? loaded?.state ?? .empty : .empty)
            .task(id: address) {
                guard !address.isEmpty, let loadImage = tokens.loadImage else { return }
                let result = await loadImage(address)
                guard !Task.isCancelled else { return }
                if let result {
                    nextLoadedImageID += 1
                    loaded = (address, .success(LoadedImageBox(Image(decorative: result.image, scale: 1)), id: nextLoadedImageID, charge: result.charge))
                } else {
                    loaded = (address, .failure)
                }
            }
    }

    @ViewBuilder
    private func content(for state: LoadState) -> some View {
        let mode = AsyncImageMode(rawValue: node.int(1) ?? 0) ?? .plain
        switch (mode, state) {
        case (.plain, .success(let box, _, _)):
            box.image
        case (.plain, _):
            AsyncImage(url: nil)
        case (.phases, .success(let box, let id, _)):
            ChildViews(nodes: phaseViews(.success, index: 3), tokens: withImage(box, id: id))
        case (.phases, .failure):
            ChildViews(nodes: phaseViews(.failure, index: 4), tokens: tokens)
        case (.phases, .empty):
            ChildViews(nodes: phaseViews(.empty, index: 2), tokens: tokens)
        case (_, .success(let box, let id, _)):
            ChildViews(nodes: node.views(3), tokens: withImage(box, id: id))
        case (_, _):
            ChildViews(nodes: node.views(2), tokens: tokens)
        }
    }

    private func phaseViews(_ phase: PhaseBit, index: Int) -> [ViewNode] {
        (node.int(6) ?? 0) & phase.rawValue != 0 ? node.views(index) : node.views(5)
    }

    private func withImage(_ box: LoadedImageBox, id: Int) -> RenderContext {
        var context = tokens
        context.loadedImageBox = box
        context.loadedImageID = id
        return context
    }
}
