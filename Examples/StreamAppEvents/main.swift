import Foundation
import TradersPost

// The token is read from the TRADERSPOST_TOKEN environment variable and needs the stream:events scope.
let client = try TradersPostClient()

// Signals and trades, on the events endpoint.
let stream = client.stream(.events, subscriptions: [.appEvents()])
var seen = Set<String>()

for try await event in stream {
    switch event {
    case .message(.hello):
        // After every connect: events missed meanwhile are not sent again, so read them from the REST API here.
        print("connected")
    case let .message(.appEvent(appEvent)):
        // An event may arrive twice.
        guard seen.insert(appEvent.eventId).inserted else { continue }

        if let trade = appEvent.trade {
            print("trade", appEvent.event, trade.id, trade.status)
        } else if let signal = appEvent.signal {
            print("signal", appEvent.event, signal.id)
        } else {
            // The object of any other kind is in `data`, under its own name.
            print(appEvent.type, appEvent.event, appEvent.data)
        }
    case let .message(.error(refused)):
        print("refused:", refused.code, refused.message)
    default:
        break
    }
}
