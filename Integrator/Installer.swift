import SystemExtensions
import Combine

enum AppMessageType {
    case info
    case exploitBlocked
    case processBlocked
    case fileBlocked
}

struct AppMessage {
    enum Severity {
        case info
        case error
        case warning
        case success
    }
    
    let message: String
    let severity: Severity
    let type: AppMessageType
    
    init(message: String, severity: Severity, type: AppMessageType = .info) {
        self.message = message
        self.severity = severity
        self.type = type
    }
}

enum InstallerState: String {
    case checking = "Checking state"
    case installed = "Installed"
    case notInstalled = "Not installed"
    case installing = "Installing"
    case uninstalling = "Uninstalling"
    case awaitingApproval = "Awaiting approval"
    case error = "Error"
}

enum RequestType {
    case install
    case uninstall
}

class Installer: NSObject, ObservableObject {
    var currentRequest: OSSystemExtensionRequest? = nil
    @Published var state: InstallerState = .checking
    var requestType: RequestType?
    
    var messages$: PassthroughSubject<[AppMessage], Never> {
        Messaging.messages$
    }
    
    func check() {
        let task = Process()
        task.executableURL = URL(filePath: "/usr/bin/systemextensionsctl")
        task.arguments = ["list"]
        let outputPipe = Pipe()
        task.standardOutput = outputPipe
        guard let _ = try? task.run() else { return }
        guard let outputData = try? outputPipe.fileHandleForReading.readToEnd() else { return }
        guard let output = String(data: outputData, encoding: .utf8) else { return }
    
        let pattern = #"^\s*\*\s*\*\s*\#(kTeamID)\s*\#(kBundleIdentifier.replacingOccurrences(of: ".", with: #"\."#))"#
        guard let regex = try? Regex(pattern) else { return }
        
        var isEnabled = false
        
        for line in output.components(separatedBy: "\n") {
            if line.contains(regex) {
                isEnabled = true
            }
        }
     
        if isEnabled {
            state = .installed
        } else {
            state = .notInstalled
        }
    }
    
    func install() {
        if currentRequest != nil {
            messages$.send([.init(message: "Another request is in progress", severity: .error)])
            return
        }
        state = .installing
        messages$.send([.init(message: "Beginning installation...", severity: .info)])
        let request = OSSystemExtensionRequest.activationRequest(
            forExtensionWithIdentifier: kBundleIdentifier,
            queue: .main
        )
        request.delegate = self
        OSSystemExtensionManager.shared.submitRequest(request)
        currentRequest = request
        requestType = .install
        messages$.send([.init(message: "Installation submitted", severity: .info)])
    }
    
    func uninstall() {
        if currentRequest != nil {
            messages$.send([.init(message: "Another request is in progress", severity: .error)])
            return
        }
        state = .uninstalling
        messages$.send([.init(message: "Beginning uninstallation...", severity: .info)])
        let request = OSSystemExtensionRequest.deactivationRequest(
            forExtensionWithIdentifier: kBundleIdentifier,
            queue: .main
        )
        request.delegate = self
        OSSystemExtensionManager.shared.submitRequest(request)
        currentRequest = request
        requestType = .uninstall
        messages$.send([.init(message: "Uninstallation submitted", severity: .info)])
    }
}

extension Installer: OSSystemExtensionRequestDelegate {
    func request(
        _ request: OSSystemExtensionRequest,
        actionForReplacingExtension existing: OSSystemExtensionProperties,
        withExtension ext: OSSystemExtensionProperties
    ) -> OSSystemExtensionRequest.ReplacementAction {
        messages$.send([.init(message: "Got upgrade request from \(existing.bundleVersion) to \(ext.bundleVersion)", severity: .info)])
        return .replace
    }
    
    func request(_ request: OSSystemExtensionRequest, didFinishWithResult result: OSSystemExtensionRequest.Result) {
        if request !== currentRequest {
            messages$.send([.init(message: "Request mismatch", severity: .error)])
            return
        }
        let message = requestType == .install ? "Installed" : "Uninstalled"
        messages$.send([.init(message: "\(message) successfully", severity: .success)])
        if requestType == .install {
            state = .installed
        } else {
            state = .notInstalled
        }
        currentRequest = nil
        requestType = nil
        XPCGlobals.integrator.setup()
    }
    
    func request(_ request: OSSystemExtensionRequest, didFailWithError error: Error) {
        if request !== currentRequest {
            messages$.send([.init(message: "Request mismatch", severity: .error)])
            return
        }
        let message = requestType == .install ? "Installation" : "Uninstallation"
        messages$.send([.init(message: "\(message) failed with error: \((error as NSError).description)", severity: .error)])
        currentRequest = nil
        state = .error
        requestType = nil
    }
    
    func requestNeedsUserApproval(_ request: OSSystemExtensionRequest) {
        if request !== currentRequest {
            messages$.send([.init(message: "Request mismatch", severity: .error)])
            return
        }
        messages$.send([.init(message: "Awaiting approval...", severity: .info)])
        state = .awaitingApproval
    }
}
