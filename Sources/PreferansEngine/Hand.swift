public enum HandKind: Hashable, Sendable {
    case allPass
    case misere
    case contract(Contract)

    var trump: Suit? {
        if case .contract(let contract) = self { contract.strain.trump } else { nil }
    }
}

/// The public facts of a hand that is over.
public struct HandResult: Hashable, Sendable {
    public let dealer: Seat
    public let kind: HandKind
    /// Nil in an all-pass hand.
    public let declarer: Seat?
    public let whistAnswers: [WhistRecord]
    /// The defenders who whisted, clockwise from the declarer.
    public let whisters: [Seat]
    /// Empty when the hand was not played.
    public let tricks: [Trick]
    public let trickCounts: SeatMap<Int>
}

/// One hand from the deal to the last trick, with all hidden cards.
struct Hand: Equatable, Sendable {
    let dealer: Seat
    let talon: [Card]
    /// The cards each player still holds, sorted.
    private(set) var cards: SeatMap<[Card]>
    private(set) var auction: Auction
    private(set) var stage = Stage.bidding
    private(set) var declarer: Seat?
    private(set) var discard: [Card] = []
    private(set) var kind: HandKind?
    private(set) var whistAnswers: [WhistRecord] = []
    private(set) var whisters: [Seat] = []
    private(set) var playStyle: PlayStyle?
    private(set) var tricks: [Trick] = []
    private(set) var trickCounts = SeatMap(repeating: 0)
    private(set) var isOver = false

    init(dealer: Seat, cards: SeatMap<[Card]>, talon: [Card]) {
        self.dealer = dealer
        self.talon = talon
        self.cards = cards.map { $0.sorted() }
        auction = Auction(firstHand: dealer.next)
    }

    init(dealer: Seat, shuffled deck: [Card]) {
        var cards = SeatMap<[Card]>(repeating: [])
        for (index, seat) in dealer.next.clockwise.enumerated() {
            cards[seat] = Array(deck[index * 10 ..< index * 10 + 10])
        }
        self.init(dealer: dealer, cards: cards, talon: Array(deck[30...]))
    }

    var firstHand: Seat { dealer.next }

    /// The two players against the declarer, clockwise from the declarer.
    private var defenders: [Seat] { declarer.map { Array($0.clockwise.dropFirst()) } ?? [] }

    /// The hands that lie open.
    var openSeats: [Seat] {
        guard !tricks.isEmpty else { return [] }
        return kind == .misere || playStyle == .open ? defenders : []
    }

    /// The talon cards that everybody has seen.
    var shownTalon: [Card] {
        if kind == .allPass { return Array(talon.prefix(tricks.count)) }
        return declarer == nil ? [] : talon
    }

    var turn: Turn? {
        guard !isOver else { return nil }
        switch stage {
        case .bidding:
            return auction.bidder.map { Turn(player: $0, hand: $0) }
        case .discard, .contract:
            return declarer.map { Turn(player: $0, hand: $0) }
        case .whist:
            let seat = defenders[whistAnswers.count % 2]
            return Turn(player: seat, hand: seat)
        case .playStyle:
            return Turn(player: whisters[0], hand: whisters[0])
        case .play:
            guard let hand = tricks.last?.nextSeat else { return nil }
            let whisterPlaysIt = playStyle == .open && hand != declarer
            return Turn(player: whisterPlaysIt ? whisters[0] : hand, hand: hand)
        case .gameOver:
            return nil
        }
    }

    var legalMoves: [Move] {
        guard let turn else { return [] }
        switch stage {
        case .bidding:
            return auction.legalBids.map(Move.bid)
        case .discard:
            let held = cards[turn.hand]
            return held.indices.flatMap { first in
                held[(first + 1)...].map { Move.discard(held[first], $0) }
            }
        case .contract:
            return Contract.all.filter { $0 >= winningContract }.map(Move.nameContract)
        case .whist:
            return legalAnswers.map(Move.answer)
        case .playStyle:
            return [.choose(.open), .choose(.closed)]
        case .play:
            return playableCards(from: cards[turn.hand]).map(Move.play)
        case .gameOver:
            return []
        }
    }

    private var winningContract: Contract {
        guard case .contract(let contract)? = auction.highest?.bid else {
            preconditionFailure("A contract is named only after a contract bid has won")
        }
        return contract
    }

    private var legalAnswers: [WhistAnswer] {
        let firstPassed = whistAnswers.count == 1 && whistAnswers[0].answer == .pass
        return firstPassed && namedLevel <= 7 ? [.whist, .halfWhist] : [.pass, .whist]
    }

    private var namedLevel: Int {
        if case .contract(let contract)? = kind { contract.level } else { 0 }
    }

    private func playableCards(from held: [Card]) -> [Card] {
        guard let suit = tricks.last?.suit else { return held }
        let following = held.filter { $0.suit == suit }
        if !following.isEmpty { return following }
        let trumps = held.filter { $0.suit == kind?.trump }
        return trumps.isEmpty ? held : trumps
    }

    /// Applies a move that is already known to be legal.
    mutating func apply(_ move: Move) {
        guard let turn else { return }
        switch move {
        case .bid(let bid):
            auction.add(bid, by: turn.player)
            if auction.isOver { finishBidding() }
        case .discard(let first, let second):
            cards[turn.hand].removeAll { $0 == first || $0 == second }
            discard = [first, second]
            if kind == .misere { startPlay() } else { stage = .contract }
        case .nameContract(let contract):
            kind = .contract(contract)
            stage = .whist
        case .answer(let answer):
            whistAnswers.append(WhistRecord(seat: turn.player, answer: answer))
            settleWhist()
        case .choose(let style):
            playStyle = style
            startPlay()
        case .play(let card):
            play(card, from: turn.hand)
        }
    }

    private mutating func finishBidding() {
        guard let winner = auction.highest else {
            kind = .allPass
            startPlay()
            return
        }
        declarer = winner.seat
        if winner.bid == .misere { kind = .misere }
        cards[winner.seat] = (cards[winner.seat] + talon).sorted()
        stage = .discard
    }

    private mutating func settleWhist() {
        guard whistAnswers.count >= 2, whistAnswers.last?.answer != .halfWhist else { return }
        whisters = whistAnswers.filter { $0.answer == .whist }.map(\.seat)
        switch whisters.count {
        case 0:
            isOver = true
        case 1:
            stage = .playStyle
        default:
            playStyle = .closed
            startPlay()
        }
    }

    private mutating func startPlay() {
        stage = .play
        startTrick(leader: firstHand)
    }

    private mutating func startTrick(leader: Seat) {
        let opensTalon = kind == .allPass && tricks.count < 2
        tricks.append(Trick(leader: leader, talonCard: opensTalon ? talon[tricks.count] : nil))
    }

    private mutating func play(_ card: Card, from seat: Seat) {
        cards[seat].removeAll { $0 == card }
        tricks[tricks.count - 1].plays.append(PlayedCard(seat: seat, card: card))
        guard let winner = tricks[tricks.count - 1].winner(trump: kind?.trump) else { return }
        trickCounts[winner] += 1
        if tricks.count == 10 {
            isOver = true
        } else {
            let firstHandLeads = kind == .allPass && tricks.count < 3
            startTrick(leader: firstHandLeads ? firstHand : winner)
        }
    }

    /// The outcome, or nil while the hand goes on.
    var result: HandResult? {
        guard isOver, let kind else { return nil }
        return HandResult(
            dealer: dealer, kind: kind, declarer: declarer, whistAnswers: whistAnswers,
            whisters: whisters, tricks: tricks, trickCounts: trickCounts
        )
    }
}
