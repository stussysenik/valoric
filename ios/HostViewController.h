// HostViewController.h — Native iOS Host for Valoric Haxe GUI Workbench
// iOS UIKit wrapper embedding the canonical Haxe web face via WKWebView.

#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>

@interface HostViewController : UIViewController <WKNavigationDelegate, WKUIDelegate>
@property (nonatomic, strong) WKWebView *webView;
@end
