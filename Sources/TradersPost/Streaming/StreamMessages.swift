import Foundation

// MARK: lenient enums

/// A string enum that keeps a value this version does not know instead of failing: `.unrecognized("the_value")`.
public protocol LenientStringEnum: Sendable, Hashable, Codable, RawRepresentable where RawValue == String {
    init(rawValue: String)
}

extension LenientStringEnum {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.init(rawValue: container.decodeNil() ? "" : try container.decode(String.self))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

/// The state of one upstream connection of a stream, in a `status` message.
public enum StreamState: LenientStringEnum {
    case connecting, open, reconnecting, closed
    case unrecognized(String)

    public var rawValue: String {
        switch self {
        case .connecting: "connecting"
        case .open: "open"
        case .reconnecting: "reconnecting"
        case .closed: "closed"
        case let .unrecognized(value): value
        }
    }

    public init(rawValue: String) {
        switch rawValue {
        case "connecting": self = .connecting
        case "open": self = .open
        case "reconnecting": self = .reconnecting
        case "closed": self = .closed
        default: self = .unrecognized(rawValue)
        }
    }
}

/// Why an upstream connection failed.
public enum StreamFailureReason: LenientStringEnum {
    case authFailed, connectionLimit, insufficientSubscription, symbolLimit, misconfigured, invalidMessage, upstream, sessionUnavailable, accessRevoked
    case unrecognized(String)

    public var rawValue: String {
        switch self {
        case .authFailed: "auth_failed"
        case .connectionLimit: "connection_limit"
        case .insufficientSubscription: "insufficient_subscription"
        case .symbolLimit: "symbol_limit"
        case .misconfigured: "misconfigured"
        case .invalidMessage: "invalid_message"
        case .upstream: "upstream"
        case .sessionUnavailable: "session_unavailable"
        case .accessRevoked: "access_revoked"
        case let .unrecognized(value): value
        }
    }

    public init(rawValue: String) {
        switch rawValue {
        case "auth_failed": self = .authFailed
        case "connection_limit": self = .connectionLimit
        case "insufficient_subscription": self = .insufficientSubscription
        case "symbol_limit": self = .symbolLimit
        case "misconfigured": self = .misconfigured
        case "invalid_message": self = .invalidMessage
        case "upstream": self = .upstream
        case "session_unavailable": self = .sessionUnavailable
        case "access_revoked": self = .accessRevoked
        default: self = .unrecognized(rawValue)
        }
    }
}

/// What happened to an order, in an `order` message (and what `StreamSubscription.events` narrows to).
public enum StreamOrderEvent: LenientStringEnum {
    case created, updated, partiallyFilled, filled, canceled, rejected, expired, replaced
    case unrecognized(String)

    public var rawValue: String {
        switch self {
        case .created: "created"
        case .updated: "updated"
        case .partiallyFilled: "partially_filled"
        case .filled: "filled"
        case .canceled: "canceled"
        case .rejected: "rejected"
        case .expired: "expired"
        case .replaced: "replaced"
        case let .unrecognized(value): value
        }
    }

    public init(rawValue: String) {
        switch rawValue {
        case "created": self = .created
        case "updated": self = .updated
        case "partially_filled": self = .partiallyFilled
        case "filled": self = .filled
        case "canceled": self = .canceled
        case "rejected": self = .rejected
        case "expired": self = .expired
        case "replaced": self = .replaced
        default: self = .unrecognized(rawValue)
        }
    }
}

/// Why a snapshot was sent.
public enum StreamSnapshotReason: LenientStringEnum {
    case subscribe, upstreamReconnected, clientRequested, accessChanged
    case unrecognized(String)

    public var rawValue: String {
        switch self {
        case .subscribe: "subscribe"
        case .upstreamReconnected: "upstream_reconnected"
        case .clientRequested: "client_requested"
        case .accessChanged: "access_changed"
        case let .unrecognized(value): value
        }
    }

    public init(rawValue: String) {
        switch rawValue {
        case "subscribe": self = .subscribe
        case "upstream_reconnected": self = .upstreamReconnected
        case "client_requested": self = .clientRequested
        case "access_changed": self = .accessChanged
        default: self = .unrecognized(rawValue)
        }
    }
}

// MARK: shared pieces

/// An account of `hello`: the channels it carries on this endpoint.
public struct StreamHelloAccount: Sendable, Hashable, Codable {
    public let connectionAccountId: String
    public let mode: TradingMode
    public let brokerSlug: String
    public let platformBrokerSlug: String
    public let channels: [StreamChannel]

    enum CodingKeys: String, CodingKey {
        case connectionAccountId = "connection_account_id"
        case mode
        case brokerSlug = "broker_slug"
        case platformBrokerSlug = "platform_broker_slug"
        case channels
    }
}

/// A market data feed of TradersPost (`massive`, `traderspost`) a socket may take quotes and bars from.
public struct StreamHelloSource: Sendable, Hashable, Codable {
    public let source: String
    public let channels: [StreamChannel]
}

public struct StreamHelloLimits: Sendable, Hashable, Codable {
    public let maxSubscriptions: Int
    public let maxSymbols: Int
    public let maxMessageBytes: Int

