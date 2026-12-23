import EngineIR
import SwiftSyntax

let maximumSpeculationsPerUnit = 4096
let maximumSpeculationsPerProgram = 65536

struct Speculation {
    let solverMark: SolverMark
    let captures: [(function: FunctionDecl, captures: [Variable])]
    let specializationLimitReached: Bool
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
    let lazyRowCandidates: Int
    let forEachRowSites: Int
    let deferredStatementBodies: Int
    let escapingClosures: Int
    let literalURLs: Int
    let capabilityNames: Int
    let genericSendableArguments: Int
    let localizedDescriptionUses: Int
    let errorDescriptions: Int
    let receivedTimerKeys: Int
    let unobservedDefaultReads: Int
    let receivedViewVariables: Int
    let resolvedDefaultValues: Int
    let defaultValueRoots: Int
    let fieldDefaultRoots: Int
    let openedSomeViewThunks: Int
    let focusStateFields: Int
    let pendingParameterDefaults: Int
    let pendingFieldDefaults: Int
    let lateFieldDefaults: Int
    let decodableStructDeclarations: Int
    let decodableEnumDeclarations: Int
    let encodableStructDeclarations: Int
    let encodableEnumDeclarations: Int
    let codingKeyEnumDeclarations: Int
    let genericFunctionSpecializations: Int
    let placeholderFunctionSpecializations: Int
    let canvasClosures: Int
}

struct SpeculationTables {
    let signatures: Int
    let viewThunkFunctions: Int
    let nonEscapingParameters: Int
    let internalBindingLocals: Int
    let bindableLocals: Int
    let loadedImageVariables: Int
    let mainActorFunctions: Int
    let viewBuilderParameters: Int
    let closureSyntaxes: Int
    let functionSpecializationKeys: Int
    let unobservedGlobalReads: Int
    let receivedViewReads: Int
    let viewsCreatedInBuilders: Int
    let dictionaryReads: Int
    let chainBases: Int
    let erasedCalleeThunks: Int
    let erasedViewParameters: Int
    let staticFunctionOwners: Int
    let inoutAppliers: Int
    let editedRowExpressions: Int
}

extension Resolver {
    func beginSpeculation() -> Speculation {
        if activeSpeculations == 0 {
            startRecordingTables()
        }
        activeSpeculations += 1
        return Speculation(solverMark: solver.mark(), captures: capturesOfEnclosingFunctions(), specializationLimitReached: specializationLimitReached, counts: speculationCounts(), tables: speculationTables())
    }

    func spendSpeculation() -> Bool {
        guard speculationBudget > 0, speculationsLeftInTheProgram > 0 else { return false }
        speculationBudget -= 1
        speculationsLeftInTheProgram -= 1
        return true
    }

    func refillSpeculationBudgetOutsideProbes() {
        if activeSpeculations == 0 {
            speculationBudget = maximumSpeculationsPerUnit
        }
    }

    func endSpeculation() {
        activeSpeculations -= 1
        if activeSpeculations == 0 {
            stopRecordingTables()
        }
    }

    private func startRecordingTables() {
        signatures.startRecording()
        viewThunkFunctions.startRecording()
        nonEscapingParameters.startRecording()
        internalBindingLocals.startRecording()
        bindableLocals.startRecording()
        loadedImageVariables.startRecording()
        mainActorFunctions.startRecording()
        viewBuilderParameters.startRecording()
        closureSyntaxes.startRecording()
        functionSpecializationKeys.startRecording()
        unobservedGlobalReads.startRecording()
        receivedViewReads.startRecording()
        viewsCreatedInBuilders.startRecording()
        dictionaryReads.startRecording()
        chainBases.startRecording()
        erasedCalleeThunks.startRecording()
        erasedViewParameters.startRecording()
        staticFunctionOwners.startRecording()
        inoutAppliers.startRecording()
        editedRowExpressions.startRecording()
    }

