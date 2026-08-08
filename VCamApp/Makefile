include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = VCamApp

VCamApp_FILES       = main.m VCamAppDelegate.m VCamRootViewController.m ../VCamOverlay/VCamSettings.m
VCamApp_FRAMEWORKS  = UIKit CoreGraphics CoreFoundation AVFoundation AVKit MobileCoreServices
VCamApp_CFLAGS      = -fobjc-arc -Wno-deprecated-declarations -I../VCamOverlay
VCamApp_LIBRARIES   =

include $(THEOS_MAKE_PATH)/application.mk
