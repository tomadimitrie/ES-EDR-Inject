import Foundation
import os.log
import EndpointSecurity

@objc(XPCReplyStatusType) enum XPCReplyStatusType: Int {
    case success = 0
    case failure = 1
}

@objc(XPCReplyStatus) class XPCReplyStatus: NSObject {
    let status: XPCReplyStatusType
    
    init(status: XPCReplyStatusType) {
        self.status = status
    }
    
    required init?(coder: NSCoder) {
        self.status = XPCReplyStatusType(rawValue: coder.decodeObject(of: NSNumber.self, forKey: "status") as! Int)!
    }
}

extension XPCReplyStatus: NSSecureCoding {
    static var supportsSecureCoding: Bool {
        true
    }
    
    func encode(with coder: NSCoder) {
        coder.encode(status.rawValue, forKey: "status")
    }
}

@objc(ESEventsContainer) class ESEventsContainer: NSObject {
    let events: [ESEvent]
    
    init(events: [ESEvent]) {
        self.events = events
    }
    
    required init?(coder: NSCoder) {
        self.events = coder.decodeArrayOfObjects(ofClass: ESEvent.self, forKey: "events")!
    }
    
    override var description: String {
        events.description
    }
}

extension ESEventsContainer: NSSecureCoding {
    static var supportsSecureCoding: Bool {
        true
    }
    
    func encode(with coder: NSCoder) {
        coder.encode(events as NSArray, forKey: "events")
    }
}

extension XPCReplyStatus {
    override var description: String {
        "reply: status = \(status)"
    }
}

@objc(XPCIntegratorToServerProtocol)
protocol XPCIntegratorToServerProtocol {
    func integratorConnect(reply: @escaping (XPCReplyStatus, NSArray, RulesContainer) -> Void)
    
    func subscribe(events: NSArray, reply: @escaping (XPCReplyStatus) -> Void)
    
    func setRules(rules: RulesContainer, reply: @escaping (XPCReplyStatus) -> Void)
}

@objc(XPCServerToIntegratorProtocol)
protocol XPCServerToIntegratorProtocol {
    func sendEvents(events: ESEventsContainer)
    
    func appConnected(name: String)
    
    func exploitBlocked(bundleIdentifier: String, technique: String)
    
    func processBlocked(rule: ProcessRule, processName: String)
    
    func fileBlocked(rule: FileRule, fileName: String)
}


@objc(XPCClientToServerProtocol)
protocol XPCClientToServerProtocol {
    func clientConnect(bundleIdentifier: String, reply: @escaping (String) -> Void)
    
    func exploitBlocked(id: String, technique: String)
}
