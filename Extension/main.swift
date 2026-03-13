import Foundation
import EndpointSecurity
import os.log

guard let _ = try? setup() else {
    exit(EXIT_FAILURE)
}

let defaultEvents = [ES_EVENT_TYPE_AUTH_EXEC, ES_EVENT_TYPE_AUTH_OPEN]

if es_new_client(&ESGlobals.instance.client, eventHandler) != ES_NEW_CLIENT_RESULT_SUCCESS {
    os_log("Failed to create ES client", type: .error)
    exit(EXIT_FAILURE)
}
os_log("Created ES client!")
es_mute_path(ESGlobals.instance.client, "/Library/Endpoint", ES_MUTE_PATH_TYPE_TARGET_PREFIX)
es_subscribe(ESGlobals.instance.client, defaultEvents, UInt32(defaultEvents.count))

dispatchMain()
