import Testing
@testable import PreferansEngine

@Suite struct FullGameTests {
    static let seeds: ClosedRange<UInt64> = 1...24
    static let handLimit = 100

    struct Unfinished: Error {}

    func play(seed: UInt64, poolSize: Int = 10) throws -> Game {
        var game = Game(seed: seed, poolSize: poolSize)
        while let turn = game.turn {
            guard game.finishedHands.count < Self.handLimit else { throw Unfinished() }
            let view = game.view(for: turn.player)
            let move = SimplePlayer().move(for: view)
            #expect(view.legalMoves.contains(move))
            try game.apply(move, by: turn.player)
        }
        return game
    }

    @Test(arguments: seeds)
    func aGameEndsWithFullPoolsAndSumsToZero(seed: UInt64) throws {
        let game = try play(seed: seed)
        #expect(game.isOver && game.stage == .gameOver)
        #expect(game.score.pools == SeatMap(repeating: 10))
        #expect(try #require(game.settlement).inSeatOrder.reduce(0, +) == 0)
        #expect(try play(seed: seed) == game)
    }

    @Test(arguments: [1, 3, 25])
    func otherPoolSizes(poolSize: Int) throws {
        let game = try play(seed: 7, poolSize: poolSize)
        #expect(game.score.pools == SeatMap(repeating: poolSize))
        #expect(try #require(game.settlement).inSeatOrder.reduce(0, +) == 0)
    }

    @Test func theGamesHoldEveryKindOfHand() throws {
        var made = 0, failed = 0, miseres = 0, allPasses = 0
        for seed in Self.seeds {
            for hand in try play(seed: seed).finishedHands {
                switch hand.kind {
                case .allPass: allPasses += 1
                case .misere: miseres += 1
                case .contract(let contract):
                    guard let declarer = hand.declarer, !hand.tricks.isEmpty else { continue }
                    if hand.trickCounts[declarer] >= contract.level { made += 1 } else { failed += 1 }
                }
            }
        }
        #expect(made > 0 && failed > 0 && miseres > 0 && allPasses > 0,
                "made \(made), failed \(failed), misere \(miseres), all-pass \(allPasses)")
    }
}
