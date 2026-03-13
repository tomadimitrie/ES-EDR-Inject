import Foundation
import EndpointSecurity

@objc(ESEvent) class ESEvent: NSObject, Identifiable {
    let id: String
    let type: Int
    let pid: Int
    let ppid: Int
    let occurredAt: Date
    let processPath: String
    let commandLine: String
    let targetFile: String
    let fileFflag: Int
    
    init(
        id: String,
        type: Int,
        pid: Int,
        ppid: Int,
        occurredAt: Date,
        processPath: String,
        commandLine: String,
        targetFile: String,
        fileFflag: Int
    ) {
        self.id = id
        self.type = type
        self.pid = pid
        self.ppid = ppid
        self.occurredAt = occurredAt
        self.processPath = processPath
        self.commandLine = commandLine
        self.targetFile = targetFile
        self.fileFflag = fileFflag
    }
    
    required init(coder aDecoder: NSCoder) {
        self.id = aDecoder.decodeObject(of: NSString.self, forKey: "id")! as String
        self.type = aDecoder.decodeObject(of: NSNumber.self, forKey: "type") as! Int
        self.pid = aDecoder.decodeObject(of: NSNumber.self, forKey: "pid") as! Int
        self.ppid = aDecoder.decodeObject(of: NSNumber.self, forKey: "ppid") as! Int
        self.occurredAt = aDecoder.decodeObject(of: NSDate.self, forKey: "occurredAt")! as Date
        self.processPath = aDecoder.decodeObject(of: NSString.self, forKey: "processPath")! as String
        self.commandLine = aDecoder.decodeObject(of: NSString.self, forKey: "commandLine")! as String
        self.targetFile = aDecoder.decodeObject(of: NSString.self, forKey: "targetFile")! as String
        self.fileFflag = aDecoder.decodeObject(of: NSNumber.self, forKey: "fileFflag") as! Int
    }
}

extension ESEvent: NSSecureCoding {
    static var supportsSecureCoding: Bool {
        true
    }
    
    func encode(with coder: NSCoder) {
        coder.encode(id, forKey: "id")
        coder.encode(type, forKey: "type")
        coder.encode(pid, forKey: "pid")
        coder.encode(ppid, forKey: "ppid")
        coder.encode(occurredAt, forKey: "occurredAt")
        coder.encode(processPath, forKey: "processPath")
        coder.encode(commandLine, forKey: "commandLine")
        coder.encode(targetFile, forKey: "targetFile")
        coder.encode(fileFflag, forKey: "fileFflag")
    }

}

extension ESEvent {
    override var description: String {
        "id: \(id), type: \(SubscribableEvent.fromUInt32(UInt32(type)).stringValue) pid: \(pid), ppid: \(ppid), occurredAt: \(occurredAt.description), processPath: \(processPath), commandLine: \(commandLine), targetFile: \(targetFile), fileFflag: \(fileFflag)"
    }
}

enum SubscribableEvent: String, CaseIterable {
    case notifyExec
    case notifyFork
    case notifyOpen
    case authExec
    case authOpen
    
    var enumValue: es_event_type_t {
        switch self {
        case .notifyExec:
            return ES_EVENT_TYPE_NOTIFY_EXEC
        case .notifyFork:
            return ES_EVENT_TYPE_NOTIFY_FORK
        case .notifyOpen:
            return ES_EVENT_TYPE_NOTIFY_OPEN
        case .authExec:
            return ES_EVENT_TYPE_AUTH_EXEC
        case .authOpen:
            return ES_EVENT_TYPE_AUTH_OPEN
        }
    }
    
    var stringValue: String {
        switch self {
        case .notifyExec:
            return "ES_EVENT_TYPE_NOTIFY_EXEC"
        case .notifyFork:
            return "ES_EVENT_TYPE_NOTIFY_FORK"
        case .notifyOpen:
            return "ES_EVENT_TYPE_NOTIFY_OPEN"
        case .authExec:
            return "ES_EVENT_TYPE_AUTH_EXEC"
        case .authOpen:
            return "ES_EVENT_TYPE_AUTH_OPEN"
        }
    }
    
    static func fromUInt32(_ value: UInt32) -> Self {
        switch value {
        case ES_EVENT_TYPE_NOTIFY_EXEC.rawValue:
            return .notifyExec
        case ES_EVENT_TYPE_NOTIFY_FORK.rawValue:
            return .notifyFork
        case ES_EVENT_TYPE_NOTIFY_OPEN.rawValue:
            return .notifyOpen
        case ES_EVENT_TYPE_AUTH_EXEC.rawValue:
            return .authExec
        case ES_EVENT_TYPE_AUTH_OPEN.rawValue:
            return .authOpen
        default:
            fatalError()
        }
    }
}

extension SubscribableEvent: Identifiable {
    var id: UInt32 {
        enumValue.rawValue
    }
}
