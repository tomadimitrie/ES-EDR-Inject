import SQLite
import os.log

class DatabaseConnections {
    static var events: EventsDatabase!
}

class XPCGlobals {
    static let server = XPCServer()
}

class Keys {
    static let integrators = ["com.tomadimitrie.es-edr-inject.integrator"]
    static let clients = ["com.tomadimitrie.es-edr-inject.testapp"]
}

class ESGlobals {
    static let instance = ESGlobals()
    private init() {}
    
    var client: OpaquePointer!
    var subscribedEvents = [es_event_type_t]()
    var eventCache = [ESEvent]()
    let lock = NSLock()
    var fileRules = [FileRule]()
    var processRules = [ProcessRule]()
    
    func addEvent(_ event: ESEvent) {
        lock.lock()
        defer {
            lock.unlock()
        }
        eventCache.append(event)
    }

    func sendCachedEvents() {
        lock.lock()
        defer {
            lock.unlock()
        }
        if eventCache.count == 0 {
            os_log("No events to send")
            return
        }
        os_log("Sending %d events", eventCache.count)
        XPCGlobals.server.integratorProxy?.sendEvents(events: .init(events: eventCache))
        eventCache.removeAll()
    }
}
