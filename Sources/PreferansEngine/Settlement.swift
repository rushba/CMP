extension Score {
    /// The final result of each player in whists; the three always sum to zero.
    public var settlement: SeatMap<Int> {
        let mountainTotal = mountains.inSeatOrder.reduce(0, +)
        let poolTotal = pools.inSeatOrder.reduce(0, +)
        let shared = 10 * (mountainTotal - poolTotal)
        let leftOver = ((shared % 3) + 3) % 3
        let sharedDown = (shared - leftOver) / 3

        var results = SeatMap(repeating: 0)
        for seat in Seat.allCases {
            let others = seat.clockwise.dropFirst()
            let written = others.reduce(0) { $0 + whists[seat][$1] - whists[$1][seat] }
            results[seat] = sharedDown + 10 * (pools[seat] - mountains[seat]) + written
        }
        let lowestMountainFirst = Seat.allCases.sorted {
            (mountains[$0], $0.rawValue) < (mountains[$1], $1.rawValue)
        }
        for seat in lowestMountainFirst.prefix(leftOver) { results[seat] += 1 }
        return results
    }
}