    enum CodingKeys: String, CodingKey {
        case maxSubscriptions = "max_subscriptions"
        case maxSymbols = "max_symbols"
        case maxMessageBytes = "max_message_bytes"
    }
}

// MARK: messages

/// The first message of every connection.
public struct StreamHello: Sendable, Hashable, Codable {
    public let ts: Date
    public let sessionId: String
    /// When the session of this connection ends unless it is renewed (the client renews it before). Nil when the gateway's value is
    /// missing or cannot be read: nothing is renewed then, and the stream reconnects when the gateway closes the connection.
    public let expiresAt: Date?
    public let heartbeatIntervalMs: Int
    public let limits: StreamHelloLimits
    public let accounts: [StreamHelloAccount]
    public let sources: [StreamHelloSource]

    enum CodingKeys: String, CodingKey {
        case ts
        case sessionId = "session_id"
        case expiresAt = "expires_at"
        case heartbeatIntervalMs = "heartbeat_interval_ms"
        case limits, accounts, sources
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ts = try c.decode(Date.self, forKey: .ts)
        sessionId = try c.decode(String.self, forKey: .sessionId)
        expiresAt = try? c.decode(Date.self, forKey: .expiresAt)
        heartbeatIntervalMs = try c.decode(Int.self, forKey: .heartbeatIntervalMs)
        limits = try c.decode(StreamHelloLimits.self, forKey: .limits)
        accounts = try c.decodeIfPresent([StreamHelloAccount].self, forKey: .accounts) ?? []
        sources = try c.decodeIfPresent([StreamHelloSource].self, forKey: .sources) ?? []
    }
}

/// A symbol a `subscribe` did not take.
public struct StreamRejectedSymbol: Sendable, Hashable, Codable {
    public let symbol: String
    public let code: String
}

/// The answer to a `subscribe`: keep `subscriptionId` to change or stop the subscription.
public struct StreamSubscribed: Sendable, Hashable, Codable {
    public let ts: Date
    public let id: String
    public let subscriptionId: String
    public let channels: [StreamChannel]
    public let rejectedSymbols: [StreamRejectedSymbol]
    public let minIntervalMs: Int?

    enum CodingKeys: String, CodingKey {
        case ts, id, channels
        case subscriptionId = "subscription_id"
        case rejectedSymbols = "rejected_symbols"
        case minIntervalMs = "min_interval_ms"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ts = try c.decode(Date.self, forKey: .ts)
        id = try c.decode(String.self, forKey: .id)
        subscriptionId = try c.decode(String.self, forKey: .subscriptionId)
        channels = try c.decodeIfPresent([StreamChannel].self, forKey: .channels) ?? []
        rejectedSymbols = try c.decodeIfPresent([StreamRejectedSymbol].self, forKey: .rejectedSymbols) ?? []
        minIntervalMs = try c.decodeIfPresent(Int.self, forKey: .minIntervalMs)
    }
}

public struct StreamUnsubscribed: Sendable, Hashable, Codable {
    public let ts: Date
    /// The id of the `unsubscribe` that asked for it, absent when the server ended the subscription (no account left).
    public let id: String?
    public let subscriptionId: String

    enum CodingKeys: String, CodingKey {
        case ts, id
        case subscriptionId = "subscription_id"
    }
}

public struct StreamModified: Sendable, Hashable, Codable {
    public let ts: Date
    public let id: String
    public let subscriptionId: String
    public let rejectedSymbols: [StreamRejectedSymbol]

    enum CodingKeys: String, CodingKey {
        case ts, id
        case subscriptionId = "subscription_id"
        case rejectedSymbols = "rejected_symbols"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ts = try c.decode(Date.self, forKey: .ts)
        id = try c.decode(String.self, forKey: .id)
        subscriptionId = try c.decode(String.self, forKey: .subscriptionId)
        rejectedSymbols = try c.decodeIfPresent([StreamRejectedSymbol].self, forKey: .rejectedSymbols) ?? []
    }
}

/// The answer to a renewal: the session now ends at `expiresAt`.
public struct StreamReauthorized: Sendable, Hashable, Codable {
    public let ts: Date
    public let id: String?
    public let expiresAt: Date

    enum CodingKeys: String, CodingKey {
        case ts, id
        case expiresAt = "expires_at"
    }
}

public struct StreamPong: Sendable, Hashable, Codable {
    public let ts: Date?
    public let id: String?
}

/// An `error` message of the stream: a command was refused and the socket stays open.
public struct StreamErrorMessage: Sendable, Hashable, Codable {
    public struct Detail: Sendable, Hashable, Codable {
        public let field: String
        public let message: String
    }

    public let ts: Date?
    /// The id of the command it answers.
    public let id: String?
    public let code: String
    public let message: String
    public let errors: [Detail]

    enum CodingKeys: String, CodingKey { case ts, id, code, message, errors }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ts = try c.decodeIfPresent(Date.self, forKey: .ts)
        id = try c.decodeIfPresent(String.self, forKey: .id)
        code = try c.decode(String.self, forKey: .code)
        message = try c.decode(String.self, forKey: .message)
        errors = try c.decodeIfPresent([Detail].self, forKey: .errors) ?? []
    }
}

