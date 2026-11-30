import EngineBytecode
@testable import EngineResolve
@testable import EngineSwiftUI
import SwiftUI
import Testing

@Test func viewAPINumbersTheResolverWritesMatchTheOnesTheBridgeReads() {
    #expect(EngineResolve.scrollReaderViewAPI == EngineBytecode.scrollReaderViewAPI)
    #expect(chartScaleDomainAPI == chartScaleDomainViewAPI)
    #expect(chartSelectionAPI == chartSelectionViewAPI)
    #expect(pageIndexStyleAPI == pageIndexStyleViewAPI)
}

@Test func thePushedScreenLimitIsTheSameInTheResolverAndTheVM() {
    #expect(EngineResolve.maximumPushedScreens == EngineBytecode.maximumPushedScreens)
    #expect(EngineResolve.maximumNavigationWriteBackRounds == EngineBytecode.maximumNavigationWriteBackRounds)
}

@Test func theLinkEntryCaseIsTheSameInTheResolverAndTheBridge() {
    #expect(EngineResolve.linkEntryCase == EngineBytecode.navigationLinkEntryCase)
}

@Test func theAdaptiveGridMinimumIsTheSameInTheResolverAndTheBridge() {
    #expect(EngineResolve.smallestAdaptiveGridMinimum == EngineBytecode.smallestAdaptiveGridMinimum)
}

@Test func scrollAnchorNamesAreInTheOrderTheBridgeReadsThem() {
    let named: [String: UnitPoint] = [
        "top": .top, "bottom": .bottom, "center": .center, "leading": .leading, "trailing": .trailing,
        "topLeading": .topLeading, "topTrailing": .topTrailing, "bottomLeading": .bottomLeading, "bottomTrailing": .bottomTrailing,
    ]
    #expect(scrollAnchorNames.count == scrollAnchors.count)
    #expect(scrollAnchorNames.map { named[$0] } == scrollAnchors.map { Optional($0) })
}

@Test func chartDateUnitsAreInTheOrderTheBridgeReadsThem() {
    #expect(datePlottableAPI == datePlottableViewAPI)
    #expect(chartDateUnits.map { "\($0)" } == chartDateUnitNames)
}
