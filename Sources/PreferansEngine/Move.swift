public enum WhistAnswer: Hashable, Sendable {
    case pass, whist, halfWhist
}

public struct WhistRecord: Hashable, Sendable {
    public let seat: Seat
    public let answer: WhistAnswer
}

public enum PlayStyle: Hashable, Sendable {
    /// Both defenders' hands lie open and the whister plays them both.
    case open
    case closed
}

public enum Move: Hashable, Sendable {
    case bid(Bid)
    /// The two cards may come in any order.
    case discard(Card, Card)
    case nameContract(Contract)
    case answer(WhistAnswer)
    case choose(PlayStyle)
    case play(Card)

    var stage: Stage {
        switch self {
        case .bid: .bidding
        case .discard: .discard
        case .nameContract: .contract
        case .answer: .whist
        case .choose: .playStyle
        case .play: .play
        }
    }

    /// The same move in the form that `legalMoves` uses.
    var normalised: Move {
        if case .discard(let first, let second) = self, second < first { return .discard(second, first) }
        return self
    }
}

/// What the game waits for.
public enum Stage: Hashable, Sendable {
    case bidding, discard, contract, whist, playStyle, play, gameOver
}

public struct Turn: Hashable, Sendable {
    /// The player who decides.
    public let player: Seat
    /// The hand the card comes from; it differs from `player` only in open whist.
    public let hand: Seat
}

public enum MoveError: Error, Hashable, Sendable {
    case gameIsOver
    case notYourTurn
    case wrongStage
    case illegalMove
}
