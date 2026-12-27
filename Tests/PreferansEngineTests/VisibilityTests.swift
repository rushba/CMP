import Foundation
import Testing
@testable import PreferansEngine

/// Each test compares two games that differ only in the seed and in cards the viewer may not see.
@Suite struct VisibilityTests {
    let base = Deals.even(seed: 1)

    func deal(south: String, west: String, east: String, talon: String = "7 9 - -") -> Game {
        .dealt(south: south, west: west, east: east, talon: talon, seed: 999)
    }

    /// South and east have swapped cards that west cannot see.
    var southAndEastSwapped: Game {
        deal(south: "AKQ JT K7 A97", west: "J9 AKQ QJ8 QJ", east: "T8 87 AT9 KT8")
    }

    /// West and east have swapped cards that south cannot see.
    var defendersSwapped: Game {
        deal(south: "AKQ 87 K7 A97", west: "J9 JTQ QJ8 QJ", east: "T8 AK AT9 KT8")
    }

    func expectEqualViews(_ first: Game, _ second: Game, for seat: Seat) {
        #expect(first != second)
        #expect(first.hand != second.hand)
        #expect(first.view(for: seat) == second.view(for: seat))
    }

    @Test func bidding() throws {
        let talonSwapped = deal(south: "7KQ 87 K7 A97", west: "J9 AKQ QJ8 QJ", east: "T8 JT AT9 KT8", talon: "A 9 - -")
        for moves in [[], [Move.bid(6, .spades)], [.bid(.pass), .bid(6, .clubs)]] {
            var first = base
            var others = [southAndEastSwapped, talonSwapped]
            for move in moves {
                try first.make(move)
                for index in others.indices { try others[index].make(move) }
            }
            for other in others { expectEqualViews(first, other, for: .west) }
            #expect(first.view(for: .west).talon.isEmpty)
        }
        expectEqualViews(base, defendersSwapped, for: .south)
    }

    @Test func afterTheDiscard() throws {
        let toDiscard: [Move] = [.bid(6, .spades), .bid(.pass), .bid(.pass)]
        var first = base, swapped = southAndEastSwapped, otherDiscard = base, other = defendersSwapped
        for move in toDiscard {
            try first.make(move)
            try swapped.make(move)
            try otherDiscard.make(move)
            try other.make(move)
        }
        expectEqualViews(first, swapped, for: .west)
        try first.make(.discard("7 9 - -"))
        try swapped.make(.discard("7 9 - -"))
        try other.make(.discard("7 9 - -"))
        try otherDiscard.make(.discard("- - 7 7"))
        expectEqualViews(first, swapped, for: .west)
        expectEqualViews(first, otherDiscard, for: .west)
        expectEqualViews(first, otherDiscard, for: .east)
        expectEqualViews(first, other, for: .south)

        #expect(first.view(for: .south).discard == cards("7 9 - -"))
        #expect(first.view(for: .west).discard.isEmpty && first.view(for: .east).discard.isEmpty)
        #expect(first.view(for: .west).talon == cards("7 9 - -"))
    }

    /// Plays a 6 of spades with the same moves in both games up to the third trick.
    func inPlay(_ game: Game, discard: String, answers: [Move]) throws -> Game {
        var game = try game.after(.bid(6, .spades), .bid(.pass), .bid(.pass), .discard(discard), .name(6, .spades))
        for answer in answers { try game.make(answer) }
        return game
    }

    @Test func closedPlay() throws {
        for answers in [[Move.answer(.whist), .answer(.whist)], [.answer(.whist), .answer(.pass), .choose(.closed)]] {
            var first = try inPlay(base, discard: "7 9 - -", answers: answers)
            var second = try inPlay(southAndEastSwapped, discard: "7 9 - -", answers: answers)
            var third = try inPlay(base, discard: "- 87 - -", answers: answers)
            var fourth = try inPlay(defendersSwapped, discard: "7 9 - -", answers: answers)
            let played: [Card] = [
                Card(.ace, .spades), Card(.nine, .spades), Card(.eight, .spades),
                Card(.seven, .diamonds), Card(.eight, .diamonds), Card(.nine, .diamonds),
            ]
            for card in played {
                expectEqualViews(first, second, for: .west)
                expectEqualViews(first, third, for: .west)
                expectEqualViews(first, third, for: .east)
                expectEqualViews(first, fourth, for: .south)
                try first.make(.play(card))
                try second.make(.play(card))
                try third.make(.play(card))
                try fourth.make(.play(card))
            }
            expectEqualViews(first, second, for: .west)
        }
    }

