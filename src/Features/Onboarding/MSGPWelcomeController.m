// The welcome screen. Dark gradient panel, the logo, one row per headline
// feature, and a bottom bar holding the "don't show again" switch, a contact
// button and Get Started.
//
// The text here is deliberately hardcoded English: it is the first thing a new
// install shows, before anyone has picked a language.

#import "MSGPWelcomeController.h"
#import "MSGPPrefs.h"
#import "MSGPResources.h"
#import "MSGPSheet.h"

static const CGFloat kLogoSize     = 46.0;
static const CGFloat kGlyphColumn  = 52.0;
static const CGFloat kSideMargin   = 24.0;
static const CGFloat kButtonHeight = 54.0;

static NSString *const kTelegramURL = @"https://t.me/ReFacebookPlus";

@interface MSGPWelcomeController ()
@property (nonatomic, strong) CAGradientLayer *backgroundGradient;
@property (nonatomic, strong) UISwitch *dontShowSwitch;
@end

@implementation MSGPWelcomeController

#pragma mark - Presentation

+ (void)presentIfNeeded {
    if (MSGPEnabled(MSGPKeyIntroduced)) return;

    // Messenger's own launch UI is still settling: presenting into it lands on
    // a controller that is about to be replaced.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{ [self present]; });
}

+ (void)present {
    UIViewController *host = [MSGPSheetPresenter topViewController];
    while (host.presentedViewController) host = host.presentedViewController;
    if (!host) return;

    MSGPWelcomeController *welcome = [[MSGPWelcomeController alloc] init];
    welcome.modalPresentationStyle = UIModalPresentationOverFullScreen;
    [host presentViewController:welcome animated:YES completion:nil];
}

#pragma mark - Content

/// Symbol, title and description per row, in the order they are shown.
- (NSArray<NSArray<NSString *> *> *)pages {
    return @[
        @[ @"eye.slash", @"Slip in unseen",
           @"Open a story and no seen receipt leaves your device." ],
        @[ @"circle.dashed", @"Stories on your terms",
           @"Hold on a card as long as you like, loop it, and lose the reply bar." ],
        @[ @"app.badge.fill", @"Make it yours",
           @"Repaint the app icon and take Meta AI out of the way." ],
        @[ @"safari.fill", @"Links where they belong",
           @"Outside links open in your own browser instead of Messenger's." ],
    ];
}

#pragma mark - Layout

- (void)viewDidLoad {
    [super viewDidLoad];
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.view.backgroundColor = UIColor.blackColor;

    self.backgroundGradient = [CAGradientLayer layer];
    self.backgroundGradient.colors = @[
        (id)[UIColor colorWithRed:0.05 green:0.10 blue:0.20 alpha:1.0].CGColor,
        (id)[UIColor colorWithRed:0.02 green:0.03 blue:0.06 alpha:1.0].CGColor,
        (id)UIColor.blackColor.CGColor,
    ];
    self.backgroundGradient.locations = @[ @0.0, @0.55, @1.0 ];
    [self.view.layer insertSublayer:self.backgroundGradient atIndex:0];

    UIView *bottomBar = [self buildBottomBar];
    [self buildScrollViewAbove:bottomBar];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.backgroundGradient.frame = self.view.bounds;
}

- (void)buildScrollViewAbove:(UIView *)bottomBar {
    UIScrollView *scroll = [[UIScrollView alloc] init];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.showsVerticalScrollIndicator = NO;
    [self.view addSubview:scroll];

    UIStackView *stack = [[UIStackView alloc] init];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 20.0;
    [scroll addSubview:stack];

    [stack addArrangedSubview:[self buildHeader]];
    [stack setCustomSpacing:30.0 afterView:stack.arrangedSubviews.firstObject];
    for (NSArray<NSString *> *page in self.pages) {
        [stack addArrangedSubview:[self featureRowWithSymbol:page[0]
                                                       title:page[1]
                                                 description:page[2]]];
    }

    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:bottomBar.topAnchor],

        [stack.topAnchor constraintEqualToAnchor:scroll.topAnchor constant:28.0],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.bottomAnchor constant:-24.0],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.leadingAnchor constant:kSideMargin],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.trailingAnchor constant:-kSideMargin],
        [stack.widthAnchor constraintEqualToAnchor:scroll.widthAnchor
                                        constant:-2.0 * kSideMargin],
    ]];
}

