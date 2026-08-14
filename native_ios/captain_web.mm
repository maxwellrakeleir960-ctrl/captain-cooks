// captain_web.mm — Captain Cooks in-app WKWebView.
//
// Godot 4.7 dropped the old static-library iOS plugin system; the only native hook
// left is godot_apple_embedded_plugins_initialize(). So this plugin is a single .mm
// compiled straight into the exported app, registering an Engine singleton that
// GDScript drives through autoload/porthole.gd.
//
// Purpose: the 18+ age gate's Terms and Privacy links must open *inside* the app.
// Bouncing a player out to Safari mid-gate loses them, and on a simulated-gambling
// title the gate is the first thing a reviewer taps.
//
// Injected into the exported Xcode project by inject_ios_natives.py, which runs
// after every export (Godot regenerates build/ios/ each time).

#include <TargetConditionals.h>
#ifndef IOS_ENABLED
#define IOS_ENABLED
#endif
#ifndef APPLE_EMBEDDED_ENABLED
#define APPLE_EMBEDDED_ENABLED
#endif
#ifndef UNIX_ENABLED
#define UNIX_ENABLED
#endif
#if TARGET_OS_SIMULATOR && !defined(IOS_SIMULATOR)
#define IOS_SIMULATOR
#endif

#include "core/config/engine.h"
#include "core/object/class_db.h"
#include "core/object/object.h"
#include "core/string/print_string.h"
#include "core/string/ustring.h"

#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>

// STYLE.md "Abyss navy" #0A1526 — the chrome must match the game behind it, or the
// gate reads as a different app the moment a link is tapped.
static const CGFloat kAbyssR = 0x0A / 255.0;
static const CGFloat kAbyssG = 0x15 / 255.0;
static const CGFloat kAbyssB = 0x26 / 255.0;

@interface CaptainWebController : UIViewController <WKNavigationDelegate>
@property(nonatomic, strong) WKWebView *web;
@property(nonatomic, copy) NSString *startURL;
@end

@implementation CaptainWebController

