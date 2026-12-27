public enum Suit: Int, CaseIterable, Hashable, Sendable {
    case spades, clubs, diamonds, hearts
}

public enum Rank: Int, CaseIterable, Hashable, Sendable {
    case seven = 7, eight, nine, ten, jack, queen, king, ace
}

public struct Card: Hashable, Comparable, Sendable {
    public let rank: Rank
    public let suit: Suit

    public init(_ rank: Rank, _ suit: Suit) {
        self.rank = rank
        self.suit = suit
    }

    /// All 32 cards in a fixed order: by suit, then by rank.
    public static let deck: [Card] = Suit.allCases.flatMap { suit in
        Rank.allCases.map { Card($0, suit) }
    }

    /// The sorting order of a hand; it does not say which card wins a trick.
    public static func < (left: Card, right: Card) -> Bool {
        (left.suit.rawValue, left.rank.rawValue) < (right.suit.rawValue, right.rank.rawValue)
    }
}

extension Suit: CustomStringConvertible {
    public var description: String {
        switch self {
        case .spades: "♠"
        case .clubs: "♣"
        case .diamonds: "♦"
        case .hearts: "♥"
        }
    }
}

extension Rank: CustomStringConvertible {
    public var description: String {
        switch self {
        case .jack: "J"
        case .queen: "Q"
        case .king: "K"
        case .ace: "A"
        default: String(rawValue)
        }
    }
}

extension Card: CustomStringConvertible {
    public var description: String { "\(rank)\(suit)" }
}
