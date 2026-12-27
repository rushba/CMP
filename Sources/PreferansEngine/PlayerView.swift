/// Everything one player may know at this moment, and nothing more.
public struct PlayerView: Hashable, Sendable {
    public let seat: Seat
    public let poolSize: Int
    /// The number of this hand in the game, from 1.
    public let handNumber: Int
    public let dealer: Seat
    public let stage: Stage
    public let turn: Turn?
    /// The player's own cards, sorted.
    public let hand: [Card]
    /// The other players' cards that lie open on the table.
    public let openHands: [Seat: [Card]]
    public let bids: [BidRecord]
    public let declarer: Seat?
    /// Nil until the contract is named; a misere and an all-pass hand are known after the bidding.
    public let kind: HandKind?
    /// The talon cards that have been shown to all.
    public let talon: [Card]
    /// The two cards this player threw away as the declarer.
    public let discard: [Card]
    public let whistAnswers: [WhistRecord]
    public let playStyle: PlayStyle?
    /// The tricks of this hand; the last one may be incomplete.
    public let tricks: [Trick]
    public let trickCounts: SeatMap<Int>
    public let score: Score
    /// The final results in whists when the game is over.
    public let settlement: SeatMap<Int>?
    /// Empty when another player decides.
    public let legalMoves: [Move]
}

extension Game {
    public func view(for seat: Seat) -> PlayerView {
        let turn = turn
        let openSeats = hand.openSeats.filter { $0 != seat }
        return PlayerView(
            seat: seat,
            poolSize: poolSize,
            handNumber: finishedHands.count + (isOver ? 0 : 1),
            dealer: hand.dealer,
            stage: stage,
            turn: turn,
            hand: hand.cards[seat],
            openHands: Dictionary(uniqueKeysWithValues: openSeats.map { ($0, hand.cards[$0]) }),
            bids: hand.auction.records,
            declarer: hand.declarer,
            kind: hand.kind,
            talon: hand.shownTalon,
            discard: seat == hand.declarer ? hand.discard : [],
            whistAnswers: hand.whistAnswers,
            playStyle: hand.playStyle,
            tricks: hand.tricks,
            trickCounts: hand.trickCounts,
            score: score,
            settlement: settlement,
            legalMoves: turn?.player == seat ? hand.legalMoves : []
        )
    }
}
