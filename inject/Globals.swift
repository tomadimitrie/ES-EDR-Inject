import Foundation
import Darwin

@objc(HookCallback)
class HookCallback: NSObject {
    @objc var callback: callbackPtr
    
    @objc init(callback: callbackPtr) {
        self.callback = callback
    }
}

@objc(Globals)
class Globals: NSObject {
    @objc public static var client: XPCClient?
    @objc public static var hookedFunctions = [Hook]()
    @objc public static var callbacks = [[HookCallback]]()
}
