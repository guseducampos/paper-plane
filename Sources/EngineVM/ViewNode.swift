public indirect enum ViewNode: Sendable, Equatable {
    case localizedText(String)
    case verbatimText(String)
    case verticalStack([ViewNode])
}
