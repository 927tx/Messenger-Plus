// HUD toast stack: the pill view, its hosting window, and the manager that
// queues and repositions live toasts.

#import "MSGPlus.h"

NS_ASSUME_NONNULL_BEGIN

/// A single HUD pill: a plain message, a message with a logo or failure glyph,
/// or a progress row with an optional stop button.
@interface MSGPToastView : UIView

@property (nonatomic, copy, nullable) NSString *title;
@property (nonatomic, readonly) BOOL isProcessing;

- (void)showText:(NSString *)text;
- (void)showMessage:(NSString *)text success:(BOOL)success;
- (void)showMessage:(NSString *)text success:(BOOL)success duration:(NSTimeInterval)duration;

- (void)showProgressWithText:(NSString *)text
                    progress:(float)progress
                    withStop:(BOOL)withStop
              stopCompletion:(nullable dispatch_block_t)stopCompletion;

- (void)updateText:(nullable NSString *)text progress:(float)progress;
- (void)updateText:(nullable NSString *)text progress:(float)progress animated:(BOOL)animated;

- (void)hideWithDelay:(NSTimeInterval)delay;
- (void)hideWithCompletion:(nullable dispatch_block_t)completion;

@end

/// Hosts the toasts above the app, so a message survives navigation, modals
/// and full-screen video. Never becomes key and never owns the status bar.
@interface MSGPToastWindow : UIWindow
+ (nullable UIWindow *)appKeyWindow;
@end

@interface MSGPToastManager : NSObject

@property (class, readonly) MSGPToastManager *shared;

- (void)registerToast:(MSGPToastView *)toast;
- (void)unregisterToast:(MSGPToastView *)toast;
- (void)updateAllToasts;

- (MSGPToastView *)showMessage:(NSString *)text success:(BOOL)success;
- (MSGPToastView *)showProgress:(NSString *)text
                stopCompletion:(nullable dispatch_block_t)stopCompletion;

@end

NS_ASSUME_NONNULL_END
