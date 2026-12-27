/// SplitMix64 with its own shuffle: the standard library may change its own between Swift versions.
struct SeededGenerator: Equatable, Sendable {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }

    /// An even choice from `0..<bound`.
    mutating func next(below bound: Int) -> Int {
        let bound = UInt64(bound)
        let unevenTail = (0 &- bound) % bound
        var value = next()
        while value < unevenTail { value = next() }
        return Int(value % bound)
    }

    mutating func shuffled(_ cards: [Card]) -> [Card] {
        var cards = cards
        for last in stride(from: cards.count - 1, to: 0, by: -1) {
            cards.swapAt(last, next(below: last + 1))
        }
        return cards
    }
}
