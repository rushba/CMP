# PreferansEngine

A Swift package that plays one full game of Preferans for three players by Sochi rules, from the first deal to the final settlement.

```sh
swift build
swift test
```

One test group runs alone with `swift test --filter BiddingTests`.

## Use

```swift
import PreferansEngine

var game = Game(seed: 42, poolSize: 10)
while let turn = game.turn {
    let view = game.view(for: turn.player)
    try game.apply(view.legalMoves[0], by: turn.player)
}
print(game.settlement!)
```

- `Game` is a value: a copy is a saved position. The same seed and the same moves give the same game.
- `turn` names the player who decides and the hand the card comes from. They differ only in open whist.
- `apply` throws a `MoveError` for an illegal move and leaves the game as it was.
- `view(for:)` gives only what that player may know.
