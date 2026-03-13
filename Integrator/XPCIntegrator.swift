import Foundation
import EndpointSecurity

class XPCIntegrator: NSObject {
    var connection: NSXPCConnection!
    var service: XPCIntegratorToServerProtocol!

    func setup() {
        print("setting up XPC...")
        connection = NSXPCConnection(machServiceName: kXPCDriver, options: .privileged)
        connection.remoteObjectInterface = NSXPCInterface(with: XPCIntegratorToServerProtocol.self)
        connection.exportedInterface = NSXPCInterface(with: XPCServerToIntegratorProtocol.self)
        connection.exportedObject = self
        
        connection.interruptionHandler = {
            print("interrupt")
        }
        
        connection.resume()

        service = connection.remoteObjectProxyWithErrorHandler { error in
            print("XPC error: \(error.localizedDescription)")
        } as? XPCIntegratorToServerProtocol
        service.integratorConnect { status, events, rules in
            print("XPC connect \(status)")
            let eventsArray = (events as! [UInt32]).map { SubscribableEvent.fromUInt32($0) }
            print("Previously subscribed to \(eventsArray)")
            subscribedEvents$.send(eventsArray)
            print("Previously set rules: file = \(rules.fileRules), process = \(rules.processRules)")
            rules$.send(rules)
        }
    }
    
    func subscribe(events: [es_event_type_t]) {
        let requestId = UUID().uuidString
        Messaging.messages$.send([.init(
            message: "Subscribing to \(events.map { SubscribableEvent.fromUInt32($0.rawValue).stringValue }). Request id \(requestId)",
            severity: .info
        )])
        service.subscribe(events: events.map { $0.rawValue } as NSArray) { status in
            if status.status == .success {
                Messaging.messages$.send([.init(
                    message: "Request with id \(requestId) was successful",
                    severity: .success
                )])
            } else {
                Messaging.messages$.send([.init(
                    message: "Request with id \(requestId) failed",
                    severity: .error
                )])
            }
        }
    }
    
    func setRules(processRules: [ProcessRule], fileRules: [FileRule]) {
        let requestId = UUID().uuidString
        Messaging.messages$.send([.init(
            message: "Setting rules: process = \(processRules), files = \(fileRules). Request id \(requestId)",
            severity: .info
        )])
        service.setRules(rules: .init(fileRules: fileRules, processRules: processRules)) { status in
            if status.status == .success {
                Messaging.messages$.send([.init(
                    message: "Request with id \(requestId) was successful",
                    severity: .success
                )])
            } else {
                Messaging.messages$.send([.init(
                    message: "Request with id \(requestId) failed",
                    severity: .error
                )])
            }
        }
    }
}

extension XPCIntegrator: XPCServerToIntegratorProtocol {
    func exploitBlocked(bundleIdentifier: String, technique: String) {
        Messaging.messages$.send([.init(message: "Blocked exploit: \(technique) from \(bundleIdentifier)", severity: .success, type: .exploitBlocked)])
    }
    
    func sendEvents(events: ESEventsContainer) {
        DispatchQueue.main.async {
            Messaging.messages$.send(events.events.map { event in .init(message: "Got new event: \(event)", severity: .info) })
            Storages.events.events.append(contentsOf: events.events)
        }
    }
    
    func appConnected(name: String) {
        Messaging.messages$.send([.init(message: "New app connected: \(name)", severity: .success)])
    }
    
    func processBlocked(rule: ProcessRule, processName: String) {
        Messaging.messages$.send([.init(message: "Process \(processName) was blocked by rule \(rule)", severity: .success, type: .processBlocked)])
    }
    
    func fileBlocked(rule: FileRule, fileName: String) {
        Messaging.messages$.send([.init(message: "Fjle \(fileName) was handled by rule \(rule)", severity: .success, type: .fileBlocked)])
    }
}
