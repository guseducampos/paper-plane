struct StyleNesting {
    let outerCostlyPeak: Int
    let outerUnavailablePeak: Int
    let costlyBase: Int
    let unavailableBase: Int
    var receiverCostlyDepth = 0
    var receiverUnavailableDepth = 0
}
