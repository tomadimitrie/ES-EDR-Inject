#ifndef utils_h
#define utils_h

#include <EndpointSecurity/EndpointSecurity.h>

void cmdLineFromEsEvent(
    const es_message_t* _Nonnull event,
    int* _Nonnull argc,
    char* _Nonnull * _Nullable argvStart,
    char* _Nonnull * _Nullable argvEnd
);

#endif /* utils_h */
