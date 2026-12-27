import Testing
@testable import PreferansEngine

@Suite struct ScoringTests {
    /// South declares; west answers first, then east.
    struct Case: CustomTestStringConvertible, Sendable {
        let level: Int
        let whisters: [Seat]
        let tricks: SeatMap<Int>
        var pool = 0
        let mountains: SeatMap<Int>
        /// The whists west and east write on south.
        let whists: (west: Int, east: Int)

        var testDescription: String {
            "\(level), whisters \(whisters), tricks \(tricks.inSeatOrder)"
        }
    }

    static let both: [Seat] = [.west, .east]

    static let made: [Case] = [
        Case(level: 6, whisters: both, tricks: SeatMap(6, 2, 2), pool: 2, mountains: SeatMap(0, 0, 0), whists: (4, 4)),
        Case(level: 6, whisters: [.west], tricks: SeatMap(6, 1, 3), pool: 2, mountains: SeatMap(0, 0, 0), whists: (8, 0)),
        Case(level: 7, whisters: both, tricks: SeatMap(7, 2, 1), pool: 4, mountains: SeatMap(0, 0, 0), whists: (8, 4)),
        Case(level: 7, whisters: [.east], tricks: SeatMap(8, 1, 1), pool: 4, mountains: SeatMap(0, 0, 0), whists: (0, 8)),
        Case(level: 8, whisters: both, tricks: SeatMap(8, 1, 1), pool: 6, mountains: SeatMap(0, 0, 0), whists: (6, 6)),
        Case(level: 8, whisters: both, tricks: SeatMap(9, 1, 0), pool: 6, mountains: SeatMap(0, 0, 0), whists: (6, 0)),
        Case(level: 8, whisters: [.west], tricks: SeatMap(8, 0, 2), pool: 6, mountains: SeatMap(0, 0, 0), whists: (12, 0)),
        Case(level: 9, whisters: both, tricks: SeatMap(9, 0, 1), pool: 8, mountains: SeatMap(0, 0, 0), whists: (0, 8)),
        Case(level: 9, whisters: [.east], tricks: SeatMap(9, 1, 0), pool: 8, mountains: SeatMap(0, 0, 0), whists: (0, 8)),
    ]

    static let failedContract: [Case] = [
        Case(level: 6, whisters: both, tricks: SeatMap(5, 3, 2), mountains: SeatMap(2, 0, 0), whists: (8, 6)),
        Case(level: 6, whisters: [.east], tricks: SeatMap(5, 2, 3), mountains: SeatMap(2, 0, 0), whists: (2, 12)),
        Case(level: 7, whisters: both, tricks: SeatMap(6, 2, 2), mountains: SeatMap(4, 0, 0), whists: (12, 12)),
        Case(level: 7, whisters: [.west], tricks: SeatMap(6, 2, 2), mountains: SeatMap(4, 0, 0), whists: (20, 4)),
        Case(level: 8, whisters: both, tricks: SeatMap(7, 3, 0), mountains: SeatMap(6, 0, 0), whists: (24, 6)),
        Case(level: 8, whisters: [.east], tricks: SeatMap(7, 2, 1), mountains: SeatMap(6, 0, 0), whists: (6, 24)),
        Case(level: 9, whisters: both, tricks: SeatMap(8, 1, 1), mountains: SeatMap(8, 0, 0), whists: (16, 16)),
        Case(level: 9, whisters: [.west], tricks: SeatMap(7, 1, 2), mountains: SeatMap(16, 0, 0), whists: (40, 16)),
        Case(level: 10, whisters: both, tricks: SeatMap(9, 1, 0), mountains: SeatMap(10, 0, 0), whists: (20, 10)),
        Case(level: 10, whisters: [.east], tricks: SeatMap(8, 1, 1), mountains: SeatMap(20, 0, 0), whists: (20, 40)),
    ]

