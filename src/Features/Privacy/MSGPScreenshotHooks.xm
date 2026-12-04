// Two independent toggles. NoScreenshotDetection withholds the notice, sent
// along three paths (chat admin message, view-once, generic viewer), so all
// three are suppressed. AllowScreenCapture lets view-once media be captured at
// all: Messenger hides it with a secure UITextField canvas (dropped from a
// still) and an overlay -_didCaptureContent draws when recording starts, so
// the provider returns nil and that method is neutralised.

#import "MSGPHeaders.h"
#import "MSGPPrefs.h"
#import "MSGPlus.h"

#import <objc/runtime.h>

/// Either toggle neutralises -_didCaptureContent.
static inline BOOL MSGPCaptureReactionSuppressed(void) {
    return MSGPEnabled(MSGPKeyNoScreenshotDetection) ||
           MSGPEnabled(MSGPKeyAllowScreenCapture);
}

#pragma mark - In-chat notice

%group MSGPScreenshotChat

%hook MSGMessageListViewController

- (void)_handleUserDidTakeScreenshot:(id)notification {
    if (MSGPEnabled(MSGPKeyNoScreenshotDetection)) return;
    %orig;
}

%end

%end // MSGPScreenshotChat

#pragma mark - View-once and media viewer

%group MSGPScreenshotEphemeral

%hook MSGEphemeralMediaViewController

- (void)_didCaptureContent {
    if (MSGPCaptureReactionSuppressed()) return;
    %orig;
}

%end

%end // MSGPScreenshotEphemeral

%group MSGPScreenshotViewer

%hook LSMediaViewerViewController

- (void)_didCaptureContent {
    if (MSGPCaptureReactionSuppressed()) return;
    %orig;
}

%end

%end // MSGPScreenshotViewer

#pragma mark - Capture exclusion

%group MSGPCaptureExclusion

%hook MSGBlockScreenshotViewProvider

+ (id)createBlockScreenshotViewWithMailbox:(id)mailbox {
    if (!MSGPEnabled(MSGPKeyAllowScreenCapture)) return %orig;
    // Not nil: a caller themes the result without a nil check and crashes on it.
    // A plain view stands in for the secure canvas, same role but no capture
    // exclusion, so the media shows in a still and nothing derefs nil. The
    // identifier is kept in case a caller looks the view up by it.
    UIView *view = [[UIView alloc] init];
    view.accessibilityIdentifier = @"block-screenshot-view";
    return view;
}

%end

%end // MSGPCaptureExclusion

void MSGPInitScreenshotHooks(void) {
    // Gated per group on the selector as well as the class: hooking one a class
    // has lost installs an override nothing calls.
    Class list = objc_getClass("MSGMessageListViewController");
    Class ephemeral = objc_getClass("MSGEphemeralMediaViewController");
    Class viewer = objc_getClass("LSMediaViewerViewController");

    if (list && [list instancesRespondToSelector:@selector(_handleUserDidTakeScreenshot:)]) {
        MSGP_ONCE(gScreenshotChat) { %init(MSGPScreenshotChat); }
    }
    if (ephemeral && [ephemeral instancesRespondToSelector:@selector(_didCaptureContent)]) {
        MSGP_ONCE(gScreenshotEphemeral) { %init(MSGPScreenshotEphemeral); }
    }
    if (viewer && [viewer instancesRespondToSelector:@selector(_didCaptureContent)]) {
        MSGP_ONCE(gScreenshotViewer) { %init(MSGPScreenshotViewer); }
    }
    if (objc_getClass("MSGBlockScreenshotViewProvider")) {
        MSGP_ONCE(gCaptureExclusion) { %init(MSGPCaptureExclusion); }
    }
}
