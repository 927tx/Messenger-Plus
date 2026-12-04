#import "MSGPUpdateController.h"
#import "MSGPUpdateChecker.h"
#import "MSGPResources.h"

// The patched IPA lives on Telegram, the .deb on GitHub Releases. The Telegram
// channel is shared with the sibling project for now.
static NSString *const kTelegramURL = @"https://t.me/ReFacebookPlus";

static const CGFloat kLogoSize     = 46.0;
static const CGFloat kSideMargin   = 24.0;
static const CGFloat kButtonHeight = 54.0;

@interface MSGPUpdateController ()
@property (nonatomic, copy) NSString *version;
@property (nonatomic, copy) NSString *changelog;
@end

@implementation MSGPUpdateController

- (instancetype)initWithVersion:(NSString *)version changelog:(NSString *)changelog {
    if ((self = [super init])) {
        _version = [version stringByTrimmingCharactersInSet:
                    [NSCharacterSet characterSetWithCharactersInString:@"vV "]];
        _changelog = changelog.length ? changelog : MSGPL(@"update.nochangelog");
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.view.backgroundColor = MSGPPanelColor();

    UIScrollView *scroll = [[UIScrollView alloc] init];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.showsVerticalScrollIndicator = NO;
    [self.view addSubview:scroll];

    UIStackView *content = [[UIStackView alloc] init];
    content.axis = UILayoutConstraintAxisVertical;
    content.alignment = UIStackViewAlignmentFill;
    content.spacing = 18;
    content.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:content];

    [content addArrangedSubview:[self headerView]];
    [content addArrangedSubview:[self changelogCard]];

    UIView *bottom = [self bottomBar];
    [self.view addSubview:bottom];

    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:bottom.topAnchor],

        [content.topAnchor constraintEqualToAnchor:scroll.topAnchor constant:28],
        [content.bottomAnchor constraintEqualToAnchor:scroll.bottomAnchor constant:-24],
        [content.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:kSideMargin],
        [content.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-kSideMargin],

        [bottom.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [bottom.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [bottom.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];
}

#pragma mark - Header

- (UIView *)headerView {
    UIStackView *stack = [[UIStackView alloc] init];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.alignment = UIStackViewAlignmentCenter;
    stack.spacing = 10;

    UIImage *logo = [[UIImage imageNamed:@"logo"
                               inBundle:NSBundle.msgp_resourceBundle
          compatibleWithTraitCollection:nil]
                       imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
    if (logo) {
        UIImageView *logoView = [[UIImageView alloc] initWithImage:logo];
        logoView.contentMode = UIViewContentModeScaleAspectFit;
        logoView.layer.cornerRadius = 10;
        logoView.layer.cornerCurve = kCACornerCurveContinuous;
        logoView.clipsToBounds = YES;
        logoView.translatesAutoresizingMaskIntoConstraints = NO;
        [NSLayoutConstraint activateConstraints:@[
            [logoView.widthAnchor constraintEqualToConstant:kLogoSize],
            [logoView.heightAnchor constraintEqualToConstant:kLogoSize],
        ]];
        [stack addArrangedSubview:logoView];
    }

    UILabel *title = [[UILabel alloc] init];
    title.text = MSGPL(@"update.title");
    title.font = MSGPFont(28, UIFontWeightBold);
    title.textColor = UIColor.labelColor;
    title.textAlignment = NSTextAlignmentCenter;
    title.numberOfLines = 0;
    [stack addArrangedSubview:title];

    UILabel *subtitle = [[UILabel alloc] init];
    subtitle.text = [NSString stringWithFormat:MSGPL(@"update.subtitle"), self.version];
    subtitle.font = MSGPFont(15, UIFontWeightRegular);
    subtitle.textColor = UIColor.secondaryLabelColor;
    subtitle.textAlignment = NSTextAlignmentCenter;
    subtitle.numberOfLines = 0;
    [stack addArrangedSubview:subtitle];

    return stack;
}

#pragma mark - Changelog

- (UIView *)changelogCard {
    UIView *card = [[UIView alloc] init];
    card.backgroundColor = MSGPCardColor();
    card.layer.cornerRadius = 16;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *heading = [[UILabel alloc] init];
    heading.text = MSGPL(@"update.whatsnew");
    heading.font = MSGPFont(13, UIFontWeightSemibold);
    heading.textColor = UIColor.secondaryLabelColor;
    heading.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:heading];

    UILabel *body = [[UILabel alloc] init];
    body.text = self.changelog;
    body.font = MSGPFont(15, UIFontWeightRegular);
    body.textColor = UIColor.labelColor;
    body.numberOfLines = 0;
    body.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:body];

    [NSLayoutConstraint activateConstraints:@[
        [heading.topAnchor constraintEqualToAnchor:card.topAnchor constant:16],
        [heading.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16],
        [heading.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-16],

        [body.topAnchor constraintEqualToAnchor:heading.bottomAnchor constant:10],
        [body.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16],
        [body.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-16],
        [body.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-16],
    ]];
    return card;
}

