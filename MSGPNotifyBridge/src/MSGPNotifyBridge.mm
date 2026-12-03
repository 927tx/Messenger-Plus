// The slim half of the sideload-compat layer, for Messenger's notification
// service extension rather than the full tweak.
//
// A push carries no text: the extension resolves the session, reads the message
// out of the Msys store in its App Group and rewrites the notification. A
// re-signed extension holds neither that group nor the keychain group, finds no
// session, and iOS shows the stub - so the main app's redirects are applied
// here too. Plain method exchange, and only three frameworks: an extension runs
// under a hard ~24 MB limit, and getting killed makes notifications worse.
//
// These two redirects match src/PluginsInject/SideloadFix.xm line for line.
// CHANGE ONE, CHANGE THE OTHER, or each process writes where the other never
// looks.

#import <Foundation/Foundation.h>
#import <objc/runtime.h>

#import "Header.h"

@interface NSFileManager (MSGPNotifyBridge)
- (NSURL *)msgp_containerURLForSecurityApplicationGroupIdentifier:(NSString *)groupIdentifier;
@end

@implementation NSFileManager (MSGPNotifyBridge)

// After the exchange this selector IS the original implementation, so calling
// it on self is the %orig of SideloadFix.xm's hook.
- (NSURL *)msgp_containerURLForSecurityApplicationGroupIdentifier:(NSString *)groupIdentifier {
	if (msgpShouldLeaveAppGroupAlone(groupIdentifier)) {
		return [self msgp_containerURLForSecurityApplicationGroupIdentifier:groupIdentifier];
	}

	if (NSURL *ourAppGroupURL = getAppGroupPathIfExists()) {
		NSURL *fakeAppGroupURL = [ourAppGroupURL URLByAppendingPathComponent:groupIdentifier];
		prepareGroupContainer(fakeAppGroupURL);
		return fakeAppGroupURL;
	}

	NSArray *paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
	NSString *fakePath = [[paths lastObject] stringByAppendingPathComponent:groupIdentifier];
	NSURL *fallbackURL = [NSURL fileURLWithPath:fakePath];
	prepareGroupContainer(fallbackURL);
	return fallbackURL;
}

@end

@interface NSUserDefaults (MSGPNotifyBridge)
- (instancetype)initMSGPWithSuiteName:(NSString *)suiteName container:(NSURL *)container;
@end

@implementation NSUserDefaults (MSGPNotifyBridge)

// Named to land in ARC's init family, which the selector it is exchanged with
// is also in; a mismatch there changes the ownership the compiler assumes.
- (instancetype)initMSGPWithSuiteName:(NSString *)suiteName container:(NSURL *)container {
	if (msgpShouldLeaveAppGroupAlone(suiteName)) {
		return [self initMSGPWithSuiteName:suiteName container:container];
	}

	NSURL *appGroupURL = getAppGroupPathIfExists();
	if (!appGroupURL) {
		return [self initMSGPWithSuiteName:suiteName container:container];
	}

	if (![suiteName hasPrefix:@"group"]) {
		return [self initMSGPWithSuiteName:suiteName container:container];
	}

	if (NSURL *customContainerURL = [appGroupURL URLByAppendingPathComponent:suiteName]) {
		if (!prepareDefaultsContainer(customContainerURL)) {
			return [self initMSGPWithSuiteName:suiteName container:container];
		}
		return [self initMSGPWithSuiteName:suiteName container:customContainerURL];
	}

	return [self initMSGPWithSuiteName:suiteName container:container];
}

@end

static BOOL msgpExchange(Class cls, SEL original, SEL replacement) {
	if (!cls) {
		return NO;
	}
	Method originalMethod = class_getInstanceMethod(cls, original);
	Method replacementMethod = class_getInstanceMethod(cls, replacement);
	if (!originalMethod || !replacementMethod) {
		PILog(@"missing method for %@ on %@ - skipping", NSStringFromSelector(original), cls);
		return NO;
	}
	method_exchangeImplementations(originalMethod, replacementMethod);
	return YES;
}

__attribute__((constructor)) static void MSGPNotifyBridgeInit() {
	@autoreleasepool {
		// Exchanging the same pair twice puts the originals back, so a second
		// image of this dylib must not install the redirects again.
		if (!msgpClaimProcessOnce("MSGPNotifyBridgeInstalled")) {
			return;
		}
		if (!msgpIsAppExtensionProcess()) {
			return;
		}

		__attribute__((unused)) BOOL container =
			msgpExchange([NSFileManager class],
			             @selector(containerURLForSecurityApplicationGroupIdentifier:),
			             @selector(msgp_containerURLForSecurityApplicationGroupIdentifier:));
		__attribute__((unused)) BOOL suite =
			msgpExchange([NSUserDefaults class],
			             @selector(_initWithSuiteName:container:),
			             @selector(initMSGPWithSuiteName:container:));

		PILog(@"notify bridge loaded into %@ (container=%d, suite=%d)",
		      NSBundle.mainBundle.bundleIdentifier, container, suite);
	}
}
