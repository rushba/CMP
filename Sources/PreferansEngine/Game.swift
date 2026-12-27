/// One full game of Sochi Preferans for three players, from the first deal to the settlement.
public struct Game: Equatable, Sendable {
    /// The points each player's pool must reach.
    public let poolSize: Int
    public private(set) var score = Score()
    /// The hands that are over, oldest first.
    public private(set) var finishedHands: [HandResult] = []
    private(set) var hand: Hand
    private var generator: SeededGenerator

    /// - Parameter poolSize: must be positive.
    public init(seed: UInt64, poolSize: Int = 10) {
        precondition(poolSize > 0, "The pool size must be positive")
        self.poolSize = poolSize
        generator = SeededGenerator(seed: seed)
        let dealer = Seat.allCases[generator.next(below: 3)]
        hand = Hand(dealer: dealer, shuffled: generator.shuffled(Card.deck))
    }

    /// A game that starts from a given deal and score.
    init(seed: UInt64, poolSize: Int, firstDeal: Hand, score: Score = Score()) {
        self.poolSize = poolSize
        self.score = score
        generator = SeededGenerator(seed: seed)
        hand = firstDeal
    }

    public var isOver: Bool { Seat.allCases.allSatisfy { score.pools[$0] == poolSize } }

    public var stage: Stage { isOver ? .gameOver : hand.stage }

    /// Who decides now and which hand the card comes from; nil when the game is over.
    public var turn: Turn? { isOver ? nil : hand.turn }

    /// The final results in whists, or nil while the game goes on.
    public var settlement: SeatMap<Int>? { isOver ? score.settlement : nil }

    /// Makes a move for a seat; a refused move throws and changes nothing.
    public mutating func apply(_ move: Move, by seat: Seat) throws(MoveError) {
        guard let turn else { throw .gameIsOver }
        guard seat == turn.player else { throw .notYourTurn }
        guard move.stage == stage else { throw .wrongStage }
        let move = move.normalised
        guard hand.legalMoves.contains(move) else { throw .illegalMove }

        hand.apply(move)
        guard let result = hand.result else { return }
        score.write(result, poolSize: poolSize)
        finishedHands.append(result)
        if !isOver {
            hand = Hand(dealer: hand.dealer.next, shuffled: generator.shuffled(Card.deck))
        }
    }
}