/// The server is about to close the connection. The client already waits `reconnectAfterMs` (and some jitter) before it connects again.
public struct StreamGoodbye: Sendable, Hashable, Codable {
    public let ts: Date?
    public let reason: String
    public let reconnectAfterMs: Int?

    enum CodingKeys: String, CodingKey {
        case ts, reason
        case reconnectAfterMs = "reconnect_after_ms"
    }
}

/// The accounts the credential may stream changed. It is about the whole connection: `subscriptions` is empty, and `context`, `channel`,
/// `event` and `occurredAt` are nil.
public struct StreamAccessChanged: Sendable, Hashable, Codable {
    public struct Removed: Sendable, Hashable, Codable {
        public let connectionAccountId: String
        public let mode: TradingMode
        public let reason: String

        enum CodingKeys: String, CodingKey {
            case connectionAccountId = "connection_account_id"
            case mode, reason
        }
    }

    public let ts: Date
    /// Empty: it is for no subscription in particular.
    public let subscriptions: [String]
    /// Always nil today: it is about the credential.
    public let context: StreamContext?
    /// Always nil today.
    public let channel: StreamChannel?
    /// What happened, when the server names it: always nil today.
    public let event: String?
    /// When it happened; nil when the server does not say.
    public let occurredAt: Date?
    public let added: [StreamHelloAccount]
    public let removed: [Removed]
    /// A hash of what the credential may stream: compare for equality only.
    public let grantVersion: Int

    enum CodingKeys: String, CodingKey {
        case ts, subscriptions, context, channel, event, data
        case occurredAt = "occurred_at"
    }

    enum DataKeys: String, CodingKey { case access }

    enum AccessKeys: String, CodingKey {
        case added, removed
        case grantVersion = "grant_version"
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(ts, forKey: .ts)
        try c.encode(subscriptions, forKey: .subscriptions)
        try c.encode(context, forKey: .context)
        try c.encode(channel, forKey: .channel)
        try c.encode(event, forKey: .event)
        try c.encode(occurredAt, forKey: .occurredAt)
        var data = c.nestedContainer(keyedBy: DataKeys.self, forKey: .data)
        var access = data.nestedContainer(keyedBy: AccessKeys.self, forKey: .access)
        try access.encode(added, forKey: .added)
        try access.encode(removed, forKey: .removed)
        try access.encode(grantVersion, forKey: .grantVersion)
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ts = try c.decode(Date.self, forKey: .ts)
        subscriptions = try c.decodeIfPresent([String].self, forKey: .subscriptions) ?? []
        context = try c.decodeIfPresent(StreamContext.self, forKey: .context)
        channel = try c.decodeIfPresent(StreamChannel.self, forKey: .channel)
        event = try c.decodeIfPresent(String.self, forKey: .event)
        occurredAt = try c.decodeIfPresent(Date.self, forKey: .occurredAt)
        let data = try c.nestedContainer(keyedBy: DataKeys.self, forKey: .data)
        let access = try data.nestedContainer(keyedBy: AccessKeys.self, forKey: .access)
        added = try access.decode([StreamHelloAccount].self, forKey: .added)
        removed = try access.decode([Removed].self, forKey: .removed)
        grantVersion = try access.decode(Int.self, forKey: .grantVersion)
    }
}

/// Whose a message is: a connection account in one mode (`connectionAccountId`, `mode` and the broker slugs are set), a market data
/// feed of TradersPost (`source` is set) or your TradersPost account (`accountId` is set).
public struct StreamContext: Sendable, Hashable, Codable {
    public let connectionAccountId: String?
    public let mode: TradingMode?
    public let brokerSlug: String?
    public let platformBrokerSlug: String?
    /// The id of the market data feed, such as `massive`.
    public let source: String?
    /// The id of your TradersPost account.
    public let accountId: String?

    enum CodingKeys: String, CodingKey {
        case connectionAccountId = "connection_account_id"
        case mode
        case brokerSlug = "broker_slug"
        case platformBrokerSlug = "platform_broker_slug"
        case source
        case accountId = "account_id"
    }
}

/// The latest quote of a symbol (quotes are conflated). Prices are strings, as in REST.
public struct StreamQuote: Sendable, Hashable, Codable {
    public let ts: Date
    public let subscriptions: [String]
    /// The account the quote is for, or the market data feed.
    public let context: StreamContext
    /// Always `.quotes`.
    public let channel: StreamChannel
    /// What happened, when the server names it: always nil today.
    public let event: String?
    /// When the source says it happened; nil when it does not say.
    public let occurredAt: Date?
    public let quote: Quote

    enum CodingKeys: String, CodingKey {
        case ts, subscriptions, context, channel, event, data
        case occurredAt = "occurred_at"
    }

