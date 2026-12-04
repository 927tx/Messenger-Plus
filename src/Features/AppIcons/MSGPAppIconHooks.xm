// Keeps the chosen app icon.
//
// In Messenger the custom app icon is one of Meta's paid subscriber benefits,
// and the app resets the icon to default when it decides that benefit is not
// active. This redirects any such call back to the icon the user picked. The
// picker writes its preference before calling UIKit, so its own change agrees
// with the stored value and passes straight through.

#import "MSGPPrefs.h"
#import "MSGPlus.h"

%hook UIApplication

- (void)setAlternateIconName:(NSString *)iconName
           completionHandler:(void (^)(NSError *error))completionHandler {
    NSString *stored = [MSGPPrefs.shared stringForKey:MSGPKeySelectedAppIcon];
    // No choice made yet, or this call already agrees with it.
    if (!stored || [stored isEqualToString:iconName ?: @""]) {
        %orig;
        return;
    }
    %orig(stored, completionHandler);
}

%end

void MSGPInitAppIconHooks(void) {
    // UIApplication always exists, so there is nothing to gate on.
    MSGP_ONCE(gAppIcon) { %init; }
}
