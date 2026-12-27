// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/.

// Runs one engine child process (a page, the network, the GPU).

#import <dlfcn.h>
#import <objc/runtime.h>

#import "GeckoHost.h"

@protocol BootstrapPing
- (void)ping;
@end

@interface NSXPCConnection (Private)
- (xpc_connection_t)_xpcConnection;
@end

@interface ReynardHelperMain
    : NSObject <GeckoProcessExtension, NSExtensionRequestHandling>
@end

@implementation ReynardHelperMain

static NSXPCConnection *sConnection;

- (void)beginRequestWithExtensionContext:(NSExtensionContext *)context {
  dispatch_async(dispatch_get_main_queue(), ^{
    NSExtensionItem *input = context.inputItems.firstObject;
    NSXPCListenerEndpoint *endpoint =
        input.userInfo[@"ReynardXPCListenerEndpoint"];
    if (sConnection || !endpoint) {
      [context cancelRequestWithError:
                   [NSError errorWithDomain:@"LibreWolf.Helper"
                                       code:1
                                   userInfo:nil]];
      return;
    }

    sConnection = [[NSXPCConnection alloc] initWithListenerEndpoint:endpoint];
    sConnection.remoteObjectInterface =
        [NSXPCInterface interfaceWithProtocol:@protocol(BootstrapPing)];
    [sConnection resume];
    ChildProcessInit([sConnection _xpcConnection], self,
                     [[GeckoHostRuntime alloc] init]);
    [[sConnection remoteObjectProxyWithErrorHandler:^(NSError *error) {
      NSLog(@"[helper] %@", error);
    }] ping];
  });
}

- (void)lockdownSandbox:(NSString *)revision {
}

@end

static void DoNothing(void) {}

__attribute__((used, visibility("default"))) int NSExtensionMain(int argc,
                                                                 char *argv[]) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wundeclared-selector"
  // The listener endpoint is not on the list of classes an extension may
  // receive, so skip that check.
  method_setImplementation(
      class_getInstanceMethod(
          NSClassFromString(@"NSXPCDecoder"),
          @selector(_validateAllowedClass:forKey:allowingInvocations:)),
      (IMP)DoNothing);
#pragma clang diagnostic pop

  int (*original)(int, char **) =
      (int (*)(int, char **))dlsym(RTLD_NEXT, "NSExtensionMain");
  return original(argc, argv);
}
