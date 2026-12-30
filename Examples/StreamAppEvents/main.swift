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

        print(appEvent.type, appEvent.event, appEvent.data["id"]?.stringValue ?? "-")
    case let .message(.error(refused)):
        print("refused:", refused.code, refused.message)
    default:
        break
    }
}
