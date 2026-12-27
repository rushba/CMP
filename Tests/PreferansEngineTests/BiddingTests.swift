import Testing
@testable import PreferansEngine

@Suite struct BiddingTests {
    let start = Deals.even()

    @Test func bidsRiseFromSixSpadesToTenNoTrump() throws {
        #expect(Contract.all.count == 25)
        #expect(Contract.all.first == contract(6, .spades))
        #expect(Contract.all.last == contract(10, .noTrump))
        #expect(Contract.all == Contract.all.sorted())
        #expect(Contract.all.prefix(6).map(\.strain) == [.spades, .clubs, .diamonds, .hearts, .noTrump, .spades])
        #expect(Contract(5, .spades) == nil && Contract(11, .spades) == nil)
        #expect(start.bidChoices == [.pass, .misere] + Contract.all.map(Bid.contract))

        let game = try start.after(.bid(7, .diamonds))
        let higher = Contract.all.filter { $0 > contract(7, .diamonds) }.map(Bid.contract)
        #expect(game.bidChoices == [.pass, .misere] + higher)
    }

    @Test func theElderOfTwoBiddersMayHoldABid() throws {
        var game = try start.after(.bid(6, .spades), .bid(6, .clubs), .bid(.pass))
        #expect(game.turn?.player == .south)
        #expect(game.bidChoices.contains(.contract(contract(6, .clubs))))
        #expect(!game.bidChoices.contains(.contract(contract(6, .spades))))
        try game.make(.bid(6, .clubs))
        #expect(!game.bidChoices.contains(.contract(contract(6, .clubs))))
        try game.make(.bid(6, .diamonds), .bid(6, .diamonds), .bid(.pass))
        #expect(game.hand.declarer == .south)
        #expect(game.choices.count == 66)
    }

    @Test func theSecondHandHoldsAgainstTheThird() throws {
        let game = try start.after(.bid(.pass), .bid(6, .spades), .bid(6, .clubs))
        #expect(game.turn?.player == .west)
        #expect(game.bidChoices.contains(.contract(contract(6, .clubs))))
    }

    @Test func nobodyHoldsWhileThreeBid() throws {
        let game = try start.after(.bid(6, .spades), .bid(6, .clubs), .bid(6, .diamonds))
        #expect(!game.bidChoices.contains(.contract(contract(6, .diamonds))))
    }

    @Test func theYoungerOfTwoMustBidHigher() throws {
        let game = try start.after(.bid(.pass), .bid(6, .spades))
        #expect(!game.bidChoices.contains(.contract(contract(6, .spades))))
    }

    @Test func aPassIsFinal() throws {
        var game = try start.after(.bid(.pass), .bid(6, .spades), .bid(6, .clubs))
        #expect(game.turn?.player == .west)
        try game.make(.bid(7, .spades))
        #expect(game.turn?.player == .east)
        try game.make(.bid(.pass))
        #expect(game.stage == .discard)
        #expect(game.turn == Turn(player: .west, hand: .west))
    }

    @Test func theLastPlayerWinsWithOneBidAfterTwoPasses() throws {
        var game = try start.after(.bid(.pass), .bid(.pass))
        #expect(game.turn?.player == .east && game.stage == .bidding)
        try game.make(.bid(6, .spades))
        #expect(game.stage == .discard && game.hand.declarer == .east)
    }

    @Test func misereIsOnlyAFirstWord() throws {
        #expect(start.bidChoices.contains(.misere))
        let later = try start.after(.bid(6, .spades), .bid(6, .clubs), .bid(.pass))
        #expect(!later.bidChoices.contains(.misere))
    }

    @Test func misereBeatsAnEightAndLosesToANine() throws {
        #expect(try start.after(.bid(8, .noTrump)).bidChoices.contains(.misere))
        #expect(try !start.after(.bid(9, .spades)).bidChoices.contains(.misere))

        var game = try start.after(.bid(.misere))
        let nines = Contract.all.filter { $0.level >= 9 }.map(Bid.contract)
        #expect(game.bidChoices == [.pass] + nines)
        try game.make(.bid(9, .spades), .bid(.pass))
        #expect(game.turn?.player == .south)
        #expect(game.bidChoices == [.pass])
        try game.make(.bid(.pass))
        #expect(game.hand.declarer == .west)
        #expect(game.hand.kind == nil)
    }

    @Test func theWinnerOfAMisereMustPlayIt() throws {
        var game = try start.after(.bid(.misere), .bid(.pass), .bid(.pass))
        #expect(game.hand.kind == .misere && game.hand.declarer == .south)
        try game.make(.discard("7 9 - -"))
        #expect(game.stage == .play)
    }

    @Test func threePassesGiveAnAllPassHand() throws {
        let game = try start.after(.bid(.pass), .bid(.pass), .bid(.pass))
        #expect(game.hand.kind == .allPass && game.hand.declarer == nil)
        #expect(game.stage == .play)
        #expect(game.view(for: .west).bids.map(\.bid) == [.pass, .pass, .pass])
    }
}
