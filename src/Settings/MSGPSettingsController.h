// Main settings screen controller interface.

#import "MSGPlus.h"

NS_ASSUME_NONNULL_BEGIN

/// Plain UIViewController rather than UITableViewController: the header card is
/// a sibling of the table, so content never scrolls underneath it.
@interface MSGPSettingsController : UIViewController

/// Presents the settings screen as a dedicated full-screen page on the topmost
/// controller (not a bottom sheet).
+ (void)presentFromViewController:(nullable UIViewController *)viewController;

@end

NS_ASSUME_NONNULL_END