#pragma mark - Bottom bar

- (UIView *)bottomBar {
    UIView *bar = [[UIView alloc] init];
    bar.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.35];
    bar.translatesAutoresizingMaskIntoConstraints = NO;

    UIView *hairline = [[UIView alloc] init];
    hairline.backgroundColor = [UIColor.labelColor colorWithAlphaComponent:0.12];
    hairline.translatesAutoresizingMaskIntoConstraints = NO;
    [bar addSubview:hairline];

    UIButton *github = [self cardButtonWithSymbol:@"arrow.down.circle.fill"
                                            title:MSGPL(@"update.github")
                                           action:@selector(openGitHub)];
    UIButton *telegram = [self cardButtonWithSymbol:@"paperplane.fill"
                                              title:MSGPL(@"update.telegram")
                                             action:@selector(openTelegram)];
    UIButton *later = [self cardButtonWithSymbol:nil
                                           title:MSGPL(@"update.later")
                                          action:@selector(dismissTapped)];

    [bar addSubview:github];
    [bar addSubview:telegram];
    [bar addSubview:later];

    [NSLayoutConstraint activateConstraints:@[
        [hairline.topAnchor constraintEqualToAnchor:bar.topAnchor],
        [hairline.leadingAnchor constraintEqualToAnchor:bar.leadingAnchor],
        [hairline.trailingAnchor constraintEqualToAnchor:bar.trailingAnchor],
        [hairline.heightAnchor constraintEqualToConstant:1.0 / UIScreen.mainScreen.scale],

        [github.topAnchor constraintEqualToAnchor:bar.topAnchor constant:16],
        [github.leadingAnchor constraintEqualToAnchor:bar.leadingAnchor constant:kSideMargin],
        [github.trailingAnchor constraintEqualToAnchor:bar.trailingAnchor constant:-kSideMargin],
        [github.heightAnchor constraintEqualToConstant:kButtonHeight],

        [telegram.topAnchor constraintEqualToAnchor:github.bottomAnchor constant:12],
        [telegram.leadingAnchor constraintEqualToAnchor:bar.leadingAnchor constant:kSideMargin],
        [telegram.trailingAnchor constraintEqualToAnchor:bar.trailingAnchor constant:-kSideMargin],
        [telegram.heightAnchor constraintEqualToConstant:kButtonHeight],

        [later.topAnchor constraintEqualToAnchor:telegram.bottomAnchor constant:12],
        [later.leadingAnchor constraintEqualToAnchor:bar.leadingAnchor constant:kSideMargin],
        [later.trailingAnchor constraintEqualToAnchor:bar.trailingAnchor constant:-kSideMargin],
        [later.heightAnchor constraintEqualToConstant:kButtonHeight],
        [later.bottomAnchor constraintEqualToAnchor:bar.safeAreaLayoutGuide.bottomAnchor constant:-14],
    ]];
    return bar;
}

/// A full-width rounded card button with an optional leading symbol and a
/// centred title, so the three actions read as one set.
- (UIButton *)cardButtonWithSymbol:(NSString *)symbol
                             title:(NSString *)title
                            action:(SEL)action {
    UIButtonConfiguration *cfg = [UIButtonConfiguration plainButtonConfiguration];
    cfg.attributedTitle = [[NSAttributedString alloc]
        initWithString:title
            attributes:@{ NSFontAttributeName : MSGPFont(17, UIFontWeightSemibold) }];
    cfg.baseForegroundColor = UIColor.labelColor;
    cfg.imagePadding = 10;
    if (symbol.length) cfg.image = [UIImage msgp_symbolNamed:symbol size:19];

    UIButton *button = [UIButton buttonWithConfiguration:cfg primaryAction:nil];
    button.tintColor = symbol.length ? MSGPTintColor() : UIColor.labelColor;
    button.backgroundColor = [UIColor.labelColor colorWithAlphaComponent:0.10];
    button.layer.cornerRadius = 16;
    button.layer.cornerCurve = kCACornerCurveContinuous;
    button.translatesAutoresizingMaskIntoConstraints = NO;
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

#pragma mark - Actions

- (void)openTelegram { [self openURLString:kTelegramURL]; }
- (void)openGitHub   { [self openURLString:[MSGPUpdateChecker githubReleasesURL]]; }
- (void)dismissTapped { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)openURLString:(NSString *)string {
    NSURL *url = [NSURL URLWithString:string];
    if (url) [UIApplication.sharedApplication openURL:url options:@{} completionHandler:nil];
}

@end