    static let failedWhist: [Case] = [
        Case(level: 6, whisters: both, tricks: SeatMap(7, 3, 0), pool: 2, mountains: SeatMap(0, 0, 2), whists: (6, 0)),
        Case(level: 6, whisters: both, tricks: SeatMap(7, 1, 2), pool: 2, mountains: SeatMap(0, 2, 0), whists: (2, 4)),
        Case(level: 6, whisters: both, tricks: SeatMap(8, 1, 1), pool: 2, mountains: SeatMap(0, 2, 2), whists: (2, 2)),
        Case(level: 6, whisters: both, tricks: SeatMap(8, 0, 2), pool: 2, mountains: SeatMap(0, 4, 0), whists: (0, 4)),
        Case(level: 6, whisters: both, tricks: SeatMap(9, 1, 0), pool: 2, mountains: SeatMap(0, 2, 4), whists: (2, 0)),
        Case(level: 6, whisters: [.west], tricks: SeatMap(7, 1, 2), pool: 2, mountains: SeatMap(0, 2, 0), whists: (6, 0)),
        Case(level: 6, whisters: [.east], tricks: SeatMap(8, 1, 1), pool: 2, mountains: SeatMap(0, 0, 4), whists: (0, 4)),
        Case(level: 7, whisters: both, tricks: SeatMap(9, 1, 0), pool: 4, mountains: SeatMap(0, 0, 4), whists: (4, 0)),
        Case(level: 7, whisters: both, tricks: SeatMap(9, 0, 1), pool: 4, mountains: SeatMap(0, 4, 0), whists: (0, 4)),
        Case(level: 7, whisters: [.east], tricks: SeatMap(9, 1, 0), pool: 4, mountains: SeatMap(0, 0, 4), whists: (0, 4)),
        Case(level: 7, whisters: both, tricks: SeatMap(10, 0, 0), pool: 4, mountains: SeatMap(0, 4, 4), whists: (0, 0)),
        Case(level: 8, whisters: both, tricks: SeatMap(10, 0, 0), pool: 6, mountains: SeatMap(0, 0, 6), whists: (0, 0)),
        Case(level: 8, whisters: [.west], tricks: SeatMap(10, 0, 0), pool: 6, mountains: SeatMap(0, 6, 0), whists: (0, 0)),
        Case(level: 9, whisters: both, tricks: SeatMap(10, 0, 0), pool: 8, mountains: SeatMap(0, 0, 8), whists: (0, 0)),
        Case(level: 10, whisters: both, tricks: SeatMap(10, 0, 0), pool: 10, mountains: SeatMap(0, 0, 10), whists: (0, 0)),
        Case(level: 10, whisters: [.west], tricks: SeatMap(10, 0, 0), pool: 10, mountains: SeatMap(0, 10, 0), whists: (0, 0)),
    ]

    static let coveredWhist: [Case] = [
        Case(level: 6, whisters: both, tricks: SeatMap(6, 4, 0), pool: 2, mountains: SeatMap(0, 0, 0), whists: (8, 0)),
        Case(level: 6, whisters: both, tricks: SeatMap(6, 1, 3), pool: 2, mountains: SeatMap(0, 0, 0), whists: (2, 6)),
        Case(level: 7, whisters: both, tricks: SeatMap(8, 0, 2), pool: 4, mountains: SeatMap(0, 0, 0), whists: (0, 8)),
    ]

    @Test(arguments: made) func aMadeContract(_ example: Case) throws { try check(example) }
    @Test(arguments: failedContract) func aFailedContract(_ example: Case) throws { try check(example) }
    @Test(arguments: failedWhist) func aFailedWhist(_ example: Case) throws { try check(example) }
    @Test(arguments: coveredWhist) func anExtraTrickCoversTheOtherWhister(_ example: Case) throws { try check(example) }

    /// Plays the whole hand through the game and compares the score sheet.
    func check(_ example: Case) throws {
        let (deal, discard) = switch example.tricks[.south] {
        case 10: (Deals.strong(), "- 7 7 -")
        case 9: (Deals.nearlyStrong(), "- - 7 7")
        case 8: (Deals.nearlyStrong(), "- - A7 -")
        default: (Deals.voidInClubs(), "- 7 7 -")
        }
        var game = try deal.after(
            .bid(example.level, .spades), .bid(.pass), .bid(.pass),
            .discard(discard), .name(example.level, .spades)
        )
        for seat in Self.both {
            let answer: WhistAnswer = example.whisters.contains(seat) ? .whist : .pass
            try game.apply(.answer(answer), by: seat)
        }
        if example.whisters.count == 1 { try game.make(.choose(.open)) }
        game = try game.playedOut { $0 == example.tricks }

        #expect(game.score.pools == SeatMap(example.pool, 0, 0))
        #expect(game.score.mountains == example.mountains)
        #expect(game.score.whists == SeatMap(
            SeatMap(0, 0, 0), SeatMap(example.whists.west, 0, 0), SeatMap(example.whists.east, 0, 0)
        ))
    }

    @Test(arguments: [(8, 6), (9, 8), (10, 10)])
    func nobodyWhisting(level: Int, price: Int) throws {
        let game = try Deals.even().after(
            .bid(level, .spades), .bid(.pass), .bid(.pass), .discard("7 9 - -"), .name(level, .spades),
            .answer(.pass), .answer(.pass)
        )
        #expect(game.score.pools == SeatMap(price, 0, 0))
        #expect(game.score.mountains == SeatMap(repeating: 0))
        #expect(game.score.whists == Score().whists)
        #expect(game.finishedHands[0].tricks.isEmpty)
    }

    @Test func theNamedContractSetsThePriceNotTheBid() throws {
        let game = try Deals.even().after(
            .bid(6, .spades), .bid(.pass), .bid(.pass), .discard("7 9 - -"), .name(8, .clubs),
            .answer(.pass), .answer(.pass)
        )
        #expect(game.score.pools == SeatMap(6, 0, 0))
    }
}
