import Testing
@testable import PreferansEngine

@Suite struct IllegalMoveTests {
    func expectRefused(_ move: Move, by seat: Seat, as error: MoveError, in game: Game) {
        var copy = game
        #expect(throws: error) { try copy.apply(move, by: seat) }
        #expect(copy == game)
    }

    /// One game at each stage; south decides in the first three, west in the next two.
    func stages() throws -> [Game] {
        var games = [Deals.even()]
        let moves: [[Move]] = [
            [.bid(7, .clubs), .bid(.pass), .bid(.pass)], [.discard("7 9 - -")], [.name(7, .clubs)],
            [.answer(.whist), .answer(.pass)], [.choose(.open)],
        ]
        for step in moves {
            var game = games[games.count - 1]
            for move in step { try game.make(move) }
            games.append(game)
        }
        return games
    }

    @Test func aWrongPlayer() throws {
        for game in try stages() {
            let player = try #require(game.turn).player
            for seat in Seat.allCases where seat != player {
                expectRefused(game.choices[0], by: seat, as: .notYourTurn, in: game)
            }
        }
    }

    @Test func aWrongStage() throws {
        let games = try stages()
        #expect(games.map(\.stage) == [.bidding, .discard, .contract, .whist, .playStyle, .play])
        for game in games {
            let player = try #require(game.turn).player
            for other in games where other.stage != game.stage {
                expectRefused(other.choices[0], by: player, as: .wrongStage, in: game)
            }
        }
    }

    @Test func anIllegalBid() throws {
        let game = try Deals.even().after(.bid(7, .clubs))
        expectRefused(.bid(7, .clubs), by: .west, as: .illegalMove, in: game)
        expectRefused(.bid(6, .noTrump), by: .west, as: .illegalMove, in: game)
        let overNine = try Deals.even().after(.bid(9, .spades))
        expectRefused(.bid(.misere), by: .west, as: .illegalMove, in: overNine)
        let afterMisere = try Deals.even().after(.bid(.misere), .bid(9, .spades), .bid(.pass))
        expectRefused(.bid(10, .noTrump), by: .south, as: .illegalMove, in: afterMisere)
    }

    @Test func anIllegalDiscard() throws {
        let game = try stages()[1]
        let seven = Card(.seven, .spades)
        expectRefused(.discard(seven, seven), by: .south, as: .illegalMove, in: game)
        expectRefused(.discard(seven, Card(.jack, .spades)), by: .south, as: .illegalMove, in: game)
    }

    @Test func theDiscardMayComeInAnyOrder() throws {
        let game = try stages()[1]
        let seven = Card(.seven, .spades), nine = Card(.nine, .clubs)
        #expect(try game.after(.discard(seven, nine)) == game.after(.discard(nine, seven)))
    }

    @Test func anIllegalContract() throws {
        expectRefused(.name(7, .spades), by: .south, as: .illegalMove, in: try stages()[2])
    }

    @Test func anIllegalWhistAnswer() throws {
        let game = try stages()[3]
        expectRefused(.answer(.halfWhist), by: .west, as: .illegalMove, in: game)
        expectRefused(.answer(.pass), by: .east, as: .illegalMove, in: try game.after(.answer(.pass)))
        expectRefused(.answer(.halfWhist), by: .east, as: .illegalMove, in: try game.after(.answer(.whist)))
        let half = try game.after(.answer(.pass), .answer(.halfWhist))
        expectRefused(.answer(.halfWhist), by: .west, as: .illegalMove, in: half)
    }

    @Test func anIllegalCard() throws {
        let game = try stages()[5]
        expectRefused(.play(Card(.jack, .spades)), by: .south, as: .illegalMove, in: game)
        expectRefused(.play(Card(.seven, .spades)), by: .south, as: .illegalMove, in: game)
        let led = try game.after(.play(Card(.seven, .diamonds)))
        expectRefused(.play(Card(.nine, .spades)), by: .west, as: .illegalMove, in: led)
        let passersTurn = try led.after(.play(Card(.eight, .diamonds)))
        expectRefused(.play(Card(.ace, .clubs)), by: .west, as: .illegalMove, in: passersTurn)
        expectRefused(.play(Card(.ace, .diamonds)), by: .east, as: .notYourTurn, in: passersTurn)
    }

    @Test func anyMoveAfterTheEnd() throws {
        var score = Score()
        score.pools = SeatMap(10, 10, 10)
        let game = Deals.even(poolSize: 10, score: score)
        expectRefused(.bid(.pass), by: .south, as: .gameIsOver, in: game)
    }
}
