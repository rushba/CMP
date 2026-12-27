@testable import PreferansEngine

/// A plain player for the full-game tests: it knows only its `PlayerView`.
struct SimplePlayer {
    func move(for view: PlayerView) -> Move {
        switch view.stage {
        case .bidding: bid(view)
        case .discard: discard(view)
        case .contract: nameContract(view)
        case .whist: answer(view)
        case .playStyle: .choose(view.hand.count { $0.suit == .hearts } > 2 ? .closed : .open)
        case .play, .gameOver: play(view)
        }
    }

    private func bid(_ view: PlayerView) -> Move {
        if view.legalMoves.contains(.bid(.misere)), risk(view.hand) <= 1 { return .bid(.misere) }
        let affordable = view.legalMoves.first { move in
            guard case .bid(.contract(let contract)) = move else { return false }
            return strength(view.hand, contract.strain) + 1 >= Double(contract.level)
        }
        return affordable ?? .bid(.pass)
    }

    private func discard(_ view: PlayerView) -> Move {
        func rest(_ move: Move) -> [Card] {
            guard case .discard(let first, let second) = move else { return view.hand }
            return view.hand.filter { $0 != first && $0 != second }
        }
        if view.kind == .misere {
            return view.legalMoves.min { risk(rest($0)) < risk(rest($1)) }!
        }
        func best(_ move: Move) -> Double { Strain.allCases.map { strength(rest(move), $0) }.max()! }
        return view.legalMoves.max { best($0) < best($1) }!
    }

    private func nameContract(_ view: PlayerView) -> Move {
        func margin(_ move: Move) -> Double {
            guard case .nameContract(let contract) = move else { return -100 }
            let spare = strength(view.hand, contract.strain) - Double(contract.level)
            return spare < 0 ? 10 * spare : -spare
        }
        return view.legalMoves.max { margin($0) < margin($1) }!
    }

    private func answer(_ view: PlayerView) -> Move {
        guard case .contract(let contract)? = view.kind else { return view.legalMoves[0] }
        let tricks = strength(view.hand, .noTrump)
        let wish: Move = .answer(tricks >= (contract.level < 8 ? 2 : 1) ? .whist : .pass)
        return view.legalMoves.contains(wish) ? wish : .answer(.halfWhist)
    }

    private func play(_ view: PlayerView) -> Move {
        let cards = view.legalMoves.compactMap { move -> Card? in
            if case .play(let card) = move { card } else { nil }
        }.sorted { $0.rank.rawValue < $1.rank.rawValue }
        let avoidsTricks = view.kind == .allPass || (view.kind == .misere && view.seat == view.declarer)
        guard let trick = view.tricks.last, let suit = trick.suit else {
            return .play(avoidsTricks || view.kind == .misere ? cards.first! : cards.last!)
        }
        let trump = view.kind?.trump
        func power(_ card: Card) -> Int {
            card.suit == trump ? 100 + card.rank.rawValue : card.suit == suit ? card.rank.rawValue : 0
        }
        let highest = trick.plays.map { power($0.card) }.max() ?? 0
        if avoidsTricks { return .play(cards.last { power($0) < highest } ?? cards.first!) }
        if view.kind == .misere { return .play(cards.first!) }
        return .play(cards.first { power($0) > highest } ?? cards.first!)
    }

    /// A rough number of tricks for this hand.
    private func strength(_ hand: [Card], _ strain: Strain) -> Double {
        Suit.allCases.reduce(0) { total, suit in
            let ranks = Set(hand.filter { $0.suit == suit }.map(\.rank))
            let small = suit == strain.trump ? Double(max(0, ranks.count - 3)) : 0
            let ace = ranks.contains(.ace) ? 1.0 : 0
            let king = ranks.contains(.king) ? (ranks.count > 1 ? 0.8 : 0.3) : 0
            let queen = ranks.contains(.queen) && ranks.count > 2 ? 0.5 : 0
            return total + small + ace + king + queen
        }
    }

    /// The cards that may be forced to take a trick in a misere.
    private func risk(_ hand: [Card]) -> Int {
        Suit.allCases.reduce(0) { total, suit in
            let ranks = hand.filter { $0.suit == suit }.map(\.rank.rawValue).sorted()
            return total + ranks.enumerated().count { $0.element > 7 + 2 * $0.offset }
        }
    }
}
