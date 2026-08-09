// AppDelegate.m — Valoric iOS Application Delegate implementation

#import "AppDelegate.h"
#import "HostViewController.h"

@implementation AppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    HostViewController *hostVC = [[HostViewController alloc] init];
    self.window.rootViewController = hostVC;
    [self.window makeKeyAndVisible];
    return YES;
}

@end
