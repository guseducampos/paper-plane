import EngineBytecode
import EngineVM
import SwiftUI

let spatialTapGestureAPI = spatialTapGestureViewAPI
let dragGestureAPI = dragGestureViewAPI

private func dragPayload(from value: DragGesture.Value) -> GesturePayload {
    GesturePayload(
        locationX: Double(value.location.x),
        locationY: Double(value.location.y),
        startLocationX: Double(value.startLocation.x),
        startLocationY: Double(value.startLocation.y),
        translationWidth: Double(value.translation.width),
        translationHeight: Double(value.translation.height),
        predictedEndLocationX: Double(value.predictedEndLocation.x),
        predictedEndLocationY: Double(value.predictedEndLocation.y),
        predictedEndTranslationWidth: Double(value.predictedEndTranslation.width),
        predictedEndTranslationHeight: Double(value.predictedEndTranslation.height)
    )
}

private func tapPayload(from location: CGPoint) -> GesturePayload {
    GesturePayload(
        locationX: Double(location.x),
        locationY: Double(location.y),
        startLocationX: Double(location.x),
        startLocationY: Double(location.y)
    )
}

@MainActor
func engineSpatialTapGesture(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let base = renderView(node.view(0), tokens)
    let count = max(1, node.int(1) ?? 1)
    let action = node.optionalAction(2)
    let mode = node.int(3) ?? 0
    guard let action else { return base }
    let perform = tokens.performGesture
    switch mode {
    case 1:
        let gesture = SpatialTapGesture(count: count, coordinateSpace: .local).onEnded { value in
            perform(action, tapPayload(from: value.location))
        }
        return AnyView(base.gesture(gesture))
    case 2:
        let gesture = SpatialTapGesture(count: count, coordinateSpace: .local).onEnded { value in
            perform(action, tapPayload(from: value.location))
        }
        return AnyView(base.simultaneousGesture(gesture))
    default:
        return AnyView(base.onTapGesture(count: count, coordinateSpace: .local) { location in
            perform(action, tapPayload(from: location))
        })
    }
}

@MainActor
func engineDragGesture(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    let base = renderView(node.view(0), tokens)
    let mode = node.int(1) ?? 0
    let rawDistance = node.cgFloat(2) ?? 10
    let minimumDistance = rawDistance.isFinite && rawDistance >= 0 ? rawDistance : 10
    let onChanged = node.optionalAction(3)
    let onEnded = node.optionalAction(4)
    let perform = tokens.performGesture
    let drag = DragGesture(minimumDistance: minimumDistance, coordinateSpace: .local)
        .onChanged { value in
            if let onChanged {
                perform(onChanged, dragPayload(from: value))
            }
        }
        .onEnded { value in
            if let onEnded {
                perform(onEnded, dragPayload(from: value))
            }
        }
    if mode == 1 {
        return AnyView(base.simultaneousGesture(drag))
    }
    return AnyView(base.gesture(drag))
}

private extension ViewNode {
    func optionalAction(_ index: Int) -> Int? {
        guard arguments.indices.contains(index), case .action(let id)? = arguments[index] else { return nil }
        return id
    }
}
