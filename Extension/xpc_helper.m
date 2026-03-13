#import <Foundation/Foundation.h>
#import <os/log.h>
#import "xpc_helper.h"

@implementation AuditTokenXPCConnection
@synthesize auditToken;
@end

audit_token_t getToken(NSXPCConnection* connection) {
    return ((AuditTokenXPCConnection *)connection).auditToken;
}

SecCodeRef getCode(audit_token_t auditToken) {
    SecCodeRef code = NULL;
    SecCodeCopyGuestWithAttributes(
        NULL,
        (__bridge CFDictionaryRef _Nullable)(@{
            (__bridge NSString *)kSecGuestAttributeAudit: [NSData dataWithBytes:&auditToken length:sizeof(audit_token_t)]
        }),
        kSecCSDefaultFlags,
        &code
    );
    return code;
}

SecRequirementRef getRequirement(SecCodeRef ref, NSArray* identifiers, NSString* teamId) {
    SecRequirementRef requirementRef = NULL;
    NSMutableArray* mappedIdentifiers = [NSMutableArray array];
    [identifiers enumerateObjectsUsingBlock:^(id  _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
        NSString* quoted = [NSString stringWithFormat:@"identifier \"%@\"", obj];
        [mappedIdentifiers addObject:quoted];
    }];
    NSString* requirementString = [mappedIdentifiers componentsJoinedByString:@" or "];
    
    if (teamId != nil) {
        NSString* teamIdCheck = [NSString stringWithFormat:@"certificate leaf[subject.OU] = \"%@\"", teamId];
        requirementString = [NSString stringWithFormat:@"(%@) and %@", requirementString, teamIdCheck];
    }
    
    os_log(OS_LOG_DEFAULT, "checking identifiers: %{public}@", requirementString);
    SecRequirementCreateWithString((__bridge CFStringRef _Nonnull)(requirementString), kSecCSDefaultFlags, &requirementRef);
    return requirementRef;
}

bool checkRequirement(audit_token_t token, NSArray* identifiers, NSString* teamId) {
    bool success = false;
    SecCodeRef code = nil;
    SecRequirementRef req = nil;
    
    code = getCode(token);
    if (code == nil) {
        os_log(OS_LOG_DEFAULT, "Failed to get code ref");
        goto exit;
    }
    
    req = getRequirement(code, identifiers, teamId);
    if (req == nil) {
        os_log(OS_LOG_DEFAULT, "failed to compile requirement");
        goto exit;
    }
    
    success = SecCodeCheckValidity(code, kSecCSDefaultFlags, req) == errSecSuccess;
    
exit:
    if (req != nil) {
        CFRelease(req);
    }
    if (code != nil) {
        CFRelease(code);
    }
    
    return success;
}
