# MSGPNotifyBridge.dylib - the notification-extension half of the sideload
# compatibility layer. Built separately and injected into
# MessengerNotificationServiceExtension.appex by build.py.
#
# DELIBERATELY NOT A TARGET OF THE ROOT MAKEFILE. A second target there would
# be packaged into the .deb, and cyan would then inject this dylib into the
# main binary as well, installing the same redirects twice.
#
#   make -C MSGPNotifyBridge/src FINALPACKAGE=1
#   -> MSGPNotifyBridge/src/.theos/obj/MSGPNotifyBridge.dylib

TARGET := iphone:clang:latest:15.1
ARCHS  := arm64

# Emptied on purpose, overriding anything inherited: this dylib is only ever
# loaded from inside a re-signed .ipa, where the rootless loader-path
# indirection must not apply.
THEOS_PACKAGE_SCHEME :=
THEOS ?= $(HOME)/theos

include $(THEOS)/makefiles/common.mk

LIBRARY_NAME = MSGPNotifyBridge

# Compiled from the main tree, not copied: the app and the extension have to
# resolve the container and the access group with the same code.
MSGPNotifyBridge_FILES = \
	MSGPNotifyBridge.mm \
	../../src/PluginsInject/Paths.mm \
	../../src/PluginsInject/PluginsInject.mm \
	../../src/PluginsInject/SecRebinds.xm \
	../../src/Core/fishhook/fishhook.c

MSGPNotifyBridge_CFLAGS = -fobjc-arc -Wno-deprecated-declarations \
	-I../../src/PluginsInject -DMSGP_NOTIFY_BRIDGE=1

# No UIKit and no Cydia Substrate. MobileCoreServices is only here to make
# sure LSBundleProxy is loaded inside an extension.
MSGPNotifyBridge_FRAMEWORKS = Foundation Security MobileCoreServices

MSGPNotifyBridge_INSTALL_PATH = /Applications/Messenger.app/PlugIns/MessengerNotificationServiceExtension.appex

include $(THEOS_MAKE_PATH)/library.mk
