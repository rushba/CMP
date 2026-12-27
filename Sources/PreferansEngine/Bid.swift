/// The trump of a contract, in rising order.
public enum Strain: Int, CaseIterable, Hashable, Sendable {
    case spades, clubs, diamonds, hearts, noTrump

    public var trump: Suit? { Suit(rawValue: rawValue) }
}

/// A number of tricks from 6 to 10 and a trump.
public struct Contract: Hashable, Comparable, Sendable {
    public let level: Int
    public let strain: Strain

    /// Gives nil for a level outside 6...10.
    public init?(_ level: Int, _ strain: Strain) {
        guard (6...10).contains(level) else { return nil }
        self.level = level
        self.strain = strain
    }

    /// All 25 contracts from 6 spades to 10 no trump.
    public static let all: [Contract] = (6...10).flatMap { level in
        Strain.allCases.compactMap { Contract(level, $0) }
    }

    public static func < (left: Contract, right: Contract) -> Bool {
        (left.level, left.strain.rawValue) < (right.level, right.strain.rawValue)
    }

    public var price: Int { (level - 5) * 2 }

    /// The tricks the defence must take together.
    var defenceNorm: Int {
        switch level {
        case 6: 4
        case 7: 2
        default: 1
        }
    }
}

public enum Bid: Hashable, Sendable {
    case pass
    case misere
    case contract(Contract)

    /// True when a player with a free choice may say this bid over `current`.
    func beats(_ current: Bid?) -> Bool {
        switch (self, current) {
        case (.pass, _): false
        case (_, nil), (_, .pass): true
        case (.misere, .misere): false
        case (.misere, .contract(let contract)): contract.level < 9
        case (.contract(let contract), .misere): contract.level >= 9
        case (.contract(let contract), .contract(let current)): contract > current
        }
    }
}

public struct BidRecord: Hashable, Sendable {
    public let seat: Seat
    public let bid: Bid
}

/// The bidding of one hand.
struct Auction: Equatable, Sendable {
    let firstHand: Seat
    private(set) var records: [BidRecord] = []

    init(firstHand: Seat) {
        self.firstHand = firstHand
    }

    /// The highest bid; a held bid belongs to the player who held it.
    var highest: BidRecord? { records.last { $0.bid != .pass } }

    private func hasPassed(_ seat: Seat) -> Bool {
        records.contains(BidRecord(seat: seat, bid: .pass))
    }

    private var remaining: [Seat] { firstHand.clockwise.filter { !hasPassed($0) } }

    var isOver: Bool { remaining.isEmpty || (remaining.count == 1 && highest != nil) }

    /// The player who bids now, or nil when the bidding is over.
    var bidder: Seat? {
        guard !isOver else { return nil }
        guard let last = records.last else { return firstHand }
        return last.seat.next.clockwise.first { !hasPassed($0) }
    }

    var legalBids: [Bid] {
        guard let bidder else { return [] }
        if records.contains(BidRecord(seat: bidder, bid: .misere)) { return [.pass] }
        let isFirstWord = !records.contains { $0.seat == bidder }
        let isElderOfTwo = remaining.count == 2 && remaining.first == bidder
        let contracts = Contract.all.map(Bid.contract).filter {
            $0.beats(highest?.bid) || (isElderOfTwo && $0 == highest?.bid)
        }
        let misere: [Bid] = isFirstWord && Bid.misere.beats(highest?.bid) ? [.misere] : []
        return [.pass] + misere + contracts
    }

    mutating func add(_ bid: Bid, by seat: Seat) {
        records.append(BidRecord(seat: seat, bid: bid))
    }
}
