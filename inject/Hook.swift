import Foundation

@objc(Hook)
class Hook: NSObject, Identifiable {
    @objc let id: String
    @objc let address: UnsafeMutableRawPointer
    @objc let argCount: Int
    
    @objc init(id: String, address: UnsafeMutableRawPointer, argCount: Int) {
        self.id = id
        self.address = address
        self.argCount = argCount
    }
}
