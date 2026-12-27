import Testing
@testable import PreferansEngine

@Suite struct ContractTests {
    /// South has won with this bid and thrown the talon cards away.
    func named(_ level: Int, _ strain: Strain = .spades) throws -> Game {
        try Deals.even().after(
            .bid(level, strain), .bid(.pass), .bid(.pass), .discard("7 9 - -"), .name(level, strain)
        )
    }

    @Test func theDeclarerTakesTheShownTalonAndDiscardsTwo() throws {
        var game = try Deals.even().after(.bid(6, .spades), .bid(.pass), .bid(.pass))
        for seat in Seat.allCases { #expect(game.view(for: seat).talon == cards("7 9 - -")) }
        #expect(game.view(for: .south).hand.count == 12)
        #expect(game.choices.count == 66)
        try game.make(.discard("- 87 - -"))
        #expect(game.view(for: .south).hand == cards("7QKA 9 7K 79A"))
        #expect(game.stage == .contract)
    }

    @Test func aContractBelowTheWinningBidIsRefused() throws {
        var game = try Deals.even().after(
            .bid(7, .clubs), .bid(.pass), .bid(.pass), .discard("7 9 - -")
        )
        let before = game
        #expect(throws: MoveError.illegalMove) { try game.apply(.name(7, .spades), by: .south) }
        #expect(throws: MoveError.illegalMove) { try game.apply(.name(6, .noTrump), by: .south) }
        #expect(game == before)
        #expect(game.choices == Contract.all.filter { $0 >= contract(7, .clubs) }.map(Move.nameContract))
        try game.make(.name(8, .hearts))
        #expect(game.hand.kind == .contract(contract(8, .hearts)))
        #expect(game.turn?.player == .west)
    }

    @Test(arguments: [6, 7])
    func onSixAndSevenTheSecondDefenderCannotPassAfterAPass(level: Int) throws {
        var game = try named(level)
        #expect(game.choices == [.answer(.pass), .answer(.whist)])
        try game.make(.answer(.pass))
        #expect(game.turn?.player == .east)
        #expect(game.choices == [.answer(.whist), .answer(.halfWhist)])
        try game.make(.answer(.whist))
        #expect(game.stage == .playStyle && game.turn?.player == .east)
    }

    @Test func theSecondDefenderMayPassAfterAWhist() throws {
        var game = try named(6)
        try game.make(.answer(.whist))
        #expect(game.choices == [.answer(.pass), .answer(.whist)])
        try game.make(.answer(.pass))
        #expect(game.stage == .playStyle && game.turn?.player == .west)
        #expect(game.choices == [.choose(.open), .choose(.closed)])
    }

    @Test func afterHalfWhistTheFirstDefenderMayWhistAlone() throws {
        var game = try named(6)
        try game.make(.answer(.pass), .answer(.halfWhist))
        #expect(game.turn?.player == .west)
        #expect(game.choices == [.answer(.pass), .answer(.whist)])
        try game.make(.answer(.whist))
        #expect(game.stage == .playStyle && game.turn?.player == .west)
        #expect(game.hand.whisters == [.west])
        let result = try game.after(.choose(.open)).playedOut(seed: 1)
        #expect(result.score.whists[.west][.south] > 0)
        #expect(result.finishedHands[0].trickCounts[.south] < 6 || result.score.whists[.east][.south] == 0)
    }

    @Test(arguments: [6, 7])
    func afterHalfWhistASecondPassEndsTheHand(level: Int) throws {
        let game = try named(level).after(.answer(.pass), .answer(.halfWhist), .answer(.pass))
        #expect(game.finishedHands.count == 1 && game.finishedHands[0].tricks.isEmpty)
        #expect(game.stage == .bidding && game.hand.dealer == .south)
        #expect(game.score.pools == SeatMap(level == 6 ? 2 : 4, 0, 0))
        #expect(game.score.whists[.east][.south] == 4)
        #expect(game.score.whists[.west][.south] == 0)
        #expect(game.score.mountains == SeatMap(repeating: 0))
    }

    @Test(arguments: Strain.allCases)
    func whistOnAnySixIsVoluntaryAlsoOnSpades(strain: Strain) throws {
        let game = try named(6, strain)
        #expect(game.choices.contains(.answer(.pass)))
        #expect(try game.after(.answer(.pass)).choices.contains(.answer(.halfWhist)))
    }

    @Test(arguments: [8, 9, 10])
    func fromEightEachDefenderWhistsOrPasses(level: Int) throws {
        let game = try named(level)
        #expect(game.choices == [.answer(.pass), .answer(.whist)])
        #expect(try game.after(.answer(.pass)).choices == [.answer(.pass), .answer(.whist)])
        #expect(try game.after(.answer(.whist)).choices == [.answer(.pass), .answer(.whist)])
        #expect(try game.after(.answer(.pass), .answer(.whist)).stage == .playStyle)
        #expect(try game.after(.answer(.pass), .answer(.pass)).finishedHands.count == 1)
    }

    @Test func twoWhistersPlayClosed() throws {
        let game = try named(6).after(.answer(.whist), .answer(.whist))
        #expect(game.stage == .play)
        #expect(game.view(for: .south).playStyle == .closed)
        for seat in Seat.allCases { #expect(game.view(for: seat).openHands.isEmpty) }
    }

    @Test func aSingleWhisterOpensTheDefendersHandsBeforeTheFirstLead() throws {
        let ready = try named(6).after(.answer(.whist), .answer(.pass))
        for seat in Seat.allCases { #expect(ready.view(for: seat).openHands.isEmpty) }

        let open = try ready.after(.choose(.open))
        #expect(open.turn == Turn(player: .south, hand: .south))
        #expect(open.hand.tricks[0].plays.isEmpty)
        let west = cards("9J QKA 8JQ JQ")
        let east = cards("8T TJ 9TA 8TK")
        #expect(open.view(for: .south).openHands == [.west: west, .east: east])
        #expect(open.view(for: .west).openHands == [.east: east])
        #expect(open.view(for: .east).openHands == [.west: west])

        let closed = try ready.after(.choose(.closed))
        for seat in Seat.allCases { #expect(closed.view(for: seat).openHands.isEmpty) }
    }
}
