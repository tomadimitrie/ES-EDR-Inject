import Foundation
import SQLite
import os.log

class Database {
    let name: String
    var connection: Connection!
    
    init(name: String) {
        self.name = name
    }
    
    var path: URL {
        kDataDirectory.appending(path: name)
    }
    
    func connect() -> Self? {
        nil
    }
}

class EventsDatabase: Database {
    let _$id = Expression<String>("id")
    let _$type = Expression<Int>("syscall")
    let _$date = Expression<Date>("occurredAt")
    let _$pid = Expression<Int>("pid")
    let _$ppid = Expression<Int>("ppid")
    let _$processPath = Expression<String>("processPath")
    let _$commandLine = Expression<String>("commandLine")
    let _$targetFile = Expression<String>("targetFile")
    let _$fileFflag = Expression<Int>("fileFflag")
    let eventsTable = Table("events")
    
    init() {
        super.init(name: "events.sqlite3")
    }
    
    override func connect() -> Self? {
        os_log("Connecting to %{public}s database...", path.absoluteString)
        guard let db = try? Connection(path.absoluteString) else { return nil }
        os_log("Connected to %{public}s database!", path.absoluteString)
        let tableExists = (try? db.scalar(eventsTable.exists)) != nil
        
        if tableExists {
            os_log("Table for %{public}s database already exists", path.absoluteString)
        } else {
            os_log("Creating schema for %{public}s database...", path.absoluteString)
            guard let _ = try? db.run(eventsTable.create { t in
                t.column(_$id, primaryKey: true)
                t.column(_$type)
                t.column(_$date)
                t.column(_$pid)
                t.column(_$ppid)
                t.column(_$processPath)
                t.column(_$commandLine)
                t.column(_$targetFile)
                t.column(_$fileFflag)
            }) else { return nil }
            os_log("Created schema for %{public}s database!", path.absoluteString)
        }
        
        connection = db
        return self
    }
    
    func logEvent(_ event: ESEvent) {
        let events = Table("events")
        let insert = events.insert(
            _$id <- event.id,
            _$type <- event.type,
            _$pid <- event.pid,
            _$ppid <- event.ppid,
            _$date <- event.occurredAt,
            _$processPath <- event.processPath,
            _$commandLine <- event.commandLine,
            _$targetFile <- event.targetFile,
            _$fileFflag <- event.fileFflag
        )
        do {
            try connection.run(insert)
        } catch {
            os_log("Error while logging event: %{public}s", error.localizedDescription)
        }
    }
    
    func readEvents() -> [ESEvent] {
        do {
            var events = [ESEvent]()
            for event in try connection.prepare(eventsTable) {
                events.append(.init(
                    id: event[_$id],
                    type: event[_$type],
                    pid: event[_$pid],
                    ppid: event[_$ppid],
                    occurredAt: event[_$date],
                    processPath: event[_$processPath],
                    commandLine: event[_$commandLine],
                    targetFile: event[_$targetFile],
                    fileFflag: event[_$fileFflag]
                ))
            }
            return events
        } catch {
            os_log("Error occurred while reading events: %{public}s", error.localizedDescription)
            return []
        }
    }
}

class EventsStorage: ObservableObject {
    @Published var events = [ESEvent]()
}