/// Logo and wordmark, centred as a group rather than stretched.
- (UIView *)buildHeader {
    UIStackView *row = [[UIStackView alloc] init];
    row.translatesAutoresizingMaskIntoConstraints = NO;
    row.axis = UILayoutConstraintAxisHorizontal;
    row.alignment = UIStackViewAlignmentCenter;
    row.spacing = 12.0;

    UIImage *logo = [UIImage imageNamed:@"logo"
                               inBundle:NSBundle.msgp_resourceBundle
          compatibleWithTraitCollection:nil];
    if (logo) {
        UIImageView *view = [[UIImageView alloc]
            initWithImage:[logo imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal]];
        view.translatesAutoresizingMaskIntoConstraints = NO;
        view.contentMode = UIViewContentModeScaleAspectFill;
        view.layer.cornerRadius = 10.0;
        view.layer.cornerCurve = kCACornerCurveContinuous;
        view.clipsToBounds = YES;
        [NSLayoutConstraint activateConstraints:@[
            [view.widthAnchor constraintEqualToConstant:kLogoSize],
            [view.heightAnchor constraintEqualToConstant:kLogoSize],
        ]];
        [row addArrangedSubview:view];
    }

    UILabel *title = [[UILabel alloc] init];
    title.text = @"Messenger Plus";
    title.font = MSGPFont(28.0, UIFontWeightBold);
    title.textColor = UIColor.labelColor;
    [row addArrangedSubview:title];

    UIView *container = [[UIView alloc] init];
    container.translatesAutoresizingMaskIntoConstraints = NO;
    [container addSubview:row];
    [NSLayoutConstraint activateConstraints:@[
        [row.topAnchor constraintEqualToAnchor:container.topAnchor],
        [row.bottomAnchor constraintEqualToAnchor:container.bottomAnchor],
        [row.centerXAnchor constraintEqualToAnchor:container.centerXAnchor],
        [row.leadingAnchor constraintGreaterThanOrEqualToAnchor:container.leadingAnchor],
        [row.trailingAnchor constraintLessThanOrEqualToAnchor:container.trailingAnchor],
    ]];
    return container;
}

- (UIView *)featureRowWithSymbol:(NSString *)symbol
                           title:(NSString *)title
                     description:(NSString *)description {
    UIView *row = [[UIView alloc] init];
    row.translatesAutoresizingMaskIntoConstraints = NO;

    UIImageView *glyph = [[UIImageView alloc]
        initWithImage:[UIImage msgp_symbolNamed:symbol
                                           size:26.0
                                         weight:UIImageSymbolWeightSemibold]];
    glyph.translatesAutoresizingMaskIntoConstraints = NO;
    glyph.tintColor = MSGPTintColor();
    glyph.contentMode = UIViewContentModeScaleAspectFit;
    [row addSubview:glyph];

    UILabel *name = [[UILabel alloc] init];
    name.translatesAutoresizingMaskIntoConstraints = NO;
    name.text = title;
    name.font = MSGPFont(19.0, UIFontWeightSemibold);
    name.textColor = UIColor.labelColor;
    name.numberOfLines = 0;
    [row addSubview:name];

    UILabel *detail = [[UILabel alloc] init];
    detail.translatesAutoresizingMaskIntoConstraints = NO;
    detail.text = description;
    detail.font = MSGPFont(15.0, UIFontWeightRegular);
    detail.textColor = [UIColor.labelColor colorWithAlphaComponent:0.62];
    detail.numberOfLines = 0;
    [row addSubview:detail];

    [NSLayoutConstraint activateConstraints:@[
        [glyph.leadingAnchor constraintEqualToAnchor:row.leadingAnchor],
        [glyph.topAnchor constraintEqualToAnchor:row.topAnchor constant:3.0],
        [glyph.widthAnchor constraintEqualToConstant:kGlyphColumn],
        [glyph.heightAnchor constraintEqualToConstant:34.0],

        [name.topAnchor constraintEqualToAnchor:row.topAnchor],
        [name.leadingAnchor constraintEqualToAnchor:glyph.trailingAnchor constant:10.0],
        [name.trailingAnchor constraintEqualToAnchor:row.trailingAnchor],

        [detail.topAnchor constraintEqualToAnchor:name.bottomAnchor constant:4.0],
        [detail.leadingAnchor constraintEqualToAnchor:name.leadingAnchor],
        [detail.trailingAnchor constraintEqualToAnchor:row.trailingAnchor],
        [detail.bottomAnchor constraintEqualToAnchor:row.bottomAnchor],
    ]];
    return row;
}

