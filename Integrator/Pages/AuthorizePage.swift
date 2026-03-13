import SwiftUI
import Combine

let rules$ = CurrentValueSubject<RulesContainer, Never>(.init(fileRules: [], processRules: []))

struct ProcessRuleView: View {
    @EnvironmentObject var processRule: ProcessRule
    
    var ruleDropdown: some View {
        HStack {
            Text("Process path")
            Picker("", selection: $processRule.ruleOperator) {
                ForEach(RuleOperator.allCases, id: \.self) { rule in
                    Text(rule.rawValue)
                }
            }
            TextField("", text: $processRule.path)
        }
    }
    
    var body: some View {
        ruleDropdown
    }
}

struct FileRuleView: View {
    @EnvironmentObject var fileRule: FileRule
    
    var ruleDropdown: some View {
        HStack {
            Text("File path")
            Picker("", selection: $fileRule.ruleOperator) {
                ForEach(RuleOperator.allCases, id: \.self) { rule in
                    Text(rule.rawValue)
                }
            }
            TextField("", text: $fileRule.path)
            Toggle(isOn: $fileRule.read) {
                Text("Read")
            }
            Toggle(isOn: $fileRule.write) {
                Text("Write")
            }
        }
    }
    
    var body: some View {
        ruleDropdown
    }
}


struct AuthorizePage: View {
    @State var processRules = [ProcessRule]()
    @State var fileRules = [FileRule]()
    
    var processes: some View {
        VStack {
            Text("Processes")
                .font(.system(size: 20))
            Button("+ New rule") {
                processRules.append(.init(path: "", ruleOperator: .contains))
            }
            ForEach(Array(processRules.enumerated()), id: \.element.id) { index, rule in
                HStack {
                    ProcessRuleView()
                        .environmentObject(rule)
                    Button("X") {
                        processRules.remove(at: index)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
    
    var files: some View {
        VStack {
            Text("Files")
                .font(.system(size: 20))
            Button("+ New rule") {
                fileRules.append(.init(path: "", ruleOperator: .contains, read: false, write: false, execute: false))
            }
            ForEach(Array(fileRules.enumerated()), id: \.element.id) { index, rule in
                HStack {
                    FileRuleView()
                        .environmentObject(rule)
                    Button("X") {
                        fileRules.remove(at: index)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
    
    var body: some View {
        VStack {
            Button("Update") {
                XPCGlobals.integrator.setRules(processRules: processRules, fileRules: fileRules)
            }
            HStack(alignment: .top) {
                processes
                Divider()
                files
            }
        }
        .onReceive(rules$) { rules in
            processRules = rules.processRules
            fileRules = rules.fileRules
        }
    }
}
