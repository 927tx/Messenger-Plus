#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

// Update screen: a logo header, the new version's changelog, and download
// buttons. Styled from the tweak's own palette so it matches the rest of the UI.
@interface MSGPUpdateController : UIViewController
- (instancetype)initWithVersion:(NSString *)version changelog:(NSString *)changelog;
@end

NS_ASSUME_NONNULL_END
