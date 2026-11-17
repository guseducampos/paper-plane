import EngineBytecode

enum ControlNesting {
    case none
    case linkLabel
    case button
    case refused

    func entering(_ api: Int, isControl: Bool) -> ControlNesting {
        guard isControl else { return self }
        let isLink = api == navigationLinkViewAPI
        switch self {
        case .none: return isLink ? .linkLabel : .button
        case .linkLabel: return isLink ? .refused : .button
        case .button, .refused: return .refused
        }
    }
}
