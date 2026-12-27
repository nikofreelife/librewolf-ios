// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/.

#import <UIKit/UIKit.h>

#import <GeckoView/GeckoViewSwiftSupport.h>
#import <GeckoView/IOSBootstrap.h>

// The engine reports to an embedding app through this object. The desktop
// interface runs inside the engine, so there is nothing to forward.
@interface GeckoHostRuntime : NSObject <SwiftGeckoViewRuntime>
@end