- (UIView *)buildBottomBar {
    UIView *bar = [[UIView alloc] init];
    bar.translatesAutoresizingMaskIntoConstraints = NO;
    bar.backgroundColor = [UIColor.blackColor colorWithAlphaComponent:0.35];
    [self.view addSubview:bar];

    UIView *hairline = [[UIView alloc] init];
    hairline.translatesAutoresizingMaskIntoConstraints = NO;
    hairline.backgroundColor = [UIColor.labelColor colorWithAlphaComponent:0.12];
    [bar addSubview:hairline];

    UIView *switchCard = [self cardView];
    [bar addSubview:switchCard];

    UILabel *label = [[UILabel alloc] init];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.text = @"Don't show this popup again";
    label.font = MSGPFont(15.0, UIFontWeightMedium);
    label.textColor = UIColor.labelColor;
    [switchCard addSubview:label];

    self.dontShowSwitch = [[UISwitch alloc] init];
    self.dontShowSwitch.translatesAutoresizingMaskIntoConstraints = NO;
    self.dontShowSwitch.onTintColor = MSGPTintColor();
    [switchCard addSubview:self.dontShowSwitch];

    UIView *telegramCard = [self cardView];
    [bar addSubview:telegramCard];

    UIButton *telegram = [UIButton buttonWithType:UIButtonTypeSystem];
    telegram.translatesAutoresizingMaskIntoConstraints = NO;
    [telegram setTitle:@"  Telegram" forState:UIControlStateNormal];
    [telegram setImage:[UIImage msgp_symbolNamed:@"paperplane.fill" size:16.0]
              forState:UIControlStateNormal];
    [telegram setTitleColor:UIColor.labelColor forState:UIControlStateNormal];
    telegram.titleLabel.font = MSGPFont(15.0, UIFontWeightMedium);
    telegram.tintColor = MSGPTintColor();
    [telegram addTarget:self
                 action:@selector(openTelegram)
       forControlEvents:UIControlEventTouchUpInside];
    [telegramCard addSubview:telegram];

    UIButton *start = [UIButton buttonWithType:UIButtonTypeSystem];
    start.translatesAutoresizingMaskIntoConstraints = NO;
    [start setTitle:@"Get Started" forState:UIControlStateNormal];
    [start setTitleColor:[UIColor colorWithRed:0.04 green:0.08 blue:0.14 alpha:1.0]
                forState:UIControlStateNormal];
    start.titleLabel.font = MSGPFont(18.0, UIFontWeightSemibold);
    start.backgroundColor = MSGPTintColor();
    start.layer.cornerRadius = kButtonHeight / 2.0;
    start.layer.cornerCurve = kCACornerCurveContinuous;
    [start addTarget:self
              action:@selector(continueTapped)
    forControlEvents:UIControlEventTouchUpInside];
    [bar addSubview:start];

    [NSLayoutConstraint activateConstraints:@[
        [bar.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [bar.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [bar.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],

        [hairline.topAnchor constraintEqualToAnchor:bar.topAnchor],
        [hairline.leadingAnchor constraintEqualToAnchor:bar.leadingAnchor],
        [hairline.trailingAnchor constraintEqualToAnchor:bar.trailingAnchor],
        [hairline.heightAnchor
            constraintEqualToConstant:1.0 / UIScreen.mainScreen.scale],

        [switchCard.topAnchor constraintEqualToAnchor:bar.topAnchor constant:16.0],
        [switchCard.leadingAnchor constraintEqualToAnchor:bar.leadingAnchor
                                                 constant:kSideMargin],
        [switchCard.trailingAnchor constraintEqualToAnchor:bar.trailingAnchor
                                                  constant:-kSideMargin],
        [switchCard.heightAnchor constraintEqualToConstant:56.0],

        [label.leadingAnchor constraintEqualToAnchor:switchCard.leadingAnchor constant:16.0],
        [label.centerYAnchor constraintEqualToAnchor:switchCard.centerYAnchor],
        [self.dontShowSwitch.trailingAnchor
            constraintEqualToAnchor:switchCard.trailingAnchor constant:-16.0],
        [self.dontShowSwitch.centerYAnchor
            constraintEqualToAnchor:switchCard.centerYAnchor],
        [self.dontShowSwitch.leadingAnchor
            constraintGreaterThanOrEqualToAnchor:label.trailingAnchor constant:12.0],

        [telegramCard.topAnchor constraintEqualToAnchor:switchCard.bottomAnchor constant:12.0],
        [telegramCard.leadingAnchor constraintEqualToAnchor:switchCard.leadingAnchor],
        [telegramCard.trailingAnchor constraintEqualToAnchor:switchCard.trailingAnchor],
        [telegramCard.heightAnchor constraintEqualToConstant:56.0],

        [telegram.topAnchor constraintEqualToAnchor:telegramCard.topAnchor],
        [telegram.bottomAnchor constraintEqualToAnchor:telegramCard.bottomAnchor],
        [telegram.leadingAnchor constraintEqualToAnchor:telegramCard.leadingAnchor],
        [telegram.trailingAnchor constraintEqualToAnchor:telegramCard.trailingAnchor],

        [start.topAnchor constraintEqualToAnchor:telegramCard.bottomAnchor constant:16.0],
        [start.leadingAnchor constraintEqualToAnchor:switchCard.leadingAnchor],
        [start.trailingAnchor constraintEqualToAnchor:switchCard.trailingAnchor],
        [start.heightAnchor constraintEqualToConstant:kButtonHeight],
        [start.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor
                                           constant:-14.0],
    ]];
    return bar;
}

- (UIView *)cardView {
    UIView *card = [[UIView alloc] init];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.backgroundColor = [UIColor.labelColor colorWithAlphaComponent:0.08];
    card.layer.cornerRadius = 16.0;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    return card;
}

#pragma mark - Actions

- (void)openTelegram {
    [UIApplication.sharedApplication openURL:[NSURL URLWithString:kTelegramURL]
                                     options:@{}
                           completionHandler:nil];
}

- (void)continueTapped {
    // The switch is the user's answer about future launches, so it is what gets
    // written: showing the screen never settles it by itself.
    [MSGPPrefs.shared setBool:self.dontShowSwitch.isOn forKey:MSGPKeyIntroduced];
    [MSGPPrefs.shared commit];
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end