    enum DataKeys: String, CodingKey { case quote }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(ts, forKey: .ts)
        try c.encode(subscriptions, forKey: .subscriptions)
        try c.encode(context, forKey: .context)
        try c.encode(channel, forKey: .channel)
        try c.encode(event, forKey: .event)
        try c.encode(occurredAt, forKey: .occurredAt)
        var data = c.nestedContainer(keyedBy: DataKeys.self, forKey: .data)
        try data.encode(quote, forKey: .quote)
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ts = try c.decode(Date.self, forKey: .ts)
        subscriptions = try c.decodeIfPresent([String].self, forKey: .subscriptions) ?? []
        context = try c.decode(StreamContext.self, forKey: .context)
        channel = try c.decode(StreamChannel.self, forKey: .channel)
        event = try c.decodeIfPresent(String.self, forKey: .event)
        occurredAt = try c.decodeIfPresent(Date.self, forKey: .occurredAt)
        quote = try c.nestedContainer(keyedBy: DataKeys.self, forKey: .data).decode(Quote.self, forKey: .quote)
    }
}

/// A candlestick bar, forming or closed. It is the whole bar: replace the one you hold with the same `bar.time`. A closed bar can be
/// sent again, corrected. Bars missed while disconnected are not sent again: read them with `client.bars` after the next `hello`.
public struct StreamBar: Sendable, Hashable, Codable {
    public let ts: Date
    public let subscriptions: [String]
    /// The account whose broker the bar came from, or the market data feed.
    public let context: StreamContext
    /// Always `.bars`.
    public let channel: StreamChannel
    /// What happened, when the server names it: always nil today.
    public let event: String?
    /// When the source says it happened; nil when it does not say.
    public let occurredAt: Date?
    /// The symbol as TradersPost reads it.
    public let symbol: String
    public let timeframe: BarTimeframe
    /// The hours the series covers: `.regular` or `.extended` for stocks, `.continuous` for every other market.
    public let session: BarList.Session
    /// False while the bar is forming.
    public let closed: Bool
    /// The bar, as `client.bars.list` answers it.
    public let bar: Bar

    enum CodingKeys: String, CodingKey {
        case ts, subscriptions, context, channel, event, data
        case occurredAt = "occurred_at"
    }

    enum DataKeys: String, CodingKey { case bar }

    enum SeriesKeys: String, CodingKey { case symbol, timeframe, session, closed }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(ts, forKey: .ts)
        try c.encode(subscriptions, forKey: .subscriptions)
        try c.encode(context, forKey: .context)
        try c.encode(channel, forKey: .channel)
        try c.encode(event, forKey: .event)
        try c.encode(occurredAt, forKey: .occurredAt)
        var data = c.nestedContainer(keyedBy: DataKeys.self, forKey: .data)
        let whole = data.superEncoder(forKey: .bar)
        try bar.encode(to: whole)
        var series = whole.container(keyedBy: SeriesKeys.self)
        try series.encode(symbol, forKey: .symbol)
        try series.encode(timeframe, forKey: .timeframe)
        try series.encode(session, forKey: .session)
        try series.encode(closed, forKey: .closed)
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ts = try c.decode(Date.self, forKey: .ts)
        subscriptions = try c.decodeIfPresent([String].self, forKey: .subscriptions) ?? []
        context = try c.decode(StreamContext.self, forKey: .context)
        channel = try c.decode(StreamChannel.self, forKey: .channel)
        event = try c.decodeIfPresent(String.self, forKey: .event)
        occurredAt = try c.decodeIfPresent(Date.self, forKey: .occurredAt)
        let data = try c.nestedContainer(keyedBy: DataKeys.self, forKey: .data)
        bar = try data.decode(Bar.self, forKey: .bar)
        let series = try data.nestedContainer(keyedBy: SeriesKeys.self, forKey: .bar)
        symbol = try series.decode(String.self, forKey: .symbol)
        timeframe = try series.decode(BarTimeframe.self, forKey: .timeframe)
        session = try series.decode(BarList.Session.self, forKey: .session)
        closed = try series.decode(Bool.self, forKey: .closed)
    }
}

public struct StreamFill: Sendable, Hashable, Codable {
    public let executionId: String?
    public let quantity: String
    public let price: String

    enum CodingKeys: String, CodingKey {
        case executionId = "execution_id"
        case quantity, price
    }
}

/// The complete order after a change, in the shape REST uses, and the fill that caused it.
public struct StreamOrderUpdate: Sendable, Hashable, Codable {
    public let ts: Date
    public let subscriptions: [String]
    /// The connection account the order is on.
    public let context: StreamContext
    /// Always `.orders`.
    public let channel: StreamChannel
    public let event: StreamOrderEvent
    /// When the broker says it happened; nil when it does not say.
    public let occurredAt: Date?
    /// Rises by one for each account and channel on the socket: a gap means something was missed (`resync`).
    public let seq: Int
    public let order: Order
    /// The execution that caused the change; nil when nothing filled.
    public let fill: StreamFill?

    enum CodingKeys: String, CodingKey {
        case ts, subscriptions, context, channel, event, seq, data
        case occurredAt = "occurred_at"
    }

