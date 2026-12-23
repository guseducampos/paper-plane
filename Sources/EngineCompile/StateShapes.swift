import EngineBytecode
import EngineIR

struct StateShapeTable {
    var states: [DescribedState] = []
    var nominals: [NominalStateShape] = []
    var slots: [ObjectIdentifier: Int] = [:]
    var nominalIndexes: [ObjectIdentifier: Int] = [:]
}

extension ModuleCompiler {
    func stateSlot(_ index: Int, declaredBy declared: DeclaredState?) -> Int {
        let undescribedSlot = index < firstDeclaredStateSlot ? index : firstDeclaredStateSlot + maximumDescribedStates + index
        guard let declared else { return undescribedSlot }
        let key = ObjectIdentifier(declared.field)
        if let existing = stateShapes.slots[key] { return existing }
        guard stateShapes.states.count < maximumDescribedStates, case .stateBox(let type) = resolved.resolved(declared.field.type) else { return undescribedSlot }
        let slot = firstDeclaredStateSlot + stateShapes.states.count
        stateShapes.slots[key] = slot
        let view = declared.view.printedName ?? declared.view.name
        stateShapes.states.append(DescribedState(view: view, name: declared.field.name, shape: stateShape(of: type)))
        return slot
    }

    private func stateShape(of type: TypeRef) -> StateShape {
        switch resolved.resolved(type) {
        case .int: .int
        case .double: .double
        case .bool: .bool
        case .string, .substring, .character: .string
        case .uuid: .uuid
        case .date: .date
        case .array(let element), .sequence(.set, let element), .sequence(.arraySlice, let element): .array(stateShape(of: element))
        case .sequence(.dictionary, let pair): dictionaryShape(pair)
        case .optional(let wrapped): .optional(stateShape(of: wrapped))
        case .structure(let declaration): .nominal(nominalIndex(ObjectIdentifier(declaration)) { structureShape(declaration) })
        case .enumeration(let declaration) where declaration.isExistentialError || declaration.isProtocolExistential: .unsupported
        case .enumeration(let declaration): .nominal(nominalIndex(ObjectIdentifier(declaration)) { enumerationShape(declaration) })
        case .void, .function, .variable, .view, .stateBox, .swiftUIValue, .sequence, .range: .unsupported
        }
    }

    private func dictionaryShape(_ pair: TypeRef) -> StateShape {
        guard case .structure(let declaration) = resolved.resolved(pair), declaration.fields.count == 2 else { return .unsupported }
        return .dictionary(
            key: stateShape(of: declaration.fields[0].type),
            value: stateShape(of: declaration.fields[1].type),
            valueOffset: capturedOffset(layouts.fieldOffset(declaration, 1))
        )
    }

    private func nominalIndex(_ key: ObjectIdentifier, _ build: () -> NominalStateShape) -> Int {
        if let existing = stateShapes.nominalIndexes[key] { return existing }
        let index = stateShapes.nominals.count
        stateShapes.nominalIndexes[key] = index
        stateShapes.nominals.append(.unsupported)
        stateShapes.nominals[index] = build()
        return index
    }

    private func structureShape(_ declaration: StructDecl) -> NominalStateShape {
        let storage = declaration.classStorage ?? declaration
        let members = storage.fields.enumerated().map { index, field in
            StateMember(name: field.name, shape: stateShape(of: field.type), offset: capturedOffset(layouts.fieldOffset(storage, index)))
        }
        return declaration.isClass ? .object(members) : .structure(members)
    }

    private func enumerationShape(_ declaration: EnumDecl) -> NominalStateShape {
        .enumeration(declaration.cases.map { enumCase in
            StateCase(name: enumCase.name, members: enumCase.payload.enumerated().map { index, field in
                StateMember(
                    name: field.label ?? "_\(index)",
                    shape: stateShape(of: field.type),
                    offset: capturedOffset(layouts.payloadOffset(declaration, caseIndex: enumCase.index, field: index))
                )
            })
        })
    }
}
