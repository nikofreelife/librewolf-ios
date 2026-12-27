// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/.

#import "GeckoHost.h"

@interface GeckoHostDispatcher : NSObject <SwiftEventDispatcher>
@end

@implementation GeckoHostDispatcher

- (void)attach:(id<GeckoEventDispatcher>)gecko {
}

- (void)dispatchToSwift:(NSString *)type
                message:(id)message
               callback:(id<EventCallback>)callback {
  NSLog(@"[host] no handler for %@", type);
  [callback sendError:nil];
}

- (BOOL)hasListener:(NSString *)type {
  return NO;
}

- (void)activate {
}

@end

@implementation GeckoHostRuntime {
  GeckoHostDispatcher *_dispatcher;
}

- (instancetype)init {
  if ((self = [super init])) {
    _dispatcher = [[GeckoHostDispatcher alloc] init];
  }
  return self;
}

- (id<SwiftEventDispatcher>)runtimeDispatcher {
  return _dispatcher;
}

- (id<SwiftEventDispatcher>)dispatcherByName:(const char *)name {
  return _dispatcher;
}

- (void)lockScreenOrientation:(NSUInteger)orientationMask
                   completion:(void (^)(GeckoOrientationLockResult))completion {
  completion(GeckoOrientationLockResultNotSupported);
}

- (void)unlockScreenOrientation {
}

- (void)showNotificationWithTag:(NSString *)tag
                          title:(NSString *)title
                           text:(NSString *)text
                         source:(NSString *)source
                         silent:(BOOL)silent {
}

- (void)closeNotificationWithTag:(NSString *)tag {
}

- (void)childProcessDidStartWithPID:(int32_t)pid
                        processType:(NSString *)processType {
  // A page process waits up to five seconds for this answer before it runs
  // anything, so reply at once.
  NSOperatingSystemVersion version =
      NSProcessInfo.processInfo.operatingSystemVersion;
  JITRuntimeInfo info = {0,
                         {(int32_t)version.majorVersion,
                          (int32_t)version.minorVersion,
                          (int32_t)version.patchVersion}};
  ReportJITStatusForChild(pid, false, info);
}

@end
