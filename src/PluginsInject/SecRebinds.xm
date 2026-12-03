// Rebinds the SecItem* keychain functions (via fishhook) so a re-signed app's
// keychain I/O lands in an access group it actually holds. The rule: never
// leave a query asking for a group this process cannot hold, and never move a
// query that already asks for one it can.
//
// fishhook rebinds process-wide, so these shims also see the system and auth
// frameworks' traffic; moving one of their groups turns a hit into
// errSecItemNotFound, which a system caller may treat as fatal. So a com.apple.*
// group, or any the entitlement really grants, is left exactly as given; another
// team's is pinned to the resolved group, or stripped when none resolved, so
// every held group is searched. A query with no group is pinned unless it
// carries kSecUseDataProtectionKeychain or kSecAttrAccessControl and may be
// caller-owned; those flags do not exempt a foreign group, since Meta's own
// stores set them alongside a Meta-owned access group.

#import <Security/Security.h>

#import "Header.h"
#import "../Core/fishhook/fishhook.h"

static OSStatus (*origSecItemAdd)(CFDictionaryRef attributes, CFTypeRef *result);
static OSStatus (*origSecItemCopyMatching)(CFDictionaryRef query, CFTypeRef *result);
static OSStatus (*origSecItemUpdate)(CFDictionaryRef query, CFDictionaryRef attributesToUpdate);
static OSStatus (*origSecItemDelete)(CFDictionaryRef query);

#pragma mark - Resolving the access group we can actually hold

// The probe item is deliberately AfterFirstUnlock: SecItemAdd defaults to
// WhenUnlocked, and push delivery routinely happens with the device locked,
// where such an item is unreadable.
static NSString *const kProbeAccount = @"com.shajon.msgplus.accessGroupProbe.afu";

// Ask the keychain where an item with no explicit access group lands: ground
// truth, whatever the entitlements say. Calls the original SecItem* functions,
// because this runs from inside the shims and would otherwise recurse.
static NSString *probeAccessGroupSentinel(OSStatus *statusOut) {
	if (!origSecItemCopyMatching || !origSecItemAdd) {
		if (statusOut) *statusOut = errSecUnimplemented;
		return nil;
	}

	NSDictionary *common = @{
		(__bridge NSString *)kSecClass: (__bridge NSString *)kSecClassGenericPassword,
		(__bridge NSString *)kSecAttrAccount: kProbeAccount,
		(__bridge NSString *)kSecAttrService: @"",
		(__bridge id)kSecReturnAttributes: (id)kCFBooleanTrue
	};

	NSMutableDictionary *search = [common mutableCopy];
	search[(__bridge NSString *)kSecAttrSynchronizable] = (__bridge id)kSecAttrSynchronizableAny;
	search[(__bridge NSString *)kSecMatchLimit] = (__bridge id)kSecMatchLimitOne;

	CFTypeRef result = nil;
	OSStatus status = origSecItemCopyMatching((__bridge CFDictionaryRef)search, &result);
	if (status == errSecItemNotFound) {
		NSMutableDictionary *add = [common mutableCopy];
		add[(__bridge NSString *)kSecAttrAccessible] =
			(__bridge id)kSecAttrAccessibleAfterFirstUnlock;
		add[(__bridge NSString *)kSecValueData] = [NSData data];
		status = origSecItemAdd((__bridge CFDictionaryRef)add, &result);
	}
	if (statusOut) *statusOut = status;

	NSString *group = nil;
	if (status == errSecSuccess && result) {
		id attributes = (__bridge id)result;
		if ([attributes isKindOfClass:NSDictionary.class]) {
			group = [attributes[(__bridge NSString *)kSecAttrAccessGroup] copy];
		}
	}
	if (result) {
		CFRelease(result);
	}
	return group.length > 0 ? group : nil;
}

// Lazy, locked, and cached only on success. An eager version cached a failure
// for the whole process, so an extension woken on a locked device never had a
// group at all.
NSString *msgpResolvedAccessGroup(void) {
	static NSString *resolved = nil;
	static NSObject *resolutionLock = nil;
	static BOOL loggedFailure = NO;
	static dispatch_once_t lockOnceToken;
	dispatch_once(&lockOnceToken, ^{
		resolutionLock = [NSObject new];
	});

	@synchronized (resolutionLock) {
		if (resolved.length > 0) {
			return resolved;
		}

		OSStatus probeStatus = errSecSuccess;
		NSString *group = probeAccessGroupSentinel(&probeStatus);
		__attribute__((unused)) NSString *source = @"keychain probe";
		if (group.length == 0) {
			group = msgpAccessGroupFromEntitlements();
			source = @"keychain-access-groups entitlement";
		}

		if (group.length > 0) {
			resolved = [group copy];
			PILog(@"resolved access group via %@ (probe OSStatus %d)", source, (int)probeStatus);
			return resolved;
		}

		if (!loggedFailure) {
			loggedFailure = YES;
			PILog(@"no access group resolved yet (probe OSStatus %d) - will retry", (int)probeStatus);
		}
		return nil;
	}
}

#pragma mark - What to do with a query's access group

typedef NS_ENUM(NSUInteger, MSGPAccessGroupAction) {
	MSGPAccessGroupLeave,  // hand the query to the keychain exactly as given
	MSGPAccessGroupPin,    // set kSecAttrAccessGroup to the resolved group
	MSGPAccessGroupStrip   // remove kSecAttrAccessGroup entirely
};

