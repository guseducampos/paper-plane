import EngineIR
import SwiftSyntax

struct Speculation {
    let solverMark: SolverMark
    let captures: [Variable]
    let counts: SpeculationCounts
    let tables: SpeculationTables
}

struct SpeculationCounts {
    let diagnostics: Int
    let deferredChecks: Int
    let deferredBodies: Int
    let functions: Int
    let lateViewSpecializations: Int
    let silentAbortPositions: Int
    let viewHelpers: Int
    let helpersInsideButtons: Int
    let escapingRowPositions: Int
    let escapingClosures: Int
    let literalURLs: Int
    let genericSendableArguments: Int
    let localizedDescriptionUses: Int
    let errorDescriptions: Int
    let unobservedDefaultReads: Int
    let receivedViewVariables: Int
    let resolvedDefaultValues: Int
    let defaultValueRoots: Int
    let fieldDefaultRoots: Int
    let openedSomeViewThunks: Int
    let focusStateFields: Int
    let pendingParameterDefaults: Int
    let pendingFieldDefaults: Int
}

struct SpeculationTables {
    let signatures: Set<String>
    let viewThunkFunctions: Set<ObjectIdentifier>
    let closureSyntaxes: [ObjectIdentifier: ClosureExprSyntax]
    let functionSpecializationKeys: [ObjectIdentifier: (GenericFunctionTemplate, String)]
    let nonEscapingParameters: Set<ObjectIdentifier>
    let unobservedGlobalReads: [ObjectIdentifier: UnobservedRead]
    let receivedViewReads: [ObjectIdentifier: (positions: Set<Int32>, position: Int32, isInBranch: Bool)]
    let viewsCreatedInBuilders: [ObjectIdentifier: [ReachedView]]
    let dictionaryReads: [ObjectIdentifier: DictionaryRead]
    let internalBindingLocals: Set<ObjectIdentifier>
    let bindableLocals: Set<ObjectIdentifier>
    let loadedImageVariables: Set<ObjectIdentifier>
    let chainBases: [ObjectIdentifier: Expr]
    let mainActorFunctions: Set<ObjectIdentifier>
    let erasedCalleeThunks: [ObjectIdentifier: [StructDecl]]
    let erasedViewParameters: [ObjectIdentifier: [String: StructDecl]]
    let viewBuilderParameters: Set<ObjectIdentifier>
    let staticFunctionOwners: [ObjectIdentifier: TypeRef]
    let inoutAppliers: [TypeRef: FunctionDecl]
}

extension Resolver {
    func beginSpeculation() -> Speculation {
        Speculation(solverMark: solver.mark(), captures: currentFunction.captures, counts: speculationCounts(), tables: speculationTables())
    }

    func undo(_ speculation: Speculation) {
        solver.rollback(to: speculation.solverMark)
        currentFunction.captures = speculation.captures
        forgetDeclarations(since: speculation.counts)
        trimAppendedRecords(to: speculation.counts)
        restore(speculation.tables)
    }

    private func speculationCounts() -> SpeculationCounts {
        SpeculationCounts(
            diagnostics: diagnostics.count,
            deferredChecks: deferredChecks.count,
            deferredBodies: deferredBodies.count,
            functions: allFunctions.count,
            lateViewSpecializations: lateViewSpecializations.count,
            silentAbortPositions: silentAbortPositions.count,
            viewHelpers: viewHelpers.count,
            helpersInsideButtons: helpersInsideButtons.count,
            escapingRowPositions: escapingRowPositions.count,
            escapingClosures: escapingClosures.count,
            literalURLs: literalURLs.count,
            genericSendableArguments: genericSendableArguments.count,
            localizedDescriptionUses: localizedDescriptionUses.count,
            errorDescriptions: errorDescriptions.count,
            unobservedDefaultReads: unobservedDefaultReads.count,
            receivedViewVariables: receivedViewVariables.count,
            resolvedDefaultValues: resolvedDefaultValues.count,
            defaultValueRoots: defaultValueRoots.count,
            fieldDefaultRoots: fieldDefaultRoots.count,
            openedSomeViewThunks: openedSomeViewThunks.count,
            focusStateFields: focusStateFields.count,
            pendingParameterDefaults: pendingParameterDefaults.count,
            pendingFieldDefaults: pendingFieldDefaults.count
        )
    }

