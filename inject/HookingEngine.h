#import <Foundation/Foundation.h>
#import <keystone/keystone.h>

NS_ASSUME_NONNULL_BEGIN

@interface HookingEngine : NSObject

@property ks_engine* ksEngine;

- (void) hookAll;

@end

NS_ASSUME_NONNULL_END

