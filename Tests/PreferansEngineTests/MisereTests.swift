import Testing
@testable import PreferansEngine

@Suite struct MisereTests {
    func misere(_ deal: Game, discard: String) throws -> Game {
        try deal.after(.bid(.misere), .bid(.pass), .bid(.pass), .discard(discard))
    }

    @Test func aMadeMisereWritesTenIntoThePool() throws {
        let game = try misere(Deals.low(), discard: "- - 9 9").playedOut { $0[.south] == 0 }
        #expect(game.score.pools == SeatMap(10, 0, 0))
        #expect(game.score.mountains == SeatMap(repeating: 0))
        #expect(game.score.whists == Score().whists)
        #expect(game.finishedHands[0].tricks.count == 10)
    }

    @Test(arguments: [1, 3, 5])
    func eachTrickTakenWritesTenOnTheMountain(tricks: Int) throws {
        let game = try misere(Deals.even(), discard: "7 9 - -").playedOut { $0[.south] == tricks }
        #expect(game.score.pools == SeatMap(repeating: 0))
        #expect(game.score.mountains == SeatMap(10 * tricks, 0, 0))
        #expect(game.score.whists == Score().whists)
    }

    @Test func nobodyWhistsAndTheDefendersHandsOpenBeforeTheFirstLead() throws {
        let bidWon = try Deals.even().after(.bid(.misere), .bid(.pass), .bid(.pass))
        for seat in Seat.allCases { #expect(bidWon.view(for: seat).openHands.isEmpty) }

        let game = try bidWon.after(.discard("7 9 - -"))
        #expect(game.stage == .play && game.hand.tricks[0].plays.isEmpty)
        let west = cards("9J QKA 8JQ JQ")
        let east = cards("8T TJ 9TA 8TK")
        #expect(game.view(for: .south).openHands == [.west: west, .east: east])
        #expect(game.view(for: .west).openHands == [.east: east])
        #expect(game.view(for: .east).openHands == [.west: west])
    }

    @Test func eachDefenderPlaysTheirOwnCards() throws {
        var game = try misere(Deals.even(), discard: "7 9 - -")
        for seat in [Seat.south, .west, .east] {
            #expect(game.turn == Turn(player: seat, hand: seat))
            try game.make(#require(game.choices.first))
        }
    }

    @Test func misereHasNoTrumps() throws {
        var game = try misere(Deals.voidInClubs(), discard: "- 7 7 -")
        try game.make(.play(Card(.queen, .clubs)))
        #expect(game.cardChoices.count == 10)
    }

    @Test func theFirstHandLeadsWhenAnotherPlayerDeclaresMisere() throws {
        let game = try Deals.even().after(.bid(.pass), .bid(.pass), .bid(.misere), .discard("7 9 - -"))
        #expect(game.hand.declarer == .east)
        #expect(game.turn?.player == .south)
    }
}