    private func speculationTables() -> SpeculationTables {
        SpeculationTables(
            signatures: signatures,
            viewThunkFunctions: viewThunkFunctions,
            closureSyntaxes: closureSyntaxes,
            functionSpecializationKeys: functionSpecializationKeys,
            nonEscapingParameters: nonEscapingParameters,
            unobservedGlobalReads: unobservedGlobalReads,
            receivedViewReads: receivedViewReads,
            viewsCreatedInBuilders: viewsCreatedInBuilders,
            dictionaryReads: dictionaryReads,
            internalBindingLocals: internalBindingLocals,
            bindableLocals: bindableLocals,
            loadedImageVariables: loadedImageVariables,
            chainBases: chainBases,
            mainActorFunctions: mainActorFunctions,
            erasedCalleeThunks: erasedCalleeThunks,
            erasedViewParameters: erasedViewParameters,
            viewBuilderParameters: viewBuilderParameters,
            staticFunctionOwners: staticFunctionOwners,
            inoutAppliers: inoutAppliers
        )
    }

    private func forgetDeclarations(since counts: SpeculationCounts) {
        if lateViewSpecializations.count > counts.lateViewSpecializations {
            forgetLateViewSpecializations(after: counts.lateViewSpecializations)
        }
        guard allFunctions.count > counts.functions else { return }
        let added = Array(allFunctions[counts.functions...])
        allFunctions.removeSubrange(counts.functions...)
        for function in added {
            if let (template, key) = functionSpecializationKeys[ObjectIdentifier(function)] {
                template.specializations[key] = nil
            }
            if persistentFunctions.contains(ObjectIdentifier(function)) {
                allFunctions.append(function)
            } else {
                discardedFunctions.append(function)
            }
        }
    }

    private func trimAppendedRecords(to counts: SpeculationCounts) {
        diagnostics.trim(to: counts.diagnostics)
        deferredChecks.trim(to: counts.deferredChecks)
        deferredBodies.trim(to: counts.deferredBodies)
        silentAbortPositions.trim(to: counts.silentAbortPositions)
        viewHelpers.trim(to: counts.viewHelpers)
        helpersInsideButtons.trim(to: counts.helpersInsideButtons)
        escapingRowPositions.trim(to: counts.escapingRowPositions)
        escapingClosures.trim(to: counts.escapingClosures)
        literalURLs.trim(to: counts.literalURLs)
        genericSendableArguments.trim(to: counts.genericSendableArguments)
        localizedDescriptionUses.trim(to: counts.localizedDescriptionUses)
        errorDescriptions.trim(to: counts.errorDescriptions)
        unobservedDefaultReads.trim(to: counts.unobservedDefaultReads)
        receivedViewVariables.trim(to: counts.receivedViewVariables)
        resolvedDefaultValues.trim(to: counts.resolvedDefaultValues)
        defaultValueRoots.trim(to: counts.defaultValueRoots)
        fieldDefaultRoots.trim(to: counts.fieldDefaultRoots)
        openedSomeViewThunks.trim(to: counts.openedSomeViewThunks)
        focusStateFields.trim(to: counts.focusStateFields)
        pendingParameterDefaults.trim(to: counts.pendingParameterDefaults)
        pendingFieldDefaults.trim(to: counts.pendingFieldDefaults)
    }

    private func restore(_ tables: SpeculationTables) {
        signatures = tables.signatures
        viewThunkFunctions = tables.viewThunkFunctions
        closureSyntaxes = tables.closureSyntaxes
        functionSpecializationKeys = tables.functionSpecializationKeys
        nonEscapingParameters = tables.nonEscapingParameters
        unobservedGlobalReads = tables.unobservedGlobalReads
        receivedViewReads = tables.receivedViewReads
        viewsCreatedInBuilders = tables.viewsCreatedInBuilders
        dictionaryReads = tables.dictionaryReads
        internalBindingLocals = tables.internalBindingLocals
        bindableLocals = tables.bindableLocals
        loadedImageVariables = tables.loadedImageVariables
        chainBases = tables.chainBases
        mainActorFunctions = tables.mainActorFunctions
        erasedCalleeThunks = tables.erasedCalleeThunks
        erasedViewParameters = tables.erasedViewParameters
        viewBuilderParameters = tables.viewBuilderParameters
        staticFunctionOwners = tables.staticFunctionOwners
        inoutAppliers = tables.inoutAppliers
    }
}

extension Array {
    mutating func trim(to count: Int) {
        if self.count > count {
            removeSubrange(count...)
        }
    }
}