    enum DataKeys: String, CodingKey { case order, fill }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(ts, forKey: .ts)
        try c.encode(subscriptions, forKey: .subscriptions)
        try c.encode(context, forKey: .context)
        try c.encode(channel, forKey: .channel)
        try c.encode(event, forKey: .event)
        try c.encode(occurredAt, forKey: .occurredAt)
        try c.encode(seq, forKey: .seq)
        var data = c.nestedContainer(keyedBy: DataKeys.self, forKey: .data)
        try data.encode(order, forKey: .order)
        try data.encode(fill, forKey: .fill)
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ts = try c.decode(Date.self, forKey: .ts)
        subscriptions = try c.decodeIfPresent([String].self, forKey: .subscriptions) ?? []
        context = try c.decode(StreamContext.self, forKey: .context)
        channel = try c.decode(StreamChannel.self, forKey: .channel)
        event = try c.decode(StreamOrderEvent.self, forKey: .event)
        occurredAt = try c.decodeIfPresent(Date.self, forKey: .occurredAt)
        seq = try c.decode(Int.self, forKey: .seq)
        let data = try c.nestedContainer(keyedBy: DataKeys.self, forKey: .data)
        order = try data.decode(Order.self, forKey: .order)
        fill = try data.decodeIfPresent(StreamFill.self, forKey: .fill)
    }
}

/// What changed in a position.
public struct StreamPositionChange: Sendable, Hashable, Codable {
    public let symbol: String
    public let assetClass: String?
    public let side: PositionSide
    /// Negative for a short.
    public let quantity: String
    public let closed: Bool
    public let averageEntryPrice: String?

    enum CodingKeys: String, CodingKey {
        case symbol, side, quantity, closed
        case assetClass = "asset_class"
        case averageEntryPrice = "average_entry_price"
    }
}

public struct StreamPositionUpdate: Sendable, Hashable, Codable {
    public let ts: Date
    public let subscriptions: [String]
    /// The connection account the position is on.
    public let context: StreamContext
    /// Always `.positions`.
    public let channel: StreamChannel
    /// What happened, when the server names it: always nil today.
    public let event: String?
    /// When the broker says it happened; nil when it does not say.
    public let occurredAt: Date?
    public let seq: Int
    public let change: StreamPositionChange

    enum CodingKeys: String, CodingKey {
        case ts, subscriptions, context, channel, event, seq, data
        case occurredAt = "occurred_at"
    }

    enum DataKeys: String, CodingKey { case position }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(ts, forKey: .ts)
        try c.encode(subscriptions, forKey: .subscriptions)
        try c.encode(context, forKey: .context)
        try c.encode(channel, forKey: .channel)
        try c.encode(event, forKey: .event)
        try c.encode(occurredAt, forKey: .occurredAt)
        try c.encode(seq, forKey: .seq)
        var data = c.nestedContainer(keyedBy: DataKeys.self, forKey: .data)
        try data.encode(change, forKey: .position)
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ts = try c.decode(Date.self, forKey: .ts)
        subscriptions = try c.decodeIfPresent([String].self, forKey: .subscriptions) ?? []
        context = try c.decode(StreamContext.self, forKey: .context)
        channel = try c.decode(StreamChannel.self, forKey: .channel)
        event = try c.decodeIfPresent(String.self, forKey: .event)
        occurredAt = try c.decodeIfPresent(Date.self, forKey: .occurredAt)
        seq = try c.decode(Int.self, forKey: .seq)
        change = try c.nestedContainer(keyedBy: DataKeys.self, forKey: .data).decode(StreamPositionChange.self, forKey: .position)
    }
}

/// The full state of the orders or the positions of one account. A large state is cut into `parts` chunks sharing one `seq`: it is
/// whole when all `parts` have arrived. Replace what you hold with it.
public struct StreamSnapshot: Sendable, Hashable, Codable {
    public enum Items: Sendable, Hashable {
        case orders([Order])
        case positions([Position])
        /// The data of a channel this version does not know, as it came.
        case unrecognized([String: JSONValue])
    }

    public let ts: Date
    /// The subscription it is for (one id).
    public let subscriptions: [String]
    /// The connection account the state is of.
    public let context: StreamContext
    /// Which channel this is the state of: `.orders` or `.positions`.
    public let channel: StreamChannel
    /// What happened, when the server names it: always nil today.
    public let event: String?
    /// When the source says it happened: always nil today (`asOf` says when the state was read).
    public let occurredAt: Date?
    public let seq: Int
    public let asOf: Date
    public let reason: StreamSnapshotReason
    /// The 1-based number of this chunk, and how many there are.
    public let part: Int
    public let parts: Int
    public let items: Items

    enum CodingKeys: String, CodingKey {
        case ts, subscriptions, context, channel, event, seq, reason, part, parts, data
        case occurredAt = "occurred_at"
        case asOf = "as_of"
    }

    enum DataKeys: String, CodingKey { case orders, positions }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(ts, forKey: .ts)
        try c.encode(subscriptions, forKey: .subscriptions)
        try c.encode(context, forKey: .context)
        try c.encode(channel, forKey: .channel)
        try c.encode(event, forKey: .event)
        try c.encode(occurredAt, forKey: .occurredAt)
        try c.encode(seq, forKey: .seq)
        try c.encode(asOf, forKey: .asOf)
        try c.encode(reason, forKey: .reason)
        try c.encode(part, forKey: .part)
        try c.encode(parts, forKey: .parts)

