// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/.

#import "GeckoHost.h"

// Holds the engine's top-level windows. Menus and panels are children of the
// window they belong to, so the engine places those by itself.
@interface DesktopViewController : UIViewController
+ (instancetype)shared;
- (void)showEngineView:(UIView *)view;
@end

@implementation DesktopViewController

+ (instancetype)shared {
  static DesktopViewController *controller;
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    controller = [[DesktopViewController alloc] init];
  });
  return controller;
}

- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor = [UIColor colorWithRed:0x1c / 255.0
                                              green:0x1b / 255.0
                                               blue:0x22 / 255.0
                                              alpha:1];
}

- (UIStatusBarStyle)preferredStatusBarStyle {
  return UIStatusBarStyleLightContent;
}

- (void)showEngineView:(UIView *)view {
  if (view.superview && view.superview != self.view) {
    return;
  }
  NSLog(@"[host] window %@", view);
  [self.view addSubview:view];
  [self.view setNeedsLayout];
  [view setNeedsDisplay];
}

- (void)viewSafeAreaInsetsDidChange {
  [super viewSafeAreaInsetsDidChange];
  [self.view setNeedsLayout];
}

- (void)viewDidLayoutSubviews {
  [super viewDidLayoutSubviews];
  // Stay clear of the status bar and the rounded side areas; the page may run
  // under the home indicator.
  UIEdgeInsets insets = self.view.safeAreaInsets;
  insets.bottom = 0;
  CGRect frame = UIEdgeInsetsInsetRect(self.view.bounds, insets);
  for (UIView *view in self.view.subviews) {
    view.frame = frame;
  }
}

@end

@interface DesktopSceneDelegate : UIResponder <UIWindowSceneDelegate>
@property(nonatomic, strong) UIWindow *window;
@end

@implementation DesktopSceneDelegate

- (void)scene:(UIScene *)scene
    willConnectToSession:(UISceneSession *)session
                 options:(UISceneConnectionOptions *)options {
  self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
  self.window.rootViewController = [DesktopViewController shared];
  [self.window makeKeyAndVisible];
}

@end

int main(int argc, char *argv[]) {
  @autoreleasepool {
    [NSNotificationCenter.defaultCenter
        addObserverForName:@"GeckoView.DidShow"
                    object:nil
                     queue:nil
                usingBlock:^(NSNotification *notification) {
                  [[DesktopViewController shared]
                      showEngineView:notification.object];
                }];
    return MainProcessInit(argc, argv, [[GeckoHostRuntime alloc] init]);
  }
}
