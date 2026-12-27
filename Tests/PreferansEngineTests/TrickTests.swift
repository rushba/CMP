import Testing
@testable import PreferansEngine

@Suite struct TrickTests {
    /// South plays the contract with two whisters and leads.
    func closed(_ deal: Game, _ level: Int, _ strain: Strain, discard: String) throws -> Game {
        try deal.after(
            .bid(level, strain), .bid(.pass), .bid(.pass), .discard(discard), .name(level, strain),
            .answer(.whist), .answer(.whist)
        )
    }

    @Test func aPlayerFollowsSuitWithAnyCardOfIt() throws {
        var game = try closed(Deals.even(), 6, .spades, discard: "7 9 - -")
        #expect(game.turn?.player == .south)
        #expect(game.cardChoices.count == 10)
        try game.make(.play(Card(.seven, .diamonds)))
        #expect(game.cardChoices == cards("- - 8JQ -"))
        try game.make(.play(Card(.queen, .diamonds)))
        #expect(game.cardChoices == cards("- - 9TA -"))
        try game.make(.play(Card(.nine, .diamonds)))
        #expect(game.hand.trickCounts == SeatMap(0, 1, 0))
        #expect(game.turn == Turn(player: .west, hand: .west))
    }

    @Test func aVoidPlayerMustTrumpAndTheTrumpWins() throws {
        var game = try closed(Deals.voidInClubs(), 6, .spades, discard: "- 7 7 -")
        try game.make(.play(Card(.ace, .clubs)))
        #expect(game.cardChoices == cards("89TJ - - -"))
        try game.make(.play(Card(.eight, .spades)))
        #expect(game.cardChoices == cards("- 89TJ - -"))
        try game.make(.play(Card(.jack, .clubs)))
        #expect(game.hand.trickCounts == SeatMap(0, 1, 0))
    }

    @Test func aPlayerVoidInSuitAndTrumpPlaysAnyCard() throws {
        var game = try closed(Deals.strong(), 6, .spades, discard: "- 7 7 -")
        try game.make(.play(Card(.seven, .spades)))
        #expect(game.cardChoices.count == 10)
        try game.make(.play(Card(.king, .hearts)))
        #expect(game.cardChoices.count == 10)
        try game.make(.play(Card(.ace, .hearts)))
        #expect(game.hand.trickCounts == SeatMap(1, 0, 0))
    }

    @Test func withoutTrumpsTheHighestCardOfTheLedSuitWins() throws {
        var game = try closed(Deals.voidInClubs(), 6, .noTrump, discard: "- 7 7 -")
        try game.make(.play(Card(.queen, .clubs)))
        #expect(game.cardChoices.count == 10)
        try game.make(.play(Card(.king, .hearts)), .play(Card(.jack, .clubs)))
        #expect(game.hand.trickCounts == SeatMap(1, 0, 0))
        #expect(game.turn?.player == .south)
    }

    @Test func theHigherOfTwoTrumpsWins() {
        var trick = Trick(leader: .south)
        trick.plays = [
            PlayedCard(seat: .south, card: Card(.ace, .clubs)),
            PlayedCard(seat: .west, card: Card(.seven, .hearts)),
        ]
        #expect(trick.winner(trump: .hearts) == nil)
        trick.plays.append(PlayedCard(seat: .east, card: Card(.eight, .hearts)))
        #expect(trick.winner(trump: .hearts) == .east)
        #expect(trick.winner(trump: .spades) == .south)
        #expect(trick.winner(trump: nil) == .south)
    }

    @Test func inOpenPlayTheWhisterPlaysThePassersCards() throws {
        var game = try Deals.even().after(
            .bid(6, .spades), .bid(.pass), .bid(.pass), .discard("7 9 - -"), .name(6, .spades),
            .answer(.whist), .answer(.pass), .choose(.open), .play(Card(.seven, .diamonds))
        )
        #expect(game.turn == Turn(player: .west, hand: .west))
        try game.make(.play(Card(.eight, .diamonds)))
        #expect(game.turn == Turn(player: .west, hand: .east))
        #expect(game.view(for: .west).legalMoves == cards("- - 9TA -").map(Move.play))
        #expect(game.view(for: .east).legalMoves.isEmpty)
        #expect(throws: MoveError.notYourTurn) { try game.apply(.play(Card(.ace, .diamonds)), by: .east) }

        try game.apply(.play(Card(.ace, .diamonds)), by: .west)
        #expect(game.hand.trickCounts == SeatMap(0, 0, 1))
        #expect(game.turn == Turn(player: .west, hand: .east))
        #expect(game.cardChoices == cards("8T TJ 9T 8TK"))
        #expect(game.hand.tricks[0].plays.map(\.seat) == [.south, .west, .east])
    }

    @Test func inOpenPlayASecondDefenderWhoWhistsAlsoPlaysTheFirstOnesCards() throws {
        let game = try Deals.even().after(
            .bid(6, .spades), .bid(.pass), .bid(.pass), .discard("7 9 - -"), .name(6, .spades),
            .answer(.pass), .answer(.whist), .choose(.open), .play(Card(.seven, .diamonds))
        )
        #expect(game.turn == Turn(player: .east, hand: .west))
    }

    @Test func inClosedPlayThePasserPlaysTheirOwnCards() throws {
        let game = try Deals.even().after(
            .bid(6, .spades), .bid(.pass), .bid(.pass), .discard("7 9 - -"), .name(6, .spades),
            .answer(.whist), .answer(.pass), .choose(.closed),
            .play(Card(.seven, .diamonds)), .play(Card(.eight, .diamonds))
        )
        #expect(game.turn == Turn(player: .east, hand: .east))
    }

    @Test func theFirstHandLeadsAlsoWhenAnotherPlayerDeclares() throws {
        let game = try Deals.even().after(
            .bid(.pass), .bid(6, .clubs), .bid(.pass), .discard("7 9 - -"), .name(6, .clubs),
            .answer(.whist), .answer(.whist)
        )
        #expect(game.hand.declarer == .west)
        #expect(game.turn == Turn(player: .south, hand: .south))
    }

    @Test func aHandWithAWhisterGoesToTheLastTrick() throws {
        let game = try closed(Deals.even(), 6, .spades, discard: "7 9 - -").playedOut(seed: 9)
        #expect(game.finishedHands[0].tricks.count == 10)
        #expect(game.finishedHands[0].trickCounts.inSeatOrder.reduce(0, +) == 10)
        #expect(Set(game.finishedHands[0].tricks.flatMap { $0.plays.map(\.card) }).count == 30)
    }
}
