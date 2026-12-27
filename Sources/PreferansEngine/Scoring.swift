/// The score sheet of the three players.
public struct Score: Hashable, Sendable {
    public internal(set) var pools = SeatMap(repeating: 0)
    public internal(set) var mountains = SeatMap(repeating: 0)
    /// `whists[writer][debtor]`: the whists one player has written on another.
    public internal(set) var whists = SeatMap(repeating: SeatMap(repeating: 0))

    mutating func write(_ hand: HandResult, poolSize: Int) {
        switch hand.kind {
        case .allPass:
            writeAllPass(hand, poolSize: poolSize)
        case .misere:
            guard let declarer = hand.declarer else { return }
            let tricks = hand.trickCounts[declarer]
            if tricks == 0 {
                addToPool(10, of: declarer, poolSize: poolSize)
            } else {
                mountains[declarer] += 10 * tricks
            }
        case .contract(let contract):
            guard let declarer = hand.declarer else { return }
            writeContract(contract, by: declarer, hand, poolSize: poolSize)
        }
    }

    private mutating func writeAllPass(_ hand: HandResult, poolSize: Int) {
        let lowest = hand.trickCounts.inSeatOrder.min() ?? 0
        for seat in hand.dealer.next.clockwise {
            mountains[seat] += hand.trickCounts[seat] - lowest
            if hand.trickCounts[seat] == 0 { addToPool(1, of: seat, poolSize: poolSize) }
        }
    }

    private mutating func writeContract(
        _ contract: Contract, by declarer: Seat, _ hand: HandResult, poolSize: Int
    ) {
        let price = contract.price
        guard !hand.whisters.isEmpty else {
            addToPool(price, of: declarer, poolSize: poolSize)
            for record in hand.whistAnswers where record.answer == .halfWhist {
                whists[record.seat][declarer] += 4
            }
            return
        }

        let defenders = declarer.clockwise.dropFirst()
        let missing = contract.level - hand.trickCounts[declarer]
        if missing > 0 {
            mountains[declarer] += price * missing
            for defender in defenders { whists[defender][declarer] += price * missing }
        } else {
            addToPool(price, of: declarer, poolSize: poolSize)
        }

        let defenceTricks = 10 - hand.trickCounts[declarer]
        let shortOfNorm = max(0, contract.defenceNorm - defenceTricks)
        if hand.whisters.count == 1 {
            let whister = hand.whisters[0]
            whists[whister][declarer] += price * defenceTricks
            mountains[whister] += price * shortOfNorm
            return
        }
        for whister in hand.whisters {
            whists[whister][declarer] += price * hand.trickCounts[whister]
        }
        if contract.level >= 8 {
            mountains[hand.whisters[1]] += price * shortOfNorm
        } else {
            // One whister's extra tricks cover the other's missing ones, so nobody answers for more than the total.
            let ownNorm = contract.defenceNorm / 2
            for whister in hand.whisters {
                let ownMissing = max(0, ownNorm - hand.trickCounts[whister])
                mountains[whister] += price * min(ownMissing, shortOfNorm)
            }
        }
    }

    /// Writes points into a pool; points above a full pool help the open pools for whists.
    mutating func addToPool(_ points: Int, of giver: Seat, poolSize: Int) {
        let own = min(points, poolSize - pools[giver])
        pools[giver] += own
        var rest = points - own
        while rest > 0 {
            var receiver: Seat?
            for seat in giver.clockwise.dropFirst() where pools[seat] < poolSize {
                if receiver.map({ pools[seat] > pools[$0] }) ?? true { receiver = seat }
            }
            guard let receiver else { break }
            let help = min(rest, poolSize - pools[receiver])
            pools[receiver] += help
            whists[giver][receiver] += 10 * help
            rest -= help
        }
        mountains[giver] -= rest
    }
}
