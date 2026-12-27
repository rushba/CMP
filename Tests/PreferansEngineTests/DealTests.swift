import Testing
@testable import PreferansEngine

@Suite struct DealTests {
    @Test(arguments: 0..<50 as Range<UInt64>)
    func aDealHoldsEveryCardOnce(seed: UInt64) {
        let hand = Game(seed: seed).hand
        for seat in Seat.allCases { #expect(hand.cards[seat].count == 10) }
        #expect(hand.talon.count == 2)
        let all = hand.cards.inSeatOrder.flatMap { $0 } + hand.talon
        #expect(all.sorted() == Card.deck)
        #expect(Set(all).count == 32)
    }

    @Test func theSameSeedGivesTheSameGame() throws {
        var first = Game(seed: 77)
        var second = Game(seed: 77)
        #expect(first == second)
        for _ in 0..<3 {
            try first.make(.bid(.pass), .bid(.pass), .bid(.pass))
            try second.make(.bid(.pass), .bid(.pass), .bid(.pass))
            first = try first.playedOut(seed: 5)
            second = try second.playedOut(seed: 5)
            #expect(first == second)
        }
        #expect(first.finishedHands.count == 3)
        #expect(Game(seed: 78).hand != Game(seed: 77).hand)
    }

    @Test func seed42IsFixedCardByCard() {
        let hand = Game(seed: 42).hand
        #expect(hand.dealer == .west)
        #expect(hand.cards[.south] == cards("89K 8Q 7Q 8JQ"))
        #expect(hand.cards[.west] == cards("JQ 7JKA 9T 7A"))
        #expect(hand.cards[.east] == cards("7A 9T 8JK 9TK"))
        #expect(hand.talon == [Card(.ace, .diamonds), Card(.ten, .spades)])
    }

    @Test func theSeedPicksEveryDealer() {
        #expect(Set((0..<30).map { Game(seed: $0).hand.dealer }) == Set(Seat.allCases))
    }

    @Test func theFirstHandSitsLeftOfTheDealerAndTheDealMovesClockwise() throws {
        #expect(Seat.south.clockwise == [.south, .west, .east])
        var game = Game(seed: 3)
        for _ in 0..<4 {
            let dealer = game.hand.dealer
            #expect(game.turn?.player == dealer.next)
            try game.make(.bid(.pass), .bid(.pass), .bid(.pass))
            game = try game.playedOut(seed: 1)
            #expect(game.hand.dealer == dealer.next)
        }
    }

    @Test func thePoolSizeIsTenUnlessGiven() {
        #expect(Game(seed: 1).poolSize == 10)
        #expect(Game(seed: 1, poolSize: 1).poolSize == 1)
        #expect(Game(seed: 1, poolSize: 33).view(for: .west).poolSize == 33)
    }
}
