// Host.m — the macOS application. It owns a window, a web view and a menu
// bar, and nothing else: no state, no drawing, no command of its own. The
// face inside the window is the same DOM face the canvas gate reviews; the
// menus are ui.Shell's command table read across the JS boundary.
//
// D34/D63: a thin native shell, so the chrome stays one implementation and
// the artboard's renderer stays the swappable slot.

#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>
#import <os/log.h>

// The app is launched by the Finder as often as by a shell, and a Finder
// launch has no stderr anyone will ever read — an app that refused would just
// vanish. Everything the host does or refuses goes to the system's unified
// log under one subsystem, readable while it runs:
//
//   log stream --predicate 'subsystem == "com.valoric.app"' --level info
//
// Strings are marked {public}: os_log redacts dynamic strings by default, and
// a redacted diagnostic is not a diagnostic.
static os_log_t L;

// A menu item carries its command name and hands it back on activation. This
// is the whole dispatch path — there is no table on this side to fall out of
// step with the one in the face.
@interface Host : NSObject <NSApplicationDelegate, WKNavigationDelegate>
@property(strong) NSWindow *window;
@property(strong) WKWebView *web;
@end

@implementation Host

- (NSURL *)face {
  NSURL *res = [[NSBundle mainBundle] resourceURL];
  return [res URLByAppendingPathComponent:@"ui/index.html"];
}

- (void)applicationDidFinishLaunching:(NSNotification *)note {
  NSRect frame = NSMakeRect(0, 0, 1440, 900);
  self.window = [[NSWindow alloc]
      initWithContentRect:frame
                styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |
                          NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable
                  backing:NSBackingStoreBuffered
                    defer:NO];
  self.window.title = @"Valoric";
  self.window.minSize = NSMakeSize(880, 560);
  [self.window center];

  WKWebViewConfiguration *cfg = [[WKWebViewConfiguration alloc] init];
  self.web = [[WKWebView alloc] initWithFrame:frame configuration:cfg];
  self.web.navigationDelegate = self;
  self.web.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  self.window.contentView = self.web;

  // Read access is the bundle's Resources and no wider: the app carries its
  // face and reaches for nothing on disk or on a network.
  [self.web loadFileURL:[self face]
      allowingReadAccessToURL:[[NSBundle mainBundle] resourceURL]];

  [self.window makeKeyAndOrderFront:nil];
  [NSApp activateIgnoringOtherApps:YES];
  os_log_info(L, "launch: loading %{public}@", [self face].path);
}

// A refusal is the host's only exit that is not the user quitting, so it is
// stated twice: to the log, which a Finder launch still reaches, and to
// stderr, which a shell launch and the gate read.
- (void)refuse:(NSString *)why {
  os_log_fault(L, "refused: %{public}@", why);
  fprintf(stderr, "refused: %s\n", why.UTF8String);
  exit(1);
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)app {
  return YES;
}

// The menus are built once the face has run, because the face is where the
// command table lives. A face that did not expose it is a broken build, not a
// degraded one — the host refuses rather than draw a menu bar of its own.
- (void)webView:(WKWebView *)web didFinishNavigation:(WKNavigation *)nav {
  [web evaluateJavaScript:@"window.vlr ? window.vlr.menu() : null"
        completionHandler:^(id result, NSError *err) {
          if (![result isKindOfClass:[NSString class]]) {
            [self refuse:err ? err.localizedDescription
                             : @"the face exposed no command table"];
            return;
          }
          [self build:(NSString *)result];
        }];
}

// The three ways the window goes blank without the app going away. Each one
// used to be silent — the face would simply not be there and nothing on the
// machine would say why.
- (void)webView:(WKWebView *)web didFailNavigation:(WKNavigation *)nav withError:(NSError *)err {
  [self refuse:[NSString stringWithFormat:@"the face failed to load: %@",
                                          err.localizedDescription]];
}

- (void)webView:(WKWebView *)web
    didFailProvisionalNavigation:(WKNavigation *)nav
                       withError:(NSError *)err {
  [self refuse:[NSString stringWithFormat:@"the face was never reached: %@",
                                          err.localizedDescription]];
}

// A terminated content process leaves a window that is blank rather than
// wrong, which is the one failure a person cannot tell from a slow start.
// Reload once and say so; a second termination is a refusal, not a loop.
- (void)webViewWebContentProcessDidTerminate:(WKWebView *)web {
  static BOOL retried = NO;
  if (retried) {
    [self refuse:@"the face's content process terminated twice"];
    return;
  }
  retried = YES;
  os_log_error(L, "the face's content process terminated — reloading once");
  [web loadFileURL:[self face] allowingReadAccessToURL:[[NSBundle mainBundle] resourceURL]];
}

