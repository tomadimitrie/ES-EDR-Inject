import Foundation
import os.log
import EndpointSecurity
import AppKit

@objc class XPCServer: NSObject {
    var connection: NSXPCConnection?
    var integratorProxy: XPCServerToIntegratorProtocol?
    var bundles = [String: String]()
    
    func setup() {
        os_log("setting up XPC")
        let listener = NSXPCListener(
            machServiceName: kXPCDriver
        )
        listener.delegate = self
        listener.resume()
        os_log("XPC configured")
    }
}

extension XPCServer: NSXPCListenerDelegate {
    func listener(
        _ listener: NSXPCListener,
        shouldAcceptNewConnection newConnection: NSXPCConnection
    ) -> Bool {
        let auditToken = getToken(newConnection)
        let isIntegrator = checkRequirement(auditToken, Keys.integrators, kTeamID)
        os_log("Is integrator? %d", isIntegrator)
        var isClient = false
        if !isIntegrator {
            os_log("Checking if client...")
            isClient = checkRequirement(auditToken, Keys.clients, nil)
        }
        os_log("Is client? %d", isClient)
        if !isIntegrator && !isClient {
            os_log("refused XPC connection")
            return false
        }
        
        os_log("got XPC connection from %{public}s", isIntegrator ? "integrator" : isClient ? "client" : "unknown")
        if isIntegrator {
            newConnection.exportedInterface = NSXPCInterface(with: XPCIntegratorToServerProtocol.self)
        } else {
            newConnection.exportedInterface = NSXPCInterface(with: XPCClientToServerProtocol.self)
        }
        newConnection.exportedObject = self
        
        if isIntegrator {
            newConnection.remoteObjectInterface = NSXPCInterface(with: XPCServerToIntegratorProtocol.self)
        }

        newConnection.resume()
   
        let proxy = newConnection.remoteObjectProxyWithErrorHandler { error in
            os_log("error in listen: %{public}s", error.localizedDescription)
        }
        if isIntegrator {
            integratorProxy = proxy as? XPCServerToIntegratorProtocol
        }
        
        return true
    }
}

extension XPCServer: XPCIntegratorToServerProtocol {
    func subscribe(events: NSArray, reply: @escaping (XPCReplyStatus) -> Void) {
        let sentEvents = (events as! [UInt32]).map { SubscribableEvent.fromUInt32($0).enumValue }
        let allEvents = sentEvents + [ES_EVENT_TYPE_AUTH_EXEC.rawValue, ES_EVENT_TYPE_AUTH_OPEN.rawValue]
            .map { SubscribableEvent.fromUInt32($0).enumValue }

        os_log("got %d events", sentEvents.count)
        for event in allEvents {
            os_log("subscribing to: %{public}s", SubscribableEvent.fromUInt32(event.rawValue).stringValue)
        }
        var status = es_unsubscribe_all(ESGlobals.instance.client)
        if status != ES_RETURN_SUCCESS {
            os_log("Error unsubscribing: status = %u", status.rawValue)
            reply(.init(status: .failure))
            return
        }
        os_log("Unsubscribed from previous events")
        status = es_subscribe(ESGlobals.instance.client, allEvents, UInt32(allEvents.count))
        if status != ES_RETURN_SUCCESS {
            os_log("Error subscribing: status = %u", status.rawValue)
            reply(.init(status: .failure))
            return
        }
        ESGlobals.instance.subscribedEvents = sentEvents
        os_log("Subscribed!")
        reply(.init(status: .success))
    }
    
    func integratorConnect(reply: @escaping (XPCReplyStatus, NSArray, RulesContainer) -> Void) {
        os_log("integrator connected")
        reply(
            .init(status: .success),
            ESGlobals.instance.subscribedEvents.map { $0.rawValue } as NSArray,
            .init(fileRules: ESGlobals.instance.fileRules, processRules: ESGlobals.instance.processRules)
        )
    }
    
    func setRules(rules: RulesContainer, reply: @escaping (XPCReplyStatus) -> Void) {
        os_log("new file rules: %{public}s", rules.fileRules.description)
        os_log("new process rules: %{public}s", rules.processRules.description)
        ESGlobals.instance.fileRules = rules.fileRules
        ESGlobals.instance.processRules = rules.processRules
        reply(.init(status: .success))
    }
}

extension XPCServer: XPCClientToServerProtocol {
    func exploitBlocked(id: String, technique: String) {
        guard let bundleIdentifer = bundles[id] else {
            os_log("unknown id %{public}s", id)
            return
        }
        os_log("got exploit blocked notification from %{public}s using %{public}s", bundleIdentifer, technique)
        integratorProxy?.exploitBlocked(bundleIdentifier: bundleIdentifer, technique: technique)
    }
    
    func clientConnect(bundleIdentifier: String, reply: @escaping (String) -> Void) {
        let id = UUID().uuidString
        os_log("assigned %{public}s id %{public}s", bundleIdentifier, id)
        bundles[id] = bundleIdentifier
        integratorProxy?.appConnected(name: bundleIdentifier)
        reply(id)
    }
}
