import SwiftUI
import EndpointSecurity
import Combine

extension es_event_type_t: @retroactive Hashable {}

let subscribedEvents$ = CurrentValueSubject<[SubscribableEvent], Never>([])

struct MonitorPage: View {
    @ObservedObject var eventsStorage = Storages.events
    @State var selectedEvents = Set<SubscribableEvent>()
    
    var body: some View {
        VStack(alignment: .leading) {
            List([SubscribableEvent.notifyExec, SubscribableEvent.notifyFork, SubscribableEvent.notifyOpen]) { event in
                HStack {
                    Group {
                        if selectedEvents.contains(event) {
                            Text("✅")
                        } else {
                            Text("")
                        }
                    }
                    .frame(width: 20)
                    Text(event.rawValue)
                        .onTapGesture {
                            if selectedEvents.contains(event) {
                                selectedEvents.remove(event)
                            } else {
                                selectedEvents.insert(event)
                            }
                        }
                }
            }
            Button("Subscribe") {
                XPCGlobals.integrator.subscribe(events: Array(selectedEvents).map { $0.enumValue })
            }
            
            Text("Events:")
                .padding(.vertical)
                .font(.system(size: 25))
            
            Table(eventsStorage.events) {
                TableColumn("ID", value: \.id)
                TableColumn("Type") { event in
                    Text(SubscribableEvent.fromUInt32(UInt32(event.type)).stringValue)
                }
                TableColumn("PID") { event in
                    Text(String(event.pid))
                }
                TableColumn("PPID") { event in
                    Text(String(event.ppid))
                }
                TableColumn("Date") { event in
                    Text(event.occurredAt.formatted())
                }
                TableColumn("Path") { event in
                    Text(event.processPath)
                }
                TableColumn("Target File") { event in
                    Text(event.targetFile)
                }
                TableColumn("File fflag") { event in
                    Text(String(event.fileFflag))
                }
                TableColumn("Command line") { event in
                    Text(event.commandLine)
                }
            }
        }
        .onAppear {
            DispatchQueue.main.async {
                for event in subscribedEvents$.value {
                    selectedEvents.insert(event)
                }
            }
            _ = subscribedEvents$.sink { events in
                DispatchQueue.main.async {
                    selectedEvents.removeAll()
                    for event in events {
                        selectedEvents.insert(event)
                    }
                }
            }
        }
    }
}
