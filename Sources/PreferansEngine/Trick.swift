public struct PlayedCard: Hashable, Sendable {
    /// The hand the card came from.
    public let seat: Seat
    public let card: Card
}

public struct Trick: Hashable, Sendable {
    public let leader: Seat
    /// The open talon card of the first two all-pass tricks: it sets the suit and cannot win.
    public let talonCard: Card?
    public internal(set) var plays: [PlayedCard] = []

    init(leader: Seat, talonCard: Card? = nil) {
        self.leader = leader
        self.talonCard = talonCard
    }

    /// The suit to follow, or nil when the leader may choose it.
    public var suit: Suit? { talonCard?.suit ?? plays.first?.card.suit }

    var isComplete: Bool { plays.count == 3 }

    /// The hand that plays next, or nil when the trick is complete.
    var nextSeat: Seat? { isComplete ? nil : leader.clockwise[plays.count] }

    /// The hand that took the complete trick.
    func winner(trump: Suit?) -> Seat? {
        guard isComplete else { return nil }
        let trumps = plays.filter { $0.card.suit == trump }
        let contenders = trumps.isEmpty ? plays.filter { $0.card.suit == suit } : trumps
        return contenders.max { $0.card.rank.rawValue < $1.card.rank.rawValue }?.seat
    }
}