- (void)viewDidLoad {
	[super viewDidLoad];

	self.view.backgroundColor = [UIColor colorWithRed:kAbyssR green:kAbyssG blue:kAbyssB alpha:1.0];

	WKWebViewConfiguration *cfg = [[WKWebViewConfiguration alloc] init];
	cfg.defaultWebpagePreferences.allowsContentJavaScript = YES;

	WKWebView *w = [[WKWebView alloc] initWithFrame:self.view.bounds configuration:cfg];
	w.translatesAutoresizingMaskIntoConstraints = NO;
	w.navigationDelegate = self;
	w.allowsBackForwardNavigationGestures = YES;
	w.backgroundColor = [UIColor whiteColor];
	w.opaque = YES;
	[self.view addSubview:w];
	self.web = w;

	[NSLayoutConstraint activateConstraints:@[
		[w.topAnchor constraintEqualToAnchor:self.view.topAnchor],
		[w.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
		[w.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
		[w.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
	]];

	UIColor *chromeBG = [UIColor colorWithRed:kAbyssR green:kAbyssG blue:kAbyssB alpha:0xCC / 255.0];
	UILayoutGuide *safe = self.view.safeAreaLayoutGuide;

	UIButton *back = [self chromeButton:@"‹ Back" fontSize:16 bg:chromeBG];
	[back addTarget:self action:@selector(onBack) forControlEvents:UIControlEventTouchUpInside];
	[self.view addSubview:back];
	[NSLayoutConstraint activateConstraints:@[
		[back.topAnchor constraintEqualToAnchor:safe.topAnchor constant:78],
		[back.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:12],
	]];

	UIButton *close = [self chromeButton:@"✕" fontSize:18 bg:chromeBG];
	[close addTarget:self action:@selector(onClose) forControlEvents:UIControlEventTouchUpInside];
	[self.view addSubview:close];
	[NSLayoutConstraint activateConstraints:@[
		[close.topAnchor constraintEqualToAnchor:safe.topAnchor constant:78],
		[close.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-12],
	]];

	if (self.startURL.length > 0) {
		NSURL *url = [NSURL URLWithString:self.startURL];
		if (url) {
			[w loadRequest:[NSURLRequest requestWithURL:url]];
		}
	}
}

- (UIButton *)chromeButton:(NSString *)title fontSize:(CGFloat)size bg:(UIColor *)bg {
	UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
	b.translatesAutoresizingMaskIntoConstraints = NO;
	[b setTitle:title forState:UIControlStateNormal];
	[b setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
	b.titleLabel.font = [UIFont systemFontOfSize:size];
	b.backgroundColor = bg;
	b.contentEdgeInsets = UIEdgeInsetsMake(8, 14, 8, 14);
	b.layer.cornerRadius = 6;
	return b;
}

- (void)onBack {
	if (self.web && self.web.canGoBack) {
		[self.web goBack];
	}
}

- (void)onClose {
	extern void captain_web_did_dismiss();
	__weak CaptainWebController *weakSelf = self;
	[self dismissViewControllerAnimated:NO completion:^{
		(void)weakSelf;
		captain_web_did_dismiss();
	}];
}

- (UIStatusBarStyle)preferredStatusBarStyle {
	return UIStatusBarStyleLightContent;
}

@end

static CaptainWebController *s_controller = nil;

static UIViewController *captain_web_top_view_controller() {
	UIWindow *keyWindow = nil;
	for (UIWindow *w in [UIApplication sharedApplication].windows) {
		if (w.isKeyWindow) {
			keyWindow = w;
			break;
		}
	}
	if (keyWindow == nil) {
		keyWindow = [UIApplication sharedApplication].windows.firstObject;
	}
	UIViewController *vc = keyWindow.rootViewController;
	while (vc.presentedViewController != nil) {
		vc = vc.presentedViewController;
	}
	return vc;
}

void captain_web_did_dismiss() {
	s_controller = nil;
}

class CaptainCooksWebview : public Object {
	GDCLASS(CaptainCooksWebview, Object);

	static CaptainCooksWebview *singleton;

protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("open", "url"), &CaptainCooksWebview::open);
		ClassDB::bind_method(D_METHOD("close"), &CaptainCooksWebview::close);
		ClassDB::bind_method(D_METHOD("is_open"), &CaptainCooksWebview::is_open);
	}

public:
	static CaptainCooksWebview *get_singleton() { return singleton; }

	void open(const String &p_url) {
		NSString *url = [NSString stringWithUTF8String:p_url.utf8().get_data()];
		dispatch_async(dispatch_get_main_queue(), ^{
			if (s_controller != nil) {
				return;
			}
			CaptainWebController *vc = [[CaptainWebController alloc] init];
			vc.startURL = url;
			vc.modalPresentationStyle = UIModalPresentationFullScreen;
			UIViewController *top = captain_web_top_view_controller();
			if (top == nil) {
				return;
			}
			s_controller = vc;
			[top presentViewController:vc animated:NO completion:nil];
		});
	}

	void close() {
		dispatch_async(dispatch_get_main_queue(), ^{
			if (s_controller != nil) {
				[s_controller onClose];
			}
		});
	}

	bool is_open() const { return s_controller != nil; }

	CaptainCooksWebview() { singleton = this; }
	~CaptainCooksWebview() {
		if (singleton == this) {
			singleton = nullptr;
		}
	}
};

CaptainCooksWebview *CaptainCooksWebview::singleton = nullptr;

static CaptainCooksWebview *s_singleton_instance = nullptr;

extern "C" void captain_web_register() {
	GDREGISTER_CLASS(CaptainCooksWebview);
	s_singleton_instance = memnew(CaptainCooksWebview);
	Engine::get_singleton()->add_singleton(Engine::Singleton("CaptainCooksWebview", s_singleton_instance));
}

extern "C" void captain_web_unregister() {
	if (s_singleton_instance) {
		memdelete(s_singleton_instance);
		s_singleton_instance = nullptr;
	}
}