    @Test func openPlay() throws {
        let answers: [Move] = [.answer(.whist), .answer(.pass), .choose(.open)]
        var first = try inPlay(base, discard: "7 9 - -", answers: answers)
        var second = try inPlay(base, discard: "- 87 - -", answers: answers)
        for card in [Card(.seven, .diamonds), Card(.eight, .diamonds), Card(.ace, .diamonds)] {
            expectEqualViews(first, second, for: .west)
            expectEqualViews(first, second, for: .east)
            try first.make(.play(card))
            try second.make(.play(card))
        }
        for seat in [Seat.west, .east] { #expect(first.view(for: seat).openHands[.south] == nil) }
        #expect(first.view(for: .south).openHands.count == 2)
    }

    @Test func misere() throws {
        let bids: [Move] = [.bid(.misere), .bid(.pass), .bid(.pass)]
        var first = base, second = base, third = defendersSwapped
        for move in bids {
            try first.make(move)
            try second.make(move)
            try third.make(move)
        }
        expectEqualViews(first, third, for: .south)
        try first.make(.discard("7 9 - -"))
        try second.make(.discard("- 87 - -"))
        for card in [Card(.seven, .diamonds), Card(.eight, .diamonds), Card(.ace, .diamonds)] {
            expectEqualViews(first, second, for: .west)
            expectEqualViews(first, second, for: .east)
            try first.make(.play(card))
            try second.make(.play(card))
        }
        for seat in [Seat.west, .east] { #expect(first.view(for: seat).openHands[.south] == nil) }
    }

    @Test func allPass() throws {
        // The second talon card has changed places with a card of south.
        var first = base, second = southAndEastSwapped
        var third = deal(south: "AKQ 97 K7 A97", west: "J9 AKQ QJ8 QJ", east: "T8 JT AT9 KT8", talon: "7 8 - -")
        for _ in 0..<3 {
            try first.make(.bid(.pass))
            try second.make(.bid(.pass))
            try third.make(.bid(.pass))
        }
        for card in [Card(.ace, .spades), Card(.nine, .spades)] {
            expectEqualViews(first, second, for: .west)
            expectEqualViews(first, third, for: .west)
            expectEqualViews(first, third, for: .east)
            #expect(first.view(for: .west).talon == cards("7 - - -"))
            #expect(first.view(for: .west).openHands.isEmpty)
            try first.make(.play(card))
            try second.make(.play(card))
            try third.make(.play(card))
        }
        try first.make(.play(Card(.eight, .spades)))
        try second.make(.play(Card(.eight, .spades)))
        expectEqualViews(first, second, for: .west)
        #expect(first.view(for: .west).talon == cards("7 9 - -"))
    }

    @Test func theViewHoldsNoSeed() {
        let seed: UInt64 = 0xDEAD_BEEF_1234_5678
        let view = Game(seed: seed).view(for: .south)
        let text = String(reflecting: view).lowercased()
        for secret in ["seed", "generator", String(seed)] { #expect(text.range(of: secret) == nil) }
        #expect(Deals.even(seed: 1).view(for: .south) == Deals.even(seed: 2).view(for: .south))
    }

    @Test(arguments: 1...4 as ClosedRange<UInt64>)
    func onlyThePlayerWhoDecidesGetsLegalMoves(seed: UInt64) throws {
        var game = Game(seed: seed, poolSize: 4)
        while let turn = game.turn {
            for seat in Seat.allCases {
                #expect(game.view(for: seat).legalMoves.isEmpty == (seat != turn.player))
            }
            try game.make(SimplePlayer().move(for: game.view(for: turn.player)))
        }
        for seat in Seat.allCases { #expect(game.view(for: seat).legalMoves.isEmpty) }
    }
}
