#ifndef xpc_helper_h
#define xpc_helper_h

#import <Foundation/Foundation.h>

@interface AuditTokenXPCConnection: NSXPCConnection
{
    audit_token_t auditToken;
}
@property audit_token_t auditToken;
@end

audit_token_t getToken(NSXPCConnection* connection);

SecCodeRef getCode(audit_token_t auditToken);

SecRequirementRef getRequirement(SecCodeRef ref, NSArray* identifiers, NSString* teamId);

bool checkRequirement(audit_token_t token, NSArray* identifiers, NSString* teamId);

#endif /* xpc_helper_h */
