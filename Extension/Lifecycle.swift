import Foundation
import os.log

func setupCache() {
    // for some reason Timer/NSTimer does not fire in extensions...
    DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
        DispatchQueue.main.async {
            ESGlobals.instance.sendCachedEvents()
        }
        setupCache()
    }
}

func setup() throws {
    try FileManager.default.createDirectory(at: kDataDirectory, withIntermediateDirectories: true)
    
    if let db = EventsDatabase().connect() {
        DatabaseConnections.events = db
    } else {
        os_log("Failed to connect to events database")
    }
    
    XPCGlobals.server.setup()

    setupCache()    
}
