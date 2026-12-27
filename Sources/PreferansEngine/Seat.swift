/// The three seats in clockwise order.
public enum Seat: Int, CaseIterable, Hashable, Sendable {
    case south, west, east

    /// The next seat clockwise.
    public var next: Seat { Seat(rawValue: (rawValue + 1) % 3)! }

    /// The three seats clockwise, this one first.
    public var clockwise: [Seat] { [self, next, next.next] }
}

/// One value for each seat.
public struct SeatMap<Value> {
    private var values: [Value]

    public init(repeating value: Value) {
        values = [value, value, value]
    }

    public init(_ south: Value, _ west: Value, _ east: Value) {
        values = [south, west, east]
    }

    public subscript(seat: Seat) -> Value {
        get { values[seat.rawValue] }
        set { values[seat.rawValue] = newValue }
    }

    /// The values in seat order: south, west, east.
    public var inSeatOrder: [Value] { values }

    public func map<Other>(_ transform: (Value) -> Other) -> SeatMap<Other> {
        SeatMap<Other>(transform(values[0]), transform(values[1]), transform(values[2]))
    }
}

extension SeatMap: Equatable where Value: Equatable {}
extension SeatMap: Hashable where Value: Hashable {}
extension SeatMap: Sendable where Value: Sendable {}
