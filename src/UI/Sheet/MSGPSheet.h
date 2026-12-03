// Bottom action sheet: model, controller, presenter, and a detent fallback.

#import "MSGPlus.h"

NS_ASSUME_NONNULL_BEGIN

@interface MSGPSheetAction : NSObject

@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy, nullable) NSString *detail;
@property (nonatomic, copy, nullable) NSString *iconName;
@property (nonatomic, assign) BOOL destructive;
@property (nonatomic, copy, nullable) dispatch_block_t handler;

@property (nonatomic, copy, nullable) NSString *badge;

/// Set when the title carries the decision: the card then reads on one line.
@property (nonatomic, assign) BOOL titleFirst;

+ (instancetype)actionWithTitle:(NSString *)title
                         detail:(nullable NSString *)detail
                       iconName:(nullable NSString *)iconName
                        handler:(nullable dispatch_block_t)handler;

@end

@interface MSGPSheetController : UIViewController

- (instancetype)initWithActions:(NSArray<MSGPSheetAction *> *)actions
                          title:(nullable NSString *)title;

/// Measured content plus insets; a hand-set frame wants this one.
@property (nonatomic, readonly) CGFloat preferredSheetHeight;

/// The same height as a custom detent wants it: UIKit makes the sheet taller
/// than the detent it resolved, by the bottom safe area, already taken off
/// here. Mixing it up with @c preferredSheetHeight leaves an empty strip.
@property (nonatomic, readonly) CGFloat preferredDetentHeight;

@end

@interface MSGPSheetPresenter : NSObject

+ (void)presentActions:(NSArray<MSGPSheetAction *> *)actions
                 title:(nullable NSString *)title
    fromViewController:(nullable UIViewController *)viewController
            sourceView:(nullable UIView *)sourceView;

/// Best-effort topmost controller, for hooks that only have a view.
+ (nullable UIViewController *)topViewController;

@end

/// Fallback for iOS < 15, and for a pixel height detents cannot express.
@interface MSGPDetentPresentationController : UIPresentationController
@property (nonatomic, assign) CGFloat customHeight;
@end

@interface MSGPDetentTransitioningDelegate : NSObject <UIViewControllerTransitioningDelegate>
@property (nonatomic, assign) CGFloat customHeight;
@end

NS_ASSUME_NONNULL_END
