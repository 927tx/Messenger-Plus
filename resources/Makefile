include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = MessengerPlus

MessengerPlus_INSTALL_PATH = /Library/Application Support

# Info.plist plus every PNG in bundle/ (logo, footer icons at @1x/@2x/@3x). A
# wildcard so a newly rasterised icon ships without editing here.
MessengerPlus_RESOURCE_FILES = bundle/Info.plist $(wildcard bundle/*.png)

# RESOURCE_DIRS copies each folder's *contents* into the bundle root.
#   ../Localizations -> Base.lproj/ ar.lproj/ … (loaded by MSGPLocalizedString)
#   ../resources/logo -> msgplus_* custom app-icon logos. These ship inside
#     MessengerPlus.bundle so they travel with the tweak; build.sh's cyan step
#     then drops them at the app root and registers them in the app's Info.plist.
MessengerPlus_RESOURCE_DIRS = ../Localizations ../resources/logo

include $(THEOS_MAKE_PATH)/bundle.mk
