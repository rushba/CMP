import Testing
@testable import PreferansEngine

@Suite struct AllPassTests {
    func allPass(_ deal: Game) throws -> Game {
        try deal.after(.bid(.pass), .bid(.pass), .bid(.pass))
    }

    @Test func theFirstHandStartsThreeTricksAndThenTheWinnerLeads() throws {
        var game = try allPass(.dealt(
            south: "AKQ 87 K7 A97", west: "J9 AKQ QJ8 QJ", east: "T8 JT AT9 KT8", talon: "7 9 - -", dealer: .west
        ))
        // Trick 1: the talon opens spades; south wins.
        #expect(game.turn?.player == .east)
        #expect(game.view(for: .east).talon == cards("7 - - -"))
        #expect(game.cardChoices == cards("8T - - -"))
        try game.make(.play(Card(.eight, .spades)), .play(Card(.ace, .spades)), .play(Card(.nine, .spades)))
        #expect(game.hand.trickCounts == SeatMap(1, 0, 0))
        // Trick 2: the talon opens clubs; west wins.
        #expect(game.turn?.player == .east)
        #expect(game.view(for: .east).talon == cards("7 9 - -"))
        #expect(game.cardChoices == cards("- TJ - -"))
        try game.make(.play(Card(.ten, .clubs)), .play(Card(.eight, .clubs)), .play(Card(.ace, .clubs)))
        #expect(game.hand.trickCounts == SeatMap(1, 1, 0))
        // Trick 3: the first hand leads any card; west wins.
        #expect(game.turn?.player == .east)
        #expect(game.hand.tricks.last?.talonCard == nil)
        #expect(game.cardChoices.count == 8)
        try game.make(.play(Card(.ten, .diamonds)), .play(Card(.seven, .diamonds)), .play(Card(.queen, .diamonds)))
        // Trick 4: the winner leads.
        #expect(game.turn?.player == .west)
    }

    @Test func theTalonCardSetsTheSuitAndCannotWin() throws {
        let game = try allPass(.dealt(
            south: "KQ7 87 K7 A97", west: "J9 AKQ QJ8 QJ", east: "T8 JT AT9 KT8", talon: "A 9 - -"
        )).after(.play(Card(.seven, .spades)), .play(Card(.jack, .spades)), .play(Card(.ten, .spades)))
        #expect(game.hand.trickCounts == SeatMap(0, 1, 0))
    }

    @Test func aPlayerVoidInTheTalonSuitPlaysAnyCardAndCannotWin() throws {
        var game = try allPass(Deals.voidInClubs())
        try game.make(.play(Card(.queen, .clubs)))
        #expect(game.cardChoices.count == 10)
        try game.make(.play(Card(.king, .hearts)), .play(Card(.jack, .clubs)))
        #expect(game.hand.trickCounts == SeatMap(1, 0, 0))
    }

    @Test func tricksThreeFiveTwoWriteOneThreeZero() throws {
        let game = try allPass(Deals.even()).playedOut(tricks: 3, 5, 2)
        #expect(game.score.mountains == SeatMap(1, 3, 0))
        #expect(game.score.pools == SeatMap(repeating: 0))
        #expect(game.score.whists == Score().whists)
    }

    @Test func aPlayerWithNoTricksWritesOneIntoThePool() throws {
        let game = try allPass(Deals.low()).playedOut { $0[.south] == 0 && $0[.east] > 0 }
        let tricks = game.finishedHands[0].trickCounts
        #expect(game.score.pools == SeatMap(1, 0, 0))
        #expect(game.score.mountains == tricks)
    }

    @Test func aSecondAllPassHandStillCostsOne() throws {
        let first = try allPass(Deals.even()).playedOut(tricks: 3, 5, 2)
        let second = try allPass(first).playedOut { !$0.inSeatOrder.contains(0) }
        #expect(second.finishedHands.map(\.kind) == [.allPass, .allPass])
        let tricks = second.finishedHands[1].trickCounts
        let lowest = tricks.inSeatOrder.min()!
        for seat in Seat.allCases {
            #expect(second.score.mountains[seat] - first.score.mountains[seat] == tricks[seat] - lowest)
        }
    }

    @Test func biddingStartsFromSixSpadesAfterAnAllPassHand() throws {
        let game = try allPass(Deals.even()).playedOut(seed: 1)
        #expect(game.stage == .bidding)
        #expect(game.bidChoices == [.pass, .misere] + Contract.all.map(Bid.contract))
    }
}
