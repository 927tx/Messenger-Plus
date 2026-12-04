// Full-screen welcome sheet: what the tweak does, and the switch that stops it
// coming back.

#import "MSGPlus.h"

NS_ASSUME_NONNULL_BEGIN

@interface MSGPWelcomeController : UIViewController

/// Launch path. A no-op once the user has dismissed it for good.
+ (void)presentIfNeeded;

/// Settings path: always shows.
+ (void)present;

@end

NS_ASSUME_NONNULL_END
