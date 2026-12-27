import Testing
@testable import PreferansEngine

/// Reads "AK T9 - 7": spades, clubs, diamonds, hearts, with T for ten and - for a void.
func cards(_ text: String) -> [Card] {
    let ranks: [Character: Rank] = [
        "7": .seven, "8": .eight, "9": .nine, "T": .ten, "J": .jack, "Q": .queen, "K": .king, "A": .ace,
    ]
    let suits = text.split(separator: " ")
    precondition(suits.count == 4, "A hand needs four suits: \(text)")
    return zip(Suit.allCases, suits).flatMap { suit, held in
        held.filter { $0 != "-" }.map { Card(ranks[$0]!, suit) }
    }
}

func contract(_ level: Int, _ strain: Strain) -> Contract { Contract(level, strain)! }

extension Move {
    static func bid(_ level: Int, _ strain: Strain) -> Move { .bid(.contract(contract(level, strain))) }
    static func name(_ level: Int, _ strain: Strain) -> Move { .nameContract(contract(level, strain)) }
    static func discard(_ text: String) -> Move {
        let pair = cards(text)
        return .discard(pair[0], pair[1])
    }
}

extension Game {
    /// A game that starts from a given deal; with east as the dealer, south is the first hand.
    static func dealt(
        south: String, west: String, east: String, talon: String,
        dealer: Seat = .east, poolSize: Int = 20, score: Score = Score(), seed: UInt64 = 1
    ) -> Game {
        let hands = SeatMap(cards(south), cards(west), cards(east))
        let all = hands.inSeatOrder.flatMap { $0 } + cards(talon)
        precondition(all.count == 32 && Set(all).count == 32, "The deal must hold every card once")
        precondition(hands.inSeatOrder.allSatisfy { $0.count == 10 }, "Each hand must hold ten cards")
        let deal = Hand(dealer: dealer, cards: hands, talon: cards(talon))
        return Game(seed: seed, poolSize: poolSize, firstDeal: deal, score: score)
    }

    /// Makes the moves in order, each by the player whose turn it is.
    mutating func make(_ moves: Move...) throws {
        for move in moves { try apply(move, by: #require(turn).player) }
    }

    func after(_ moves: Move...) throws -> Game {
        var game = self
        for move in moves { try game.apply(move, by: #require(game.turn).player) }
        return game
    }

    /// Plays every card of this hand at random but legally.
    func playedOut(seed: UInt64) throws -> Game {
        var game = self
        var random = SeededGenerator(seed: seed)
        while game.stage == .play, game.finishedHands.count == finishedHands.count {
            let moves = game.hand.legalMoves
            try game.make(moves[random.next(below: moves.count)])
        }
        return game
    }

    /// Plays this hand by legal moves so that south, west and east take these tricks.
    func playedOut(tricks south: Int, _ west: Int, _ east: Int) throws -> Game {
        try playedOut { $0 == SeatMap(south, west, east) }
    }

    func playedOut(until isWanted: (SeatMap<Int>) -> Bool) throws -> Game {
        for seed in 0..<3000 as Range<UInt64> {
            let game = try playedOut(seed: seed)
            if let counts = game.finishedHands.last?.trickCounts, isWanted(counts) { return game }
        }
        throw NoSuchPlay()
    }

    struct NoSuchPlay: Error {}

    /// The legal moves of the player who decides, read through the player's own view.
    var choices: [Move] { turn.map { view(for: $0.player).legalMoves } ?? [] }

    var bidChoices: [Bid] {
        choices.compactMap { if case .bid(let bid) = $0 { bid } else { nil } }
    }

    var cardChoices: [Card] {
        choices.compactMap { if case .play(let card) = $0 { card } else { nil } }
    }
}

enum Deals {
    /// An ordinary deal with every suit in every hand; south is the first hand.
    static func even(poolSize: Int = 20, score: Score = Score(), seed: UInt64 = 1) -> Game {
        .dealt(south: "AKQ 87 K7 A97", west: "J9 AKQ QJ8 QJ", east: "T8 JT AT9 KT8", talon: "7 9 - -",
               poolSize: poolSize, score: score, seed: seed)
    }

    /// South holds all eight spades and two aces.
    static func strong(poolSize: Int = 20, score: Score = Score()) -> Game {
        .dealt(south: "AKQJT987 A A -", west: "- KQJ KQJ KQJT", east: "- T98 T98 A987", talon: "- 7 7 -",
               poolSize: poolSize, score: score)
    }

    /// South holds all eight spades and takes eight or nine tricks: the discard decides.
    static func nearlyStrong() -> Game {
        .dealt(south: "AKQJT987 7 A -", west: "- AJ9 KJ9 AQT8", east: "- KQT8 QT8 KJ9", talon: "- - 7 7")
    }

    /// South holds only low cards and can lose every trick.
    static func low(poolSize: Int = 20, score: Score = Score()) -> Game {
        .dealt(south: "987 987 87 87", west: "AKQ JT AK QJT", east: "JT AKQ QJT AK", talon: "- - 9 9",
               poolSize: poolSize, score: score)
    }

    /// West holds no clubs.
    static func voidInClubs() -> Game {
        .dealt(south: "AKQ AKQ AK 87", west: "JT98 - QJT KQJ", east: "7 JT98 98 AT9", talon: "- 7 7 -")
    }
}
