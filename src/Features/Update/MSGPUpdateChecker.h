#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

// Checks GitHub Releases for a newer tweak version and, when one exists, shows
// the update screen with its changelog.
@interface MSGPUpdateChecker : NSObject

/// Called at launch. Silent: shows the update screen only when a newer version
/// exists, the user has not already been shown that version, and update
/// notifications are on (MSGPKeyNotifyUpdates).
+ (void)checkOnLaunch;

/// Settings "Check for Update". Always reports back: the update screen when
/// newer, or a toast for up to date or failure.
+ (void)checkManually;

/// https://github.com/<owner>/Messenger-Plus
+ (NSString *)githubRepoURL;
/// https://github.com/<owner>/Messenger-Plus/releases/latest/
+ (NSString *)githubReleasesURL;

@end

NS_ASSUME_NONNULL_END
