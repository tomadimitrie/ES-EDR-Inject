import Foundation
import EndpointSecurity
import os.log
import Darwin.Mach

let eventQueue = DispatchQueue(label: "com.tomadimitrie.es-edr-inject.queue", qos: .userInitiated, attributes: [.concurrent])

func processEvent(client: OpaquePointer, message: UnsafePointer<es_message_t>) {
    let pid = audit_token_to_pid(message.pointee.process.pointee.audit_token)
    let ppid = audit_token_to_pid(message.pointee.process.pointee.parent_audit_token)
    let type = message.pointee.event_type
    let processNameRaw = message.pointee.process.pointee.executable.pointee.path
    var commandLine = ""
    var targetFile = "N/A"
    var fileFflag = 0
    
    if [ES_EVENT_TYPE_AUTH_OPEN, ES_EVENT_TYPE_NOTIFY_OPEN].contains(message.pointee.event_type) {
        let fileData = message.pointee.event.open.file.pointee.path
        targetFile = String(
            data: Data(
                bytes: fileData.data,
                count: fileData.length
            ),
            encoding: .utf8
        ) ?? "<?>"
        fileFflag = Int(message.pointee.event.open.fflag)
    }
    
    if [ES_EVENT_TYPE_AUTH_EXEC, ES_EVENT_TYPE_NOTIFY_EXEC].contains(message.pointee.event_type) {
        let argc = es_exec_arg_count([message.pointee.event.exec])
        for i in 0..<argc {
            let argData = es_exec_arg([message.pointee.event.exec], i)
            let arg = String(
                data: Data(
                    bytes: argData.data,
                    count: argData.length
                ),
                encoding: .utf8
            ) ?? "<?>"
            commandLine += "\(arg) "
        }
    } else {
        commandLine = "N/A"
    }
    
    if
        message.pointee.action_type == ES_ACTION_TYPE_NOTIFY,
        let processName = String(
            data: Data(
                bytes: processNameRaw.data,
                count: processNameRaw.length
            ),
            encoding: .utf8
        )
    {
        let event = ESEvent(
            id: UUID().uuidString,
            type: Int(type.rawValue),
            pid: Int(pid),
            ppid: Int(ppid),
            occurredAt: Date(timeIntervalSince1970: Double(message.pointee.time.tv_sec)),
            processPath: processName,
            commandLine: commandLine,
            targetFile: targetFile,
            fileFflag: fileFflag
        )
        ESGlobals.instance.addEvent(event)
    }
        
    if message.pointee.event_type == ES_EVENT_TYPE_AUTH_EXEC {
        let signingId = message.pointee.event.exec.target.pointee.signing_id
        let data = Data(bytes: signingId.data, count: signingId.length)
        guard let bundleId = String(data: data, encoding: .utf8) else { return }

        if bundleId == "com.tomadimitrie.es-edr-inject.testapp" {
            os_log("%{public}s", bundleId)
            inject_library(message, pid);
        }
    }
}

func authorizeAuth(client: OpaquePointer, message: UnsafePointer<es_message_t>) -> (ProcessRule, String)? {
    let processNameRaw = message.pointee.event.exec.target.pointee.executable.pointee.path
    guard let processName = String(
        data: Data(
            bytes: processNameRaw.data,
            count: processNameRaw.length
        ),
        encoding: .utf8
    ) else { return nil }
    for rule in ESGlobals.instance.processRules {
        if rule.ruleOperator.apply(on: processName, and: rule.path) {
            return (rule, processName)
        }
    }
    return nil
}

func handleProcessAuth(client: OpaquePointer, message: UnsafePointer<es_message_t>) {
    if let (rule, processName) = authorizeAuth(client: client, message: message) {
        XPCGlobals.server.integratorProxy?.processBlocked(rule: rule, processName: processName)
        es_respond_auth_result(client, message, ES_AUTH_RESULT_DENY, false)
    } else {
        es_respond_auth_result(client, message, ES_AUTH_RESULT_ALLOW, false)
    }
}

func authorizeOpen(client: OpaquePointer, message: UnsafePointer<es_message_t>) -> (FileRule, String)? {
    let fileNameRaw = message.pointee.event.open.file.pointee.path
    guard let fileName = String(
        data: Data(
            bytes: fileNameRaw.data,
            count: fileNameRaw.length
        ),
        encoding: .utf8
    ) else { return nil }
    for rule in ESGlobals.instance.fileRules {
        if rule.ruleOperator.apply(on: fileName, and: rule.path) {
            return (rule, fileName)
        }
    }
    return nil
}

func handleFileAuth(client: OpaquePointer, message: UnsafePointer<es_message_t>) {
    if let (rule, fileName) = authorizeOpen(client: client, message: message) {
        let fflag = message.pointee.event.open.fflag
        var flags: UInt32 = 0xffffffff
        var shouldNotify = false
        if !rule.read && fflag & FREAD != 0 {
            flags &= ~UInt32(FREAD)
            shouldNotify = true
        }
        if !rule.write && (fflag & FWRITE != 0 || fflag & FAPPEND != 0) {
            flags &= ~UInt32(FWRITE)
            flags &= ~UInt32(FAPPEND)
            shouldNotify = true
        }
        es_respond_flags_result(client, message, flags, false)
        if shouldNotify {
            XPCGlobals.server.integratorProxy?.fileBlocked(rule: rule, fileName: fileName)
        }
    } else {
        es_respond_flags_result(client, message, 0xffffffff, false)
    }
}

func eventHandler(client: OpaquePointer, message: UnsafePointer<es_message_t>) {
    es_retain_message(message)
    eventQueue.async {
        processEvent(client: client, message: message)
        es_release_message(message)
    }
    
    switch message.pointee.event_type {
    case ES_EVENT_TYPE_AUTH_EXEC:
        handleProcessAuth(client: client, message: message)
    case ES_EVENT_TYPE_AUTH_OPEN:
        handleFileAuth(client: client, message: message)
    default:
        ()
    }
}
