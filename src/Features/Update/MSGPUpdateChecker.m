#import "MSGPUpdateChecker.h"
#import "MSGPUpdateController.h"
#import "MSGPlus.h"
#import "MSGPPrefs.h"
#import "MSGPResources.h"
#import "MSGPSheet.h"
#import "MSGPToast.h"
#import "MSGPTrace.h"

#ifndef MSGP_VERSION
#define MSGP_VERSION @"0.0.0"
#endif

// Releases are published under this GitHub owner and repository.
static NSString *const kGitHubOwner = @"shajon-dev";
static NSString *const kRepoName    = @"Messenger-Plus";

/// Numeric dotted-version compare: 1 if a > b, -1 if a < b, 0 if equal. A
/// leading "v" tag prefix is ignored.
static NSInteger MSGPVersionCompare(NSString *a, NSString *b) {
    NSCharacterSet *trim = [NSCharacterSet characterSetWithCharactersInString:@"vV \t"];
    a = [a stringByTrimmingCharactersInSet:trim];
    b = [b stringByTrimmingCharactersInSet:trim];
    NSArray<NSString *> *pa = [a componentsSeparatedByString:@"."];
    NSArray<NSString *> *pb = [b componentsSeparatedByString:@"."];
    NSUInteger count = MAX(pa.count, pb.count);
    for (NSUInteger i = 0; i < count; i++) {
        NSInteger va = i < pa.count ? pa[i].integerValue : 0;
        NSInteger vb = i < pb.count ? pb[i].integerValue : 0;
        if (va != vb) return va > vb ? 1 : -1;
    }
    return 0;
}

@implementation MSGPUpdateChecker

#pragma mark - URLs

+ (NSString *)githubRepoURL {
    return [NSString stringWithFormat:@"https://github.com/%@/%@", kGitHubOwner, kRepoName];
}

+ (NSString *)githubReleasesURL {
    return [NSString stringWithFormat:@"https://github.com/%@/%@/releases/latest/",
            kGitHubOwner, kRepoName];
}

#pragma mark - Release fetch

/// GETs the latest release and hands the tag and changelog back on the main
/// thread. A generic User-Agent is sent because the GitHub API rejects a request
/// without one; nothing about the device or user is included.
+ (void)fetchLatest:(void (^)(NSString *_Nullable version,
                              NSString *changelog, NSError *_Nullable error))completion {
    NSString *api = [NSString stringWithFormat:
                     @"https://api.github.com/repos/%@/%@/releases/latest", kGitHubOwner, kRepoName];
    NSMutableURLRequest *request =
        [NSMutableURLRequest requestWithURL:[NSURL URLWithString:api]];
    request.timeoutInterval = 15.0;
    [request setValue:@"application/vnd.github+json" forHTTPHeaderField:@"Accept"];
    [request setValue:@"Messenger-Plus" forHTTPHeaderField:@"User-Agent"];

    NSURLSessionDataTask *task = [NSURLSession.sharedSession
        dataTaskWithRequest:request
          completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSInteger status = [response isKindOfClass:NSHTTPURLResponse.class]
            ? ((NSHTTPURLResponse *)response).statusCode : 0;
        NSString *tag = nil;
        NSString *body = @"";
        if (!error && [data isKindOfClass:NSData.class]) {
            NSDictionary *json =
                [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
            if ([json isKindOfClass:NSDictionary.class]) {
                if ([json[@"tag_name"] isKindOfClass:NSString.class]) tag = json[@"tag_name"];
                if ([json[@"body"] isKindOfClass:NSString.class]) body = json[@"body"];
            }
        }
        NSError *result = (status == 200 && tag.length)
            ? nil : (error ?: [NSError errorWithDomain:@"MSGPUpdate" code:status userInfo:nil]);
        NSString *tagOut = result ? nil : tag;
        dispatch_async(dispatch_get_main_queue(), ^{ completion(tagOut, body, result); });
    }];
    [task resume];
}

#pragma mark - Presentation

+ (void)presentUpdateForVersion:(NSString *)version changelog:(NSString *)changelog {
    UIViewController *host = [MSGPSheetPresenter topViewController];
    while (host.presentedViewController) host = host.presentedViewController;
    if (!host || [host isKindOfClass:MSGPUpdateController.class]) return;

    MSGPUpdateController *update =
        [[MSGPUpdateController alloc] initWithVersion:version changelog:changelog];
    update.modalPresentationStyle = UIModalPresentationOverFullScreen;
    [host presentViewController:update animated:YES completion:nil];
}

#pragma mark - Checks

+ (void)checkOnLaunch {
    if (!MSGPEnabled(MSGPKeyNotifyUpdates)) return;

    [self fetchLatest:^(NSString *version, NSString *changelog, NSError *error) {
        if (error || !version) return;
        if (MSGPVersionCompare(version, MSGP_VERSION) <= 0) return;

        // Only nag once per new version.
        NSString *last = [MSGPPrefs.shared stringForKey:MSGPKeyLastNotifiedVersion];
        if (last && MSGPVersionCompare(version, last) <= 0) return;
        [MSGPPrefs.shared setString:version forKey:MSGPKeyLastNotifiedVersion];
        [MSGPPrefs.shared commit];

        [self presentUpdateForVersion:version changelog:changelog];
    }];
}

+ (void)checkManually {
    [self fetchLatest:^(NSString *version, NSString *changelog, NSError *error) {
        if (error || !version) {
            MSGPDiagFail(@"update", @"manual check failed: %@",
                         error.localizedDescription ?: @"no version in response");
            [MSGPToastManager.shared showMessage:MSGPL(@"update.failed") success:NO];
            return;
        }
        MSGPDiag(@"update", @"latest %@, current %@", version, MSGP_VERSION);
        if (MSGPVersionCompare(version, MSGP_VERSION) > 0) {
            [self presentUpdateForVersion:version changelog:changelog];
        } else {
            [MSGPToastManager.shared showMessage:MSGPL(@"update.uptodate") success:YES];
        }
    }];
}

@end