        switch items {
        case let .orders(orders):
            var data = c.nestedContainer(keyedBy: DataKeys.self, forKey: .data)
            try data.encode(orders, forKey: .orders)
        case let .positions(positions):
            var data = c.nestedContainer(keyedBy: DataKeys.self, forKey: .data)
            try data.encode(positions, forKey: .positions)
        case let .unrecognized(data):
            try c.encode(data, forKey: .data)
        }
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ts = try c.decode(Date.self, forKey: .ts)
        subscriptions = try c.decodeIfPresent([String].self, forKey: .subscriptions) ?? []
        context = try c.decode(StreamContext.self, forKey: .context)
        channel = try c.decode(StreamChannel.self, forKey: .channel)
        event = try c.decodeIfPresent(String.self, forKey: .event)
        occurredAt = try c.decodeIfPresent(Date.self, forKey: .occurredAt)
        seq = try c.decode(Int.self, forKey: .seq)
        asOf = try c.decode(Date.self, forKey: .asOf)
        reason = try c.decode(StreamSnapshotReason.self, forKey: .reason)
        part = try c.decodeIfPresent(Int.self, forKey: .part) ?? 1
        parts = try c.decodeIfPresent(Int.self, forKey: .parts) ?? 1

        switch channel {
        case .orders:
            items = .orders(try c.nestedContainer(keyedBy: DataKeys.self, forKey: .data).decode([Order].self, forKey: .orders))
        case .positions:
            items = .positions(try c.nestedContainer(keyedBy: DataKeys.self, forKey: .data).decode([Position].self, forKey: .positions))
        default:
            items = .unrecognized(try c.decode([String: JSONValue].self, forKey: .data))
        }
    }
}

/// The upstream of a channel is down, reconnecting or back, for whoever `context` names: a connection account, a market data feed
/// (`context.source`) or, for a channel of app events, your TradersPost account (`context.accountId`). A failing broker never closes your
/// socket. While a channel of app events is not open, events are not being received, and none of them is sent later.
public struct StreamStatus: Sendable, Hashable, Codable {
    public let ts: Date
    public let subscriptions: [String]
    /// Whose upstream it is.
    public let context: StreamContext
    public let channel: StreamChannel
    /// What happened, when the server names it: always nil today.
    public let event: String?
    /// When it entered this state, the same as `since`.
    public let occurredAt: Date?
    public let state: StreamState
    /// Why it is not open; nil when it is, and when no reason is known.
    public let reason: StreamFailureReason?
    /// When it entered this state.
    public let since: Date

    enum CodingKeys: String, CodingKey {
        case ts, subscriptions, context, channel, event, data
        case occurredAt = "occurred_at"
    }

    enum DataKeys: String, CodingKey { case status }

    enum StatusKeys: String, CodingKey { case state, reason, since }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(ts, forKey: .ts)
        try c.encode(subscriptions, forKey: .subscriptions)
        try c.encode(context, forKey: .context)
        try c.encode(channel, forKey: .channel)
        try c.encode(event, forKey: .event)
        try c.encode(occurredAt, forKey: .occurredAt)
        var data = c.nestedContainer(keyedBy: DataKeys.self, forKey: .data)
        var status = data.nestedContainer(keyedBy: StatusKeys.self, forKey: .status)
        try status.encode(state, forKey: .state)
        try status.encode(reason, forKey: .reason)
        try status.encode(since, forKey: .since)
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ts = try c.decode(Date.self, forKey: .ts)
        subscriptions = try c.decodeIfPresent([String].self, forKey: .subscriptions) ?? []
        context = try c.decode(StreamContext.self, forKey: .context)
        channel = try c.decode(StreamChannel.self, forKey: .channel)
        event = try c.decodeIfPresent(String.self, forKey: .event)
        occurredAt = try c.decodeIfPresent(Date.self, forKey: .occurredAt)
        let status = try c.nestedContainer(keyedBy: DataKeys.self, forKey: .data).nestedContainer(keyedBy: StatusKeys.self, forKey: .status)
        state = try status.decode(StreamState.self, forKey: .state)
        reason = try status.decodeIfPresent(StreamFailureReason.self, forKey: .reason)
        since = try status.decode(Date.self, forKey: .since)
    }
}

/// The ids of a signal, to read it from REST.
public struct StreamSignal: Sendable, Hashable, Codable {
    public let id: String
    /// The webhook that received it.
    public let webhookId: String

    enum CodingKeys: String, CodingKey {
        case id
        case webhookId = "webhook_id"
    }
}

/// The ids and the status of a trade, to read it from REST.
public struct StreamTrade: Sendable, Hashable, Codable {
    public let id: String
    /// The strategy subscription the trade is of.
    public let subscriptionId: String
    public let strategyId: String
    public let status: String

    enum CodingKeys: String, CodingKey {
        case id, status
        case subscriptionId = "subscription_id"
        case strategyId = "strategy_id"
    }
}

