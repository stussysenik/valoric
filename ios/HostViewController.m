// HostViewController.m — Native iOS Host implementation
// Loads local Haxe GUI (ui/index.html + bin/canvas.js) with touch & safe area insets.

#import "HostViewController.h"

@implementation HostViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    // No hardcoded background: the web view paints its own surface from
    // var(--semantic-surface-desk) in ds/valoric.css. A literal color here
    // would be a token leak (single-surface 1.2 refuse_dual_gui — the design
    // system lives in one file). The macOS host carries the same discipline.
    self.view.backgroundColor = [UIColor clearColor];

    WKWebViewConfiguration *config = [[WKWebViewConfiguration alloc] init];
    config.allowsInlineMediaPlayback = YES;
    config.defaultWebpagePreferences.allowsContentJavaScript = YES;

    self.webView = [[WKWebView alloc] initWithFrame:self.view.bounds configuration:config];
    self.webView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.webView.navigationDelegate = self;
    self.webView.UIDelegate = self;
    self.webView.scrollView.bounces = NO;
    self.webView.scrollView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;

    [self.view addSubview:self.webView];

    [self loadHaxeFace];
}

- (void)loadHaxeFace {
    NSURL *bundleURL = [[NSBundle mainBundle] resourceURL];
    NSURL *faceURL = [bundleURL URLByAppendingPathComponent:@"ui/index.html"];

    if (![[NSFileManager defaultManager] fileExistsAtPath:faceURL.path]) {
        // Fallback for dev mode
        faceURL = [bundleURL URLByAppendingPathComponent:@"index.html"];
    }

    if ([[NSFileManager defaultManager] fileExistsAtPath:faceURL.path]) {
        [self.webView loadFileURL:faceURL allowingReadAccessToURL:bundleURL];
    } else {
        NSLog(@"[Valoric iOS Host] Error: Haxe UI index.html missing from bundle.");
    }
}

- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation {
    [webView evaluateJavaScript:@"window.vlr ? window.vlr.menu() : 'ready'" completionHandler:^(id result, NSError *error) {
        if (error) {
            NSLog(@"[Valoric iOS Host] Command table evaluation error: %@", error.localizedDescription);
        } else {
            NSLog(@"[Valoric iOS Host] Haxe GUI initialized on iOS successfully: %@", result);
        }
    }];
}

- (BOOL)prefersStatusBarHidden {
    return YES;
}

@end
