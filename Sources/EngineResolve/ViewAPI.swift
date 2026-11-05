enum ViewParameterKind {
    case string
    case localizedKey
    case double
    case cgFloat
    case int
    case bool
    case viewBuilder
    case value
    case action
    case boolBinding
    case stringBinding
    case unsupportedConcrete
    case unsupportedGeneric
    case unsupportedBuilder
}

struct ViewAPIParameter {
    let label: String?
    let kind: ViewParameterKind
    let hasDefault: Bool
    let valueType: String?
}

struct ViewAPI {
    let id: Int
    let owner: String
    let name: String
    let isCallable: Bool
    let isText: Bool
    let isDisfavored: Bool
    let parameters: [ViewAPIParameter]
}

let swiftUIAPIsByName = Dictionary(grouping: swiftUIEntries) { "\($0.owner).\($0.name)" }
let swiftUIViewNames = Set(swiftUIEntries.map(\.owner)).subtracting(["View"])