    private func stopRecordingTables() {
        signatures.stopRecording()
        viewThunkFunctions.stopRecording()
        nonEscapingParameters.stopRecording()
        internalBindingLocals.stopRecording()
        bindableLocals.stopRecording()
        loadedImageVariables.stopRecording()
        mainActorFunctions.stopRecording()
        viewBuilderParameters.stopRecording()
        closureSyntaxes.stopRecording()
        functionSpecializationKeys.stopRecording()
        unobservedGlobalReads.stopRecording()
        receivedViewReads.stopRecording()
        viewsCreatedInBuilders.stopRecording()
        dictionaryReads.stopRecording()
        chainBases.stopRecording()
        erasedCalleeThunks.stopRecording()
        erasedViewParameters.stopRecording()
        staticFunctionOwners.stopRecording()
        inoutAppliers.stopRecording()
        editedRowExpressions.stopRecording()
    }

    func undo(_ speculation: Speculation) {
        solver.rollback(to: speculation.solverMark)
        for enclosing in speculation.captures {
            enclosing.function.captures = enclosing.captures
        }
        specializationLimitReached = speculation.specializationLimitReached
        forgetDeclarations(since: speculation.counts)
        trimAppendedRecords(to: speculation.counts)
        restore(speculation.tables)
    }

    private func capturesOfEnclosingFunctions() -> [(function: FunctionDecl, captures: [Variable])] {
        var enclosing: [(function: FunctionDecl, captures: [Variable])] = []
        var function: FunctionDecl? = currentFunction
        while let current = function {
            enclosing.append((current, current.captures))
            function = current.parent
        }
        return enclosing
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
            lazyRowCandidates: lazyRowCandidates.count,
            forEachRowSites: forEachRowSites.count,
            deferredStatementBodies: deferredStatementBodies.count,
            escapingClosures: escapingClosures.count,
            literalURLs: literalURLs.count,
            capabilityNames: capabilityNames.count,
            genericSendableArguments: genericSendableArguments.count,
            localizedDescriptionUses: localizedDescriptionUses.count,
            errorDescriptions: errorDescriptions.count,
            receivedTimerKeys: receivedTimerKeys.count,
            unobservedDefaultReads: unobservedDefaultReads.count,
            receivedViewVariables: receivedViewVariables.count,
            resolvedDefaultValues: resolvedDefaultValues.count,
            defaultValueRoots: defaultValueRoots.count,
            fieldDefaultRoots: fieldDefaultRoots.count,
            openedSomeViewThunks: openedSomeViewThunks.count,
            focusStateFields: focusStateFields.count,
            pendingParameterDefaults: pendingParameterDefaults.count,
            pendingFieldDefaults: pendingFieldDefaults.count,
            lateFieldDefaults: lateFieldDefaults.count,
            decodableStructDeclarations: decodableStructDeclarations.count,
            decodableEnumDeclarations: decodableEnumDeclarations.count,
            encodableStructDeclarations: encodableStructDeclarations.count,
            encodableEnumDeclarations: encodableEnumDeclarations.count,
            codingKeyEnumDeclarations: codingKeyEnumDeclarations.count,
            genericFunctionSpecializations: genericFunctionSpecializationCount,
            placeholderFunctionSpecializations: placeholderFunctionSpecializationCount,
            canvasClosures: canvasClosures.count
        )
    }

    private func speculationTables() -> SpeculationTables {
        SpeculationTables(
            signatures: signatures.mark,
            viewThunkFunctions: viewThunkFunctions.mark,
            nonEscapingParameters: nonEscapingParameters.mark,
            internalBindingLocals: internalBindingLocals.mark,
            bindableLocals: bindableLocals.mark,
            loadedImageVariables: loadedImageVariables.mark,
            mainActorFunctions: mainActorFunctions.mark,
            viewBuilderParameters: viewBuilderParameters.mark,
            closureSyntaxes: closureSyntaxes.mark(),
            functionSpecializationKeys: functionSpecializationKeys.mark(),
            unobservedGlobalReads: unobservedGlobalReads.mark(),
            receivedViewReads: receivedViewReads.mark(),
            viewsCreatedInBuilders: viewsCreatedInBuilders.mark(),
            dictionaryReads: dictionaryReads.mark(),
            chainBases: chainBases.mark(),
            erasedCalleeThunks: erasedCalleeThunks.mark(),
            erasedViewParameters: erasedViewParameters.mark(),
            staticFunctionOwners: staticFunctionOwners.mark(),
            inoutAppliers: inoutAppliers.mark(),
            editedRowExpressions: editedRowExpressions.mark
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
        lazyRowCandidates.trim(to: counts.lazyRowCandidates)
        forEachRowSites.trim(to: counts.forEachRowSites)
        deferredStatementBodies.trim(to: counts.deferredStatementBodies)
        escapingClosures.trim(to: counts.escapingClosures)
        literalURLs.trim(to: counts.literalURLs)
        capabilityNames.trim(to: counts.capabilityNames)
        genericSendableArguments.trim(to: counts.genericSendableArguments)
        localizedDescriptionUses.trim(to: counts.localizedDescriptionUses)
        errorDescriptions.trim(to: counts.errorDescriptions)
        receivedTimerKeys.trim(to: counts.receivedTimerKeys)
        unobservedDefaultReads.trim(to: counts.unobservedDefaultReads)
        receivedViewVariables.trim(to: counts.receivedViewVariables)
        resolvedDefaultValues.trim(to: counts.resolvedDefaultValues)
        defaultValueRoots.trim(to: counts.defaultValueRoots)
        fieldDefaultRoots.trim(to: counts.fieldDefaultRoots)
        openedSomeViewThunks.trim(to: counts.openedSomeViewThunks)
        focusStateFields.trim(to: counts.focusStateFields)
        pendingParameterDefaults.trim(to: counts.pendingParameterDefaults)
        pendingFieldDefaults.trim(to: counts.pendingFieldDefaults)
        lateFieldDefaults.trim(to: counts.lateFieldDefaults)
        decodableStructDeclarations.trim(to: counts.decodableStructDeclarations)
        decodableEnumDeclarations.trim(to: counts.decodableEnumDeclarations)
        encodableStructDeclarations.trim(to: counts.encodableStructDeclarations)
        encodableEnumDeclarations.trim(to: counts.encodableEnumDeclarations)
        codingKeyEnumDeclarations.trim(to: counts.codingKeyEnumDeclarations)
        genericFunctionSpecializationCount = counts.genericFunctionSpecializations
        placeholderFunctionSpecializationCount = counts.placeholderFunctionSpecializations
        canvasClosures.trim(to: counts.canvasClosures)
    }

    private func restore(_ tables: SpeculationTables) {
        signatures.rollBack(to: tables.signatures)
        viewThunkFunctions.rollBack(to: tables.viewThunkFunctions)
        nonEscapingParameters.rollBack(to: tables.nonEscapingParameters)
        internalBindingLocals.rollBack(to: tables.internalBindingLocals)
        bindableLocals.rollBack(to: tables.bindableLocals)
        loadedImageVariables.rollBack(to: tables.loadedImageVariables)
        mainActorFunctions.rollBack(to: tables.mainActorFunctions)
        viewBuilderParameters.rollBack(to: tables.viewBuilderParameters)
        closureSyntaxes.rollBack(to: tables.closureSyntaxes)
        functionSpecializationKeys.rollBack(to: tables.functionSpecializationKeys)
        unobservedGlobalReads.rollBack(to: tables.unobservedGlobalReads)
        receivedViewReads.rollBack(to: tables.receivedViewReads)
        viewsCreatedInBuilders.rollBack(to: tables.viewsCreatedInBuilders)
        dictionaryReads.rollBack(to: tables.dictionaryReads)
        chainBases.rollBack(to: tables.chainBases)
        erasedCalleeThunks.rollBack(to: tables.erasedCalleeThunks)
        erasedViewParameters.rollBack(to: tables.erasedViewParameters)
        staticFunctionOwners.rollBack(to: tables.staticFunctionOwners)
        inoutAppliers.rollBack(to: tables.inoutAppliers)
        editedRowExpressions.rollBack(to: tables.editedRowExpressions)
    }
}

extension Array {
    mutating func trim(to count: Int) {
        if self.count > count {
            removeSubrange(count...)
        }
    }
}
