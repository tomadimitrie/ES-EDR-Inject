import SwiftUI
import SystemExtensions

extension String: @retroactive Identifiable {
    public var id: Self {
        self
    }
}

struct ContentView: View {
    @StateObject var installer = Installer()
    @State private var alertString: String?
    
    var body: some View {
        TabView {
            InstallerPage()
                .tabItem {
                    Text("Installer")
                }
            
            if installer.state == .installed {
                MonitorPage()
                    .tabItem {
                        Text("Monitor")
                    }
                AuthorizePage()
                    .tabItem {
                        Text("Authorize")
                    }

            }
        }
        .padding()
        .environmentObject(installer)
        .onReceive(Messaging.messages$) { value in
            for message in value {
                if message.type == .info {
                    continue
                }
                alertString = message.message
            }
        }
        .alert(item: $alertString) { string in
            Alert(title: Text("Info"), message: Text(string))
        }
    }
}
