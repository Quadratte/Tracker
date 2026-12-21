import Foundation
import AppMetricaCore

final class AnalyticsService {

    static let shared = AnalyticsService()
    private init() {}

    enum Event: String {
        case open
        case close
        case click
    }

    enum Screen: String {
        case main = "Main"
    }

    enum Item: String {
        case addTrack = "add_track"
        case track
        case filter
        case edit
        case delete
    }

    func send(event: Event, screen: Screen, item: Item? = nil) {
        var params: [AnyHashable: Any] = [
            "event": event.rawValue,
            "screen": screen.rawValue
        ]
        if let item {
            params["item"] = item.rawValue
        }
        AppMetrica.reportEvent(name: event.rawValue, parameters: params, onFailure: { error in
            print("Analytics error: \(error)")
        })
    }

    func sendOpen(screen: Screen) {
        send(event: .open, screen: screen)
    }

    func sendClose(screen: Screen) {
        send(event: .close, screen: screen)
    }

    func sendClick(screen: Screen, item: Item) {
        send(event: .click, screen: screen, item: item)
    }
}
