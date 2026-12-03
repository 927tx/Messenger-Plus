// Resource-bundle lookup plus image, tint, and font helpers for the tweak UI.

#import "MSGPlus.h"

NS_ASSUME_NONNULL_BEGIN

/// Found by absolute path, several candidates: a rootless jbroot moves it.
@interface NSBundle (MSGPlus)
@property (class, readonly) NSBundle *msgp_resourceBundle;
@end

@interface UIImage (MSGPlus)
+ (nullable UIImage *)msgp_imageNamed:(NSString *)name;
+ (nullable UIImage *)msgp_symbolNamed:(NSString *)name size:(CGFloat)size;
+ (nullable UIImage *)msgp_symbolNamed:(NSString *)name
                                   size:(CGFloat)size
                                 weight:(UIImageSymbolWeight)weight;
@end

// The .xm files compile as Objective-C++, so C linkage is required here.
#ifdef __cplusplus
extern "C" {
#endif

extern UIColor *MSGPTintColor(void);

/// Fixed dark palette, pinned regardless of the host app's theme.
extern UIColor *MSGPPanelColor(void);
extern UIColor *MSGPCardColor(void);
extern UIColor *MSGPIconColor(void);

/// Rounded design, so the tweak's UI stays distinguishable from the host's.
extern UIFont *MSGPFont(CGFloat size, UIFontWeight weight);

/// Resolved against MSGPKeyLanguage, deliberately independent of the system
/// language: <lang>.lproj, then Base, then the key itself. Cached per language,
/// so a screen only has to reload to pick up a change.
extern NSString *MSGPLocalizedString(NSString *key);

#define MSGPL(key) MSGPLocalizedString(key)

#ifdef __cplusplus
}
#endif

NS_ASSUME_NONNULL_END