// injectWhenMissing is NO for SecItemUpdate's attributesToUpdate: adding a
// group that was not there would migrate the item. One already present is
// still normalised, because leaving a foreign group fails the update.
static MSGPAccessGroupAction accessGroupActionForQuery(NSDictionary *query, BOOL injectWhenMissing) {
	if (![query isKindOfClass:NSDictionary.class]) return MSGPAccessGroupLeave;

	// Messenger's own entitlements are intact, so the whole rewrite stands
	// down. Settled in the constructor, before any shim is reachable, so this
	// never calls out to lsd from inside a keychain call.
	if (msgpProcessHasOriginalEntitlements()) return MSGPAccessGroupLeave;

	id group = query[(__bridge NSString *)kSecAttrAccessGroup];

	if (group && (![group isKindOfClass:NSString.class] || ((NSString *)group).length == 0)) {
		return MSGPAccessGroupLeave;
	}

	if (group) {
		NSString *requested = (NSString *)group;

		// A system or auth framework asking for a group it is entitled to.
		if ([requested hasPrefix:@"com.apple."]) return MSGPAccessGroupLeave;

		// Granted by an exact entry or a "<TeamID>.*" wildcard. The probe
		// resolves one group, so comparing against it alone would pin away
		// queries that would have succeeded on an install holding several.
		if (msgpProcessHoldsKeychainGroup(requested)) return MSGPAccessGroupLeave;

		NSString *ours = msgpResolvedAccessGroup();
		if (ours.length > 0 && [requested isEqualToString:ours]) {
			return MSGPAccessGroupLeave;
		}

		// Another team's group: the query cannot succeed as written.
		return ours.length > 0 ? MSGPAccessGroupPin : MSGPAccessGroupStrip;
	}

	// No access group from here on: a caller may legitimately own the item, so
	// the modern-keychain markers are honoured and nothing is pinned blind.
	if (!injectWhenMissing) return MSGPAccessGroupLeave;
	if (query[(__bridge NSString *)kSecUseDataProtectionKeychain]) return MSGPAccessGroupLeave;
	if (query[(__bridge NSString *)kSecAttrAccessControl]) return MSGPAccessGroupLeave;
	if (msgpResolvedAccessGroup().length == 0) return MSGPAccessGroupLeave;

	return MSGPAccessGroupPin;
}

// An NSDictionary, so ARC keeps the rewritten copy alive for the call.
static NSDictionary *effectiveDictionary(CFDictionaryRef query, BOOL injectWhenMissing) {
	NSDictionary *incoming = (__bridge NSDictionary *)query;
	switch (accessGroupActionForQuery(incoming, injectWhenMissing)) {
		case MSGPAccessGroupLeave:
			return incoming;
		case MSGPAccessGroupPin: {
			NSMutableDictionary *rewritten = [incoming mutableCopy];
			rewritten[(__bridge NSString *)kSecAttrAccessGroup] = msgpResolvedAccessGroup();
			return rewritten;
		}
		case MSGPAccessGroupStrip: {
			NSMutableDictionary *rewritten = [incoming mutableCopy];
			// Assigning nil removes the key, so every entitled group is searched.
			rewritten[(__bridge NSString *)kSecAttrAccessGroup] = nil;
			return rewritten;
		}
	}
}

static NSDictionary *effectiveQuery(CFDictionaryRef query) {
	return effectiveDictionary(query, YES);
}

// SecItemUpdate's second dictionary: normalise, never add.
static NSDictionary *effectiveUpdateAttributes(CFDictionaryRef attributes) {
	return effectiveDictionary(attributes, NO);
}

#pragma mark - Shims

static OSStatus msgpSecItemAdd(CFDictionaryRef attributes, CFTypeRef *result) {
	@autoreleasepool {
		return origSecItemAdd((__bridge CFDictionaryRef)effectiveQuery(attributes), result);
	}
}

static OSStatus msgpSecItemCopyMatching(CFDictionaryRef query, CFTypeRef *result) {
	@autoreleasepool {
		return origSecItemCopyMatching((__bridge CFDictionaryRef)effectiveQuery(query), result);
	}
}

static OSStatus msgpSecItemUpdate(CFDictionaryRef query, CFDictionaryRef attributesToUpdate) {
	@autoreleasepool {
		return origSecItemUpdate(
			(__bridge CFDictionaryRef)effectiveQuery(query),
			(__bridge CFDictionaryRef)effectiveUpdateAttributes(attributesToUpdate));
	}
}

static OSStatus msgpSecItemDelete(CFDictionaryRef query) {
	@autoreleasepool {
		return origSecItemDelete((__bridge CFDictionaryRef)effectiveQuery(query));
	}
}

// Installed unconditionally, in the main app and in the notification extension
// alike: both have to agree on the group the session is written to.
void rebindSecFuncs() {
	struct rebinding rebinds[4] = {
		{"SecItemAdd", (void *)msgpSecItemAdd, (void **)&origSecItemAdd},
		{"SecItemCopyMatching", (void *)msgpSecItemCopyMatching, (void **)&origSecItemCopyMatching},
		{"SecItemUpdate", (void *)msgpSecItemUpdate, (void **)&origSecItemUpdate},
		{"SecItemDelete", (void *)msgpSecItemDelete, (void **)&origSecItemDelete}
	};
	// The rebind itself must always run; only the log is build-gated.
	__attribute__((unused)) int result = rebind_symbols(rebinds, 4);
	PILog(@"rebind_symbols result: %d", result);
}
