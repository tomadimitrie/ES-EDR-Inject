import Foundation

@objc class XPCClient: NSObject {
    var connection: NSXPCConnection!
    var service: XPCClientToServerProtocol!
    var id: String?
    
    @objc func setup() {
        connection = NSXPCConnection(machServiceName: kXPCDriver, options: .privileged)
        connection.remoteObjectInterface = NSXPCInterface(with: XPCClientToServerProtocol.self)
        
        connection.interruptionHandler = {
            print("interrupt (client)")
        }
        
        connection.resume()
        
        service = connection.remoteObjectProxyWithErrorHandler { error in
            print("XPC error (client): \(error.localizedDescription)")
        } as? XPCClientToServerProtocol
        print("connected to XPC")
        
        if let bundleIdentifier = Bundle.main.bundleIdentifier {
            service.clientConnect(bundleIdentifier: bundleIdentifier) { id in
                self.id = id
                print("got id \(id) from server")
            }
        }
    }
    
    @objc func sendExploitNotification(technique: String) {
        guard let id else {
            return
        }
        service.exploitBlocked(id: id, technique: technique)
    }
}
