import Foundation

@objc(RuleOperator) enum RuleOperator: Int, RawRepresentable, CaseIterable {
    typealias RawValue = String
    
    case equals
    case contains
    case startsWith
    case endsWith
    
    var rawValue: String {
        switch self {
        case .equals:
            return "equals"
        case .contains:
            return "contains"
        case .startsWith:
            return "starts with"
        case .endsWith:
            return "ends with"
        }
    }
    
    init?(rawValue: String) {
        switch rawValue {
        case "equals":
            self = .equals
        case "contains":
            self = .contains
        case "starts with":
            self = .startsWith
        case "ends with":
            self = .endsWith
        default:
            return nil
        }
    }
    
    func apply(on left: String, and right: String) -> Bool {
        switch self {
        case .equals:
            return left == right
        case .contains:
            return left.contains(right)
        case .startsWith:
            return left.hasPrefix(right)
        case .endsWith:
            return left.hasSuffix(right)
        default:
            return false
        }
    }
}

@objc(ProcessRule) class ProcessRule: NSObject, Identifiable, ObservableObject {
    let id: String
    @Published var path: String
    @Published var ruleOperator: RuleOperator
    
    @objc init(path: String, ruleOperator: RuleOperator) {
        self.id = UUID().uuidString
        self.path = path
        self.ruleOperator = ruleOperator
    }
    
    required init?(coder: NSCoder) {
        self.id = coder.decodeObject(of: NSString.self, forKey: "id")! as String
        self.path = coder.decodeObject(of: NSString.self, forKey: "path")! as String
        self.ruleOperator = RuleOperator(rawValue: coder.decodeObject(of: NSString.self, forKey: "ruleOperator")! as String)!
    }
    
    override var description: String {
        "process rule: id = \(id), path = \(path), operator = \(ruleOperator.rawValue)"
    }
}

extension ProcessRule: NSSecureCoding {
    static var supportsSecureCoding: Bool {
        true
    }
    
    func encode(with coder: NSCoder) {
        coder.encode(id, forKey: "id")
        coder.encode(path, forKey: "path")
        coder.encode(ruleOperator.rawValue, forKey: "ruleOperator")
    }
}

@objc(FileRule) class FileRule: NSObject, Identifiable, ObservableObject {
    let id: String
    @Published var path: String
    @Published var ruleOperator: RuleOperator
    @Published var read: Bool
    @Published var write: Bool
    
    @objc init(path: String, ruleOperator: RuleOperator, read: Bool, write: Bool, execute: Bool) {
        self.id = UUID().uuidString
        self.path = path
        self.ruleOperator = ruleOperator
        self.read = read
        self.write = write
    }
    
    required init?(coder: NSCoder) {
        self.id = coder.decodeObject(of: NSString.self, forKey: "id")! as String
        self.path = coder.decodeObject(of: NSString.self, forKey: "path")! as String
        self.ruleOperator = RuleOperator(rawValue: coder.decodeObject(of: NSString.self, forKey: "ruleOperator")! as String)!
        self.read = coder.decodeBool(forKey: "read")
        self.write = coder.decodeBool(forKey: "write")
    }
    
    override var description: String {
        "file rule: id = \(id), path = \(path), operator = \(ruleOperator.rawValue), read: \(read), write: \(write)"
    }
}

extension FileRule: NSSecureCoding {
    static var supportsSecureCoding: Bool {
        true
    }
    
    func encode(with coder: NSCoder) {
        coder.encode(id, forKey: "id")
        coder.encode(path, forKey: "path")
        coder.encode(ruleOperator.rawValue, forKey: "ruleOperator")
        coder.encode(read, forKey: "read")
        coder.encode(write, forKey: "write")
    }
}

@objc(RulesContainer) class RulesContainer: NSObject {
    let fileRules: [FileRule]
    let processRules: [ProcessRule]
    
    @objc init(fileRules: [FileRule], processRules: [ProcessRule]) {
        self.fileRules = fileRules
        self.processRules = processRules
    }
    
    required init?(coder: NSCoder) {
        self.fileRules = coder.decodeArrayOfObjects(ofClass: FileRule.self, forKey: "fileRules")!
        self.processRules = coder.decodeArrayOfObjects(ofClass: ProcessRule.self, forKey: "processRules")!
    }
}

extension RulesContainer: NSSecureCoding {
    static var supportsSecureCoding: Bool {
        true
    }
    
    func encode(with coder: NSCoder) {
        coder.encode(fileRules as NSArray, forKey: "fileRules")
        coder.encode(processRules as NSArray, forKey: "processRules")
    }
}
