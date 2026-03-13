import SQLite

class DatabaseConnections {
    static var events: EventsDatabase!
}

class XPCGlobals {
    static let integrator = XPCIntegrator()
}

class Storages {
    static let events = EventsStorage()
}