- (void)build:(NSString *)json {
  NSError *err = nil;
  NSArray *bar = [NSJSONSerialization
      JSONObjectWithData:[json dataUsingEncoding:NSUTF8StringEncoding]
                 options:0
                   error:&err];
  if (![bar isKindOfClass:[NSArray class]]) {
    [self refuse:[NSString stringWithFormat:@"the command table did not parse: %@",
                                            err.localizedDescription]];
    return;
  }

  NSMenu *root = [[NSMenu alloc] init];

  // The application menu is macOS's, not the face's: the only items the host
  // owns are the ones every Mac app is expected to carry.
  NSMenuItem *appItem = [[NSMenuItem alloc] init];
  NSMenu *app = [[NSMenu alloc] init];
  [app addItemWithTitle:@"About Valoric"
                 action:@selector(orderFrontStandardAboutPanel:)
          keyEquivalent:@""];
  [app addItem:[NSMenuItem separatorItem]];
  [app addItemWithTitle:@"Hide Valoric" action:@selector(hide:) keyEquivalent:@"h"];
  [app addItem:[NSMenuItem separatorItem]];
  [app addItemWithTitle:@"Quit Valoric" action:@selector(terminate:) keyEquivalent:@"q"];
  appItem.submenu = app;
  [root addItem:appItem];

  for (NSDictionary *group in bar) {
    NSArray *items = group[@"items"];
    if (items.count == 0) continue;  // an empty menu is chrome that does nothing
    NSMenuItem *head = [[NSMenuItem alloc] init];
    NSMenu *menu = [[NSMenu alloc] initWithTitle:group[@"name"]];
    for (NSDictionary *cmd in items) {
      NSMenuItem *item =
          [[NSMenuItem alloc] initWithTitle:cmd[@"name"]
                                     action:@selector(fire:)
                              keyEquivalent:cmd[@"key"]];
      item.target = self;
      item.representedObject = cmd[@"name"];
      [menu addItem:item];
    }
    head.submenu = menu;
    [root addItem:head];
  }

  // The window menu is the system's own, so minimise and zoom behave the way
  // every other Mac app behaves.
  NSMenuItem *winItem = [[NSMenuItem alloc] init];
  NSMenu *win = [[NSMenu alloc] initWithTitle:@"Window"];
  [win addItemWithTitle:@"Minimize" action:@selector(performMiniaturize:) keyEquivalent:@"m"];
  [win addItemWithTitle:@"Zoom" action:@selector(performZoom:) keyEquivalent:@""];
  winItem.submenu = win;
  [root addItem:winItem];
  NSApp.windowsMenu = win;

  NSApp.mainMenu = root;

  NSUInteger n = 0;
  for (NSDictionary *group in bar) n += [group[@"items"] count];
  os_log_info(L, "menu bar: %lu commands in %lu menus, read from the face",
              (unsigned long)n, (unsigned long)bar.count);
}

- (void)fire:(NSMenuItem *)item {
  NSData *quoted = [NSJSONSerialization dataWithJSONObject:item.representedObject
                                                   options:NSJSONWritingFragmentsAllowed
                                                     error:nil];
  NSString *name = [[NSString alloc] initWithData:quoted encoding:NSUTF8StringEncoding];
  NSString *js = [NSString stringWithFormat:@"window.vlr.run(%@)", name];
  os_log_info(L, "command: %{public}@", item.representedObject);
  [self.web evaluateJavaScript:js
             completionHandler:^(id result, NSError *err) {
               // A command that throws in the face would otherwise be a menu
               // item that looks like it worked.
               if (err) os_log_error(L, "command %{public}@ threw: %{public}@",
                                     item.representedObject, err.localizedDescription);
             }];
}

@end

int main(int argc, const char *argv[]) {
  @autoreleasepool {
    L = os_log_create("com.valoric.app", "host");
    NSApplication *app = [NSApplication sharedApplication];
    app.activationPolicy = NSApplicationActivationPolicyRegular;
    Host *host = [[Host alloc] init];
    app.delegate = host;
    // The delegate is the only strong reference the runtime needs; NSApp does
    // not retain it.
    CFRetain((__bridge CFTypeRef)host);
    [app run];
  }
  return 0;
}
