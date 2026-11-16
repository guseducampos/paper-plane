import EngineBytecode

func appendStructure(_ name: String, _ fields: [DescribedField], raw: UnsafePointer<Int>, refs: UnsafePointer<Ref>, to text: inout String) {
    text += name
    appendFields(fields, raw: raw, refs: refs, to: &text)
}

func appendEnumeration(_ cases: [DescribedCase], raw: UnsafePointer<Int>, refs: UnsafePointer<Ref>, to text: inout String) {
    guard cases.indices.contains(raw.pointee) else { return }
    let described = cases[raw.pointee]
    text += described.name
    if !described.fields.isEmpty {
        appendFields(described.fields, raw: raw, refs: refs, to: &text)
    }
}

func appendAnyOf(_ cases: [ValueDescriptor], raw: UnsafePointer<Int>, refs: UnsafePointer<Ref>, to text: inout String) {
    guard cases.indices.contains(raw.pointee) else { return }
    appendDescription(of: cases[raw.pointee], raw: raw + 1, refs: refs, debug: false, to: &text)
}

private func appendFields(_ fields: [DescribedField], raw: UnsafePointer<Int>, refs: UnsafePointer<Ref>, to text: inout String) {
    text += "("
    for (index, field) in fields.enumerated() {
        if index > 0 { text += ", " }
        if let label = field.label {
            text += label
            text += ": "
        }
        appendDescription(of: field.descriptor, raw: raw + field.offset.raw, refs: refs + field.offset.ref, debug: true, to: &text)
    }
    text += ")"
}
