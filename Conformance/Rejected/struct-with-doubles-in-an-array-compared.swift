struct Series: Equatable {
    var points: [Double]
}

let series = Series(points: [1])
print(series == series)
