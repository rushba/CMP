import Testing
@testable import PreferansEngine

@Suite struct SettlementTests {
    func score(pools: SeatMap<Int>, mountains: SeatMap<Int> = SeatMap(repeating: 0)) -> Score {
        var score = Score()
        score.pools = pools
        score.mountains = mountains
        return score
    }

    /// South makes a contract of this level because nobody whists.
    func southScores(_ level: Int, from score: Score) throws -> Game {
        try Deals.even(poolSize: 10, score: score).after(
            .bid(level, .spades), .bid(.pass), .bid(.pass), .discard("7 9 - -"), .name(level, .spades),
            .answer(.pass), .answer(.pass)
        )
    }

    @Test func pointsAboveAFullPoolHelpOnePool() throws {
        let game = try southScores(8, from: score(pools: SeatMap(7, 2, 5)))
        #expect(game.score.pools == SeatMap(10, 2, 8))
        #expect(game.score.whists == SeatMap(SeatMap(0, 0, 30), SeatMap(0, 0, 0), SeatMap(0, 0, 0)))
        #expect(game.score.mountains == SeatMap(repeating: 0))
        #expect(!game.isOver && game.settlement == nil)
        #expect(game.stage == .bidding)
    }

    @Test func equalOpenPoolsAreHelpedClockwiseFromTheGiver() throws {
        let fromSouth = try southScores(8, from: score(pools: SeatMap(10, 3, 3)))
        #expect(fromSouth.score.pools == SeatMap(10, 9, 3))
        var fromWest = score(pools: SeatMap(3, 10, 3))
        fromWest.addToPool(2, of: .west, poolSize: 10)
        #expect(fromWest.pools == SeatMap(3, 10, 5))
        #expect(fromWest.whists[.west] == SeatMap(0, 0, 20))
    }

    @Test func theRestHelpsTheOtherPool() throws {
        let game = try southScores(9, from: score(pools: SeatMap(10, 1, 7)))
        #expect(game.score.pools == SeatMap(10, 6, 10))
        #expect(game.score.whists[.south] == SeatMap(0, 50, 30))
        #expect(!game.isOver)
    }

    @Test func theLastRestComesOffTheGiversOwnMountain() throws {
        let game = try southScores(10, from: score(pools: SeatMap(10, 9, 7), mountains: SeatMap(2, 5, 5)))
        #expect(game.score.pools == SeatMap(10, 10, 10))
        #expect(game.score.whists[.south] == SeatMap(0, 10, 30))
        #expect(game.score.mountains == SeatMap(-4, 5, 5))
        #expect(game.isOver && game.stage == .gameOver && game.turn == nil)
        // Mountains average 2: south +60, the others -30; then the whists.
        #expect(game.settlement == SeatMap(100, -40, -60))
        #expect(game.view(for: .east).settlement == game.settlement)
    }

    @Test func theGameEndsOnlyWhenAllThreePoolsAreFull() throws {
        let twoFull = try southScores(8, from: score(pools: SeatMap(4, 10, 9)))
        #expect(twoFull.score.pools == SeatMap(10, 10, 9))
        #expect(!twoFull.isOver)
        let allFull = try southScores(8, from: score(pools: SeatMap(4, 10, 10)))
        #expect(allFull.isOver)
        #expect(allFull.finishedHands.count == 1)
    }

    @Test func aMisereAlsoHelpsOtherPools() throws {
        let game = try Deals.low(poolSize: 10, score: score(pools: SeatMap(5, 4, 6)))
            .after(.bid(.misere), .bid(.pass), .bid(.pass), .discard("- - 9 9"))
            .playedOut { $0[.south] == 0 }
        #expect(game.score.pools == SeatMap(10, 5, 10))
        #expect(game.score.whists[.south] == SeatMap(0, 10, 40))
    }

    @Test func theAllPassPointAlsoHelpsAnotherPool() throws {
        let game = try Deals.low(poolSize: 10, score: score(pools: SeatMap(10, 4, 6)))
            .after(.bid(.pass), .bid(.pass), .bid(.pass))
            .playedOut { $0[.south] == 0 && $0[.east] > 0 }
        #expect(game.score.pools == SeatMap(10, 4, 7))
        #expect(game.score.whists[.south] == SeatMap(0, 0, 10))
    }

    @Test func theWorkedExample() {
        var example = score(pools: SeatMap(10, 10, 10), mountains: SeatMap(4, 12, 2))
        example.whists[.south][.west] = 30
        example.whists[.west][.east] = 12
        example.whists[.east][.south] = 16
        #expect(example.settlement == SeatMap(34, -78, 44))
    }

    @Test func unequalPoolsAreSettledFromTheirAverage() {
        #expect(score(pools: SeatMap(10, 7, 4)).settlement == SeatMap(30, 0, -30))
    }

    @Test func leftOverWhistsGoToTheLowestMountains() {
        let pools = SeatMap(repeating: 10)
        #expect(score(pools: pools, mountains: SeatMap(1, 0, 0)).settlement == SeatMap(-7, 4, 3))
        #expect(score(pools: pools, mountains: SeatMap(2, 0, 0)).settlement == SeatMap(-14, 7, 7))
        #expect(score(pools: pools, mountains: SeatMap(1, 1, 0)).settlement == SeatMap(-3, -4, 7))
        #expect(score(pools: pools, mountains: SeatMap(-1, 0, 0)).settlement == SeatMap(7, -3, -4))
    }

    @Test func everySettlementSumsToZero() {
        for south in -4...4 {
            for west in -4...4 {
                for east in -4...4 {
                    var sheet = score(pools: SeatMap(10, 8, 9), mountains: SeatMap(south, west, east))
                    sheet.whists[.west][.south] = 17
                    #expect(sheet.settlement.inSeatOrder.reduce(0, +) == 0)
                }
            }
        }
    }
}