/// What changed in the saved Analytics results.
public struct StreamAnalytics: Sendable, Hashable, Codable {
    /// The id of your TradersPost account: the event is about all its results.
    public let id: String
}

/// Something that happened on your TradersPost account, from the events endpoint: a signal received, a trade done. Any frame of this
/// shape is one, so a new kind of event is read too: `type`, `channel` and `event` are open. There is no replay, and an event may arrive
/// twice: drop a repeat by `eventId`.
public struct StreamAppEvent: Sendable, Hashable, Codable {
    /// The kind, such as `signal` or `trade`.
    public let type: String
    /// The channel, such as `signals` or `trades`.
    public let channel: StreamChannel
    /// What happened, such as `created` or `submitted`.
    public let event: String
    public let eventId: String
    /// Your TradersPost account (`context.accountId`).
    public let context: StreamContext
    /// When it happened; nil when the server does not say.
    public let occurredAt: Date?
    /// The signal of a `signal` event.
    public let signal: StreamSignal?
    /// The trade of a `trade` event.
    public let trade: StreamTrade?
    /// What an `analytics` event is about.
    public let analytics: StreamAnalytics?
    /// The data as it came: the object of a kind this version does not know is here, under its own name.
    public let data: [String: JSONValue]
    public let subscriptions: [String]
    public let ts: Date?

    enum CodingKeys: String, CodingKey {
        case type, context, channel, event, data, subscriptions, ts
        case eventId = "event_id"
        case occurredAt = "occurred_at"
    }

    enum DataKeys: String, CodingKey { case signal, trade, analytics }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(type, forKey: .type)
        try c.encodeIfPresent(ts, forKey: .ts)
        try c.encode(subscriptions, forKey: .subscriptions)
        try c.encode(context, forKey: .context)
        try c.encode(channel, forKey: .channel)
        try c.encode(event, forKey: .event)
        try c.encode(eventId, forKey: .eventId)
        try c.encode(occurredAt, forKey: .occurredAt)
        try c.encode(data, forKey: .data)
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        type = try c.decode(String.self, forKey: .type)
        channel = try c.decode(StreamChannel.self, forKey: .channel)
        event = try c.decode(String.self, forKey: .event)
        eventId = try c.decode(String.self, forKey: .eventId)
        context = try c.decode(StreamContext.self, forKey: .context)
        occurredAt = try c.decodeIfPresent(Date.self, forKey: .occurredAt)
        data = try c.decode([String: JSONValue].self, forKey: .data)
        let typed = try c.nestedContainer(keyedBy: DataKeys.self, forKey: .data)
        signal = try? typed.decode(StreamSignal.self, forKey: .signal)
        trade = try? typed.decode(StreamTrade.self, forKey: .trade)
        analytics = try? typed.decode(StreamAnalytics.self, forKey: .analytics)
        subscriptions = try c.decodeIfPresent([String].self, forKey: .subscriptions) ?? []
        ts = try c.decodeIfPresent(Date.self, forKey: .ts)

        guard context.accountId != nil else {
            throw DecodingError.dataCorruptedError(forKey: .context, in: c, debugDescription: "an app event names its TradersPost account")
        }
    }
}

/// A message this version does not know, or one it knows but could not read: what it says of the envelope every event has, and the JSON
/// as it came. Each member is nil when the message has none, as one that is not an event. A stream never fails on one.
public struct StreamUnknownMessage: Sendable, Hashable {
    public let type: String?
    public let ts: Date?
    /// The subscriptions it is for; empty when it is about the whole connection.
    public let subscriptions: [String]?
    public let context: StreamContext?
    public let channel: StreamChannel?
    public let event: String?
    public let occurredAt: Date?
    /// What it is about: an object of named objects or lists.
    public let data: JSONValue?
    /// The whole message; its text when it is not JSON.
    public let raw: JSONValue
    /// Why it could not be read, when its type is known.
    public let problem: String?
}

/// A message of the stream.
public enum StreamMessage: Sendable {
    case hello(StreamHello)
    case subscribed(StreamSubscribed)
    case unsubscribed(StreamUnsubscribed)
    case modified(StreamModified)
    case reauthorized(StreamReauthorized)
    case pong(StreamPong)
    case error(StreamErrorMessage)
    case goodbye(StreamGoodbye)
    case accessChanged(StreamAccessChanged)
    case quote(StreamQuote)
    case bar(StreamBar)
    case order(StreamOrderUpdate)
    case position(StreamPositionUpdate)
    case snapshot(StreamSnapshot)
    case status(StreamStatus)
    case appEvent(StreamAppEvent)
    case unknown(StreamUnknownMessage)
}

extension StreamMessage: Encodable {
    private enum TypeKey: String, CodingKey { case type }

