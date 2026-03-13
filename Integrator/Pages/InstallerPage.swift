import SwiftUI
import Combine

let glyphs: [AppMessage.Severity: String] = [
    .info: "ℹ️",
    .error: "❌",
    .success: "✅",
    .warning: "⚠️"
]

struct InstallerPage: View {
    @EnvironmentObject var installer: Installer
    @State var messages = [String]()
    
    var body: some View {
        VStack(alignment: .leading) {
            Text("Current state: \(installer.state.rawValue)")
                .font(.system(size: 30))
            
            HStack(spacing: 20) {
                Button {
                    installer.install()
                } label: {
                    Text("Install")
                        .padding()
                        .frame(width: 200)
                        .font(.system(size: 25))
                }
                .buttonStyle(PlainButtonStyle())
                .background(Color.green)
                
                Button {
                    installer.uninstall()
                } label: {
                    Text("Uninstall")
                        .padding()
                        .frame(width: 200)
                        .font(.system(size: 25))
                }
                .buttonStyle(PlainButtonStyle())
                .background(Color.red)
            }
            
            VStack {
                Text("Debug log:")
                    .padding(.vertical)
                    .font(.system(size: 25))
                
                List(Array(messages.enumerated()), id: \.1.self) { index, message in
                    Text(message)
                        .textSelection(.enabled)
                }
            }
            
        }
        .padding(25)
        .onReceive(Messaging.messages$) { received in
            DispatchQueue.main.async {
                for message in received {
                    messages.append("\(glyphs[message.severity]!) \(message.message)")
                }
            }
        }
        .onAppear {
            installer.check()
//            DatabaseConnections.events = EventsDatabase().connect()
//            events = DatabaseConnections.events.readEvents()
        }
    }
}