    /// The message as the gateway writes it: its `type` and its members (an unknown one is its JSON as it came). Dates follow the
    /// encoder's `dateEncodingStrategy`; `.iso8601` is what `decode(_:)` reads.
    public func encode(to encoder: Encoder) throws {
        if case let .unknown(message) = self {
            return try message.raw.encode(to: encoder)
        }

        // Its `type` is one of its own members.
        if case let .appEvent(event) = self {
            return try event.encode(to: encoder)
        }

        let (type, payload): (String, any Encodable) = switch self {
        case let .hello(value): ("hello", value)
        case let .subscribed(value): ("subscribed", value)
        case let .unsubscribed(value): ("unsubscribed", value)
        case let .modified(value): ("modified", value)
        case let .reauthorized(value): ("reauthorized", value)
        case let .pong(value): ("pong", value)
        case let .error(value): ("error", value)
        case let .goodbye(value): ("goodbye", value)
        case let .accessChanged(value): ("access.changed", value)
        case let .quote(value): ("quote", value)
        case let .bar(value): ("bar", value)
        case let .order(value): ("order", value)
        case let .position(value): ("position", value)
        case let .snapshot(value): ("snapshot", value)
        case let .status(value): ("status", value)
        case let .appEvent(value): (value.type, value)
        case let .unknown(value): ("unknown", value.raw)
        }

        var container = encoder.container(keyedBy: TypeKey.self)
        try container.encode(type, forKey: .type)
        try payload.encode(to: encoder)
    }
}

extension StreamMessage {
    /// Reads one text frame of the stream, as the stream does: a message it does not know, or cannot read, is `.unknown` with the JSON.
    /// For a test, or to replay messages you stored.
    public static func decode(_ text: String) -> StreamMessage {
        StreamMessageParser.parse(text, decoder: JSONDecoder.forStream())
    }
}

enum StreamMessageParser {
    private struct Head: Decodable {
        let type: String?
    }

    /// The envelope of a message that is not read as its type: a member of another shape reads as none.
    private struct Envelope: Decodable {
        var ts: Date?
        var subscriptions: [String]?
        var context: StreamContext?
        var channel: StreamChannel?
        var event: String?
        var occurredAt: Date?
        var data: JSONValue?

        enum CodingKeys: String, CodingKey {
            case ts, subscriptions, context, channel, event, data
            case occurredAt = "occurred_at"
        }

        init() {}

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            ts = try? c.decodeIfPresent(Date.self, forKey: .ts)
            subscriptions = try? c.decodeIfPresent([String].self, forKey: .subscriptions)
            context = try? c.decodeIfPresent(StreamContext.self, forKey: .context)
            channel = try? c.decodeIfPresent(StreamChannel.self, forKey: .channel)
            event = try? c.decodeIfPresent(String.self, forKey: .event)
            occurredAt = try? c.decodeIfPresent(Date.self, forKey: .occurredAt)
            data = try? c.decodeIfPresent(JSONValue.self, forKey: .data)
        }
    }

    static func parse(_ text: String, decoder: JSONDecoder) -> StreamMessage {
        let data = Data(text.utf8)
        let type = (try? decoder.decode(Head.self, from: data))?.type

        do {
            switch type {
            case "hello": return .hello(try decoder.decode(StreamHello.self, from: data))
            case "subscribed": return .subscribed(try decoder.decode(StreamSubscribed.self, from: data))
            case "unsubscribed": return .unsubscribed(try decoder.decode(StreamUnsubscribed.self, from: data))
            case "modified": return .modified(try decoder.decode(StreamModified.self, from: data))
            case "reauthorized": return .reauthorized(try decoder.decode(StreamReauthorized.self, from: data))
            case "pong": return .pong(try decoder.decode(StreamPong.self, from: data))
            case "error": return .error(try decoder.decode(StreamErrorMessage.self, from: data))
            case "goodbye": return .goodbye(try decoder.decode(StreamGoodbye.self, from: data))
            case "access.changed": return .accessChanged(try decoder.decode(StreamAccessChanged.self, from: data))
            case "quote": return .quote(try decoder.decode(StreamQuote.self, from: data))
            case "bar": return .bar(try decoder.decode(StreamBar.self, from: data))
            case "order": return .order(try decoder.decode(StreamOrderUpdate.self, from: data))
            case "position": return .position(try decoder.decode(StreamPositionUpdate.self, from: data))
            case "snapshot": return .snapshot(try decoder.decode(StreamSnapshot.self, from: data))
            case "status": return .status(try decoder.decode(StreamStatus.self, from: data))
            default:
                // App events are told by their shape, so that a new kind needs no new version.
                if let event = try? decoder.decode(StreamAppEvent.self, from: data) { return .appEvent(event) }

                return unknown(type: type, data: data, problem: nil, decoder: decoder)
            }
        } catch {
            return unknown(type: type, data: data, problem: String(describing: error), decoder: decoder)
        }
    }

    static func unknown(type: String?, data: Data, problem: String?, decoder: JSONDecoder) -> StreamMessage {
        let raw = (try? decoder.decode(JSONValue.self, from: data)) ?? .string(String(decoding: data, as: UTF8.self))

        let envelope = (try? decoder.decode(Envelope.self, from: data)) ?? Envelope()

        return .unknown(StreamUnknownMessage(
            type: type, ts: envelope.ts, subscriptions: envelope.subscriptions, context: envelope.context, channel: envelope.channel,
            event: envelope.event, occurredAt: envelope.occurredAt, data: envelope.data, raw: raw, problem: problem
        ))
    }
}
