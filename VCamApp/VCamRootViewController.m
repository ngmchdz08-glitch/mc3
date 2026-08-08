#import "VCamRootViewController.h"
#import "VCamSettings.h"
#import <MobileCoreServices/MobileCoreServices.h>
#import <AVFoundation/AVFoundation.h>
#import <AVKit/AVKit.h>
#import <CoreFoundation/CoreFoundation.h>

// ── Design tokens ─────────────────────────────────────────────────────────────
#define BG_TOP      [UIColor colorWithRed:0.05 green:0.05 blue:0.10 alpha:1.0]
#define BG_BOT      [UIColor colorWithRed:0.08 green:0.04 blue:0.14 alpha:1.0]
#define CARD_BG     [UIColor colorWithWhite:1.0 alpha:0.07]
#define CARD_BORDER [UIColor colorWithWhite:1.0 alpha:0.12]
#define ACCENT      [UIColor colorWithRed:0.25 green:0.82 blue:1.00 alpha:1.0]
#define ACCENT2     [UIColor colorWithRed:0.55 green:0.35 blue:1.00 alpha:1.0]
#define GREEN       [UIColor colorWithRed:0.20 green:0.88 blue:0.50 alpha:1.0]
#define RED_CLR     [UIColor colorWithRed:1.00 green:0.35 blue:0.38 alpha:1.0]
#define TEXT        [UIColor whiteColor]
#define TEXT2       [UIColor colorWithWhite:1.0 alpha:0.55]
#define TEXT3       [UIColor colorWithWhite:1.0 alpha:0.30]

static const CGFloat kPad = 20;
static const CGFloat kCardR = 18;

@interface VCamRootViewController () <UIImagePickerControllerDelegate,
                                      UINavigationControllerDelegate>
@property (nonatomic, strong) VCamSettings *settings;
// Status
@property (nonatomic, strong) UIView   *statusDot;
@property (nonatomic, strong) UILabel  *statusLabel;
@property (nonatomic, strong) UILabel  *statusSub;
// Main toggle
@property (nonatomic, strong) UISwitch *mainSwitch;
// Media preview card
@property (nonatomic, strong) UIView   *previewCard;
@property (nonatomic, strong) UIImageView *previewThumb;
@property (nonatomic, strong) UILabel  *previewLabel;
@property (nonatomic, strong) UILabel  *previewSub;
// Zoom
@property (nonatomic, strong) UISlider *zoomSlider;
@property (nonatomic, strong) UILabel  *zoomValueLabel;
// Buttons
@property (nonatomic, strong) UIButton *rotateBtn;
@property (nonatomic, strong) UIButton *flipBtn;
// Scroll
@property (nonatomic, strong) UIScrollView *scroll;
@end

@implementation VCamRootViewController

// ─────────────────────────────────────────────────────────────────────────────
#pragma mark - Lifecycle

- (void)viewDidLoad {
    [super viewDidLoad];
    self.settings = [VCamSettings shared];
    [self buildGradientBackground];
    [self buildUI];
    [self refreshStatus];
    
    // Listen for daemon status updates
    CFNotificationCenterAddObserver(
        CFNotificationCenterGetDarwinNotifyCenter(),
        (__bridge const void *)self,
        vcamStatusCallback,
        CFSTR("com.vcam.camera.status.changed"),
        NULL,
        CFNotificationSuspensionBehaviorDeliverImmediately
    );
}

static void vcamStatusCallback(CFNotificationCenterRef c, void *obs, CFNotificationName n,
                                const void *obj, CFDictionaryRef info) {
    VCamRootViewController *vc = (__bridge VCamRootViewController *)obs;
    dispatch_async(dispatch_get_main_queue(), ^{ [vc refreshStatus]; });
}

- (void)dealloc {
    CFNotificationCenterRemoveObserver(
        CFNotificationCenterGetDarwinNotifyCenter(),
        (__bridge const void *)self,
        CFSTR("com.vcam.camera.status.changed"), NULL);
}

// ─────────────────────────────────────────────────────────────────────────────
#pragma mark - Build UI

- (void)buildGradientBackground {
    CAGradientLayer *grad = [CAGradientLayer layer];
    grad.frame = self.view.bounds;
    grad.colors = @[
        (id)BG_TOP.CGColor,
        (id)BG_BOT.CGColor
    ];
    grad.startPoint = CGPointMake(0, 0);
    grad.endPoint   = CGPointMake(1, 1);
    [self.view.layer insertSublayer:grad atIndex:0];
    self.view.backgroundColor = BG_TOP;
}

- (void)buildUI {
    // Navigation bar style
    self.title = @"VCam";
    self.navigationController.navigationBar.titleTextAttributes = @{
        NSForegroundColorAttributeName: TEXT,
        NSFontAttributeName: [UIFont systemFontOfSize:18 weight:UIFontWeightBold]
    };
    self.navigationController.navigationBar.tintColor = ACCENT;
    self.navigationController.navigationBar.barStyle = UIBarStyleBlack;
    self.navigationController.navigationBar.translucent = YES;

    // Scroll
    _scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    _scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _scroll.showsVerticalScrollIndicator = NO;
    [self.view addSubview:_scroll];

    CGFloat W = self.view.bounds.size.width;
    CGFloat y = 12;

    // ── STATUS CARD ──────────────────────────────────────────────────────────
    UIView *statusCard = [self card:CGRectMake(kPad, y, W - 2*kPad, 72)];
    [_scroll addSubview:statusCard];

    _statusDot = [[UIView alloc] initWithFrame:CGRectMake(16, 26, 10, 10)];
    _statusDot.layer.cornerRadius = 5;
    _statusDot.backgroundColor = [UIColor grayColor];
    [statusCard addSubview:_statusDot];

    _statusLabel = [self label:@"Checking..." font:[UIFont systemFontOfSize:15 weight:UIFontWeightSemibold]
                         color:TEXT frame:CGRectMake(34, 17, W - 2*kPad - 50, 20)];
    [statusCard addSubview:_statusLabel];

    _statusSub = [self label:@"Open Camera app to start" font:[UIFont systemFontOfSize:12 weight:UIFontWeightRegular]
                       color:TEXT2 frame:CGRectMake(34, 39, W - 2*kPad - 80, 16)];
    [statusCard addSubview:_statusSub];

    y += 80;

    // ── MAIN TOGGLE CARD ─────────────────────────────────────────────────────
    UIView *toggleCard = [self card:CGRectMake(kPad, y, W - 2*kPad, 64)];
    [_scroll addSubview:toggleCard];

    UILabel *toggleTitle = [self label:@"Enable VCam" font:[UIFont systemFontOfSize:16 weight:UIFontWeightSemibold]
                                 color:TEXT frame:CGRectMake(16, 12, 200, 22)];
    [toggleCard addSubview:toggleTitle];

    UILabel *toggleSub = [self label:@"Replace camera with virtual video"
                                font:[UIFont systemFontOfSize:12 weight:UIFontWeightRegular]
                               color:TEXT2 frame:CGRectMake(16, 36, W - 2*kPad - 80, 16)];
    [toggleCard addSubview:toggleSub];

    _mainSwitch = [[UISwitch alloc] init];
    _mainSwitch.center = CGPointMake(W - 2*kPad - 30, 32);
    _mainSwitch.onTintColor = ACCENT;
    _mainSwitch.on = _settings.selectedMediaPath.length > 0;
    [_mainSwitch addTarget:self action:@selector(mainToggled:) forControlEvents:UIControlEventValueChanged];
    [toggleCard addSubview:_mainSwitch];
    y += 72;

    // ── MEDIA CARD ───────────────────────────────────────────────────────────
    [_scroll addSubview:[self sectionHeader:@"MEDIA SOURCE" y:y]];
    y += 30;

    _previewCard = [self card:CGRectMake(kPad, y, W - 2*kPad, 88)];
    [_scroll addSubview:_previewCard];

    _previewThumb = [[UIImageView alloc] initWithFrame:CGRectMake(12, 12, 64, 64)];
    _previewThumb.contentMode = UIViewContentModeScaleAspectFill;
    _previewThumb.layer.cornerRadius = 10;
    _previewThumb.layer.masksToBounds = YES;
    _previewThumb.backgroundColor = [UIColor colorWithWhite:1 alpha:0.08];
    _previewThumb.tintColor = TEXT2;
    [self setSymbol:@"film.stack" toImageView:_previewThumb size:28];
    [_previewCard addSubview:_previewThumb];

    _previewLabel = [self label:@"No media selected"
                           font:[UIFont systemFontOfSize:14 weight:UIFontWeightSemibold]
                          color:TEXT
                          frame:CGRectMake(88, 20, W - 2*kPad - 104, 20)];
    [_previewCard addSubview:_previewLabel];

    _previewSub = [self label:@"Tap below to load a video or image"
                         font:[UIFont systemFontOfSize:12 weight:UIFontWeightRegular]
                        color:TEXT2
                        frame:CGRectMake(88, 44, W - 2*kPad - 104, 32)];
    _previewSub.numberOfLines = 2;
    [_previewCard addSubview:_previewSub];
    [self refreshPreviewCard];
    y += 96;

    // Picker buttons row
    CGFloat btnW = (W - 2*kPad - 10) / 2;
    UIButton *vidBtn = [self accentButton:@"video.fill" title:@"Load Video"
                                    color:ACCENT frame:CGRectMake(kPad, y, btnW, 50)];
    [vidBtn addTarget:self action:@selector(pickVideo) forControlEvents:UIControlEventTouchUpInside];
    [_scroll addSubview:vidBtn];

    UIButton *imgBtn = [self accentButton:@"photo.fill" title:@"Load Image"
                                    color:ACCENT2 frame:CGRectMake(kPad + btnW + 10, y, btnW, 50)];
    [imgBtn addTarget:self action:@selector(pickImage) forControlEvents:UIControlEventTouchUpInside];
    [_scroll addSubview:imgBtn];
    y += 58;

    UIButton *clearBtn = [self accentButton:@"trash.fill" title:@"Clear Media"
                                      color:RED_CLR frame:CGRectMake(kPad, y, W - 2*kPad, 44)];
    [clearBtn addTarget:self action:@selector(clearMedia) forControlEvents:UIControlEventTouchUpInside];
    [_scroll addSubview:clearBtn];
    y += 52;

    // ── TRANSFORM CARD ───────────────────────────────────────────────────────
    [_scroll addSubview:[self sectionHeader:@"TRANSFORM" y:y]];
    y += 30;

    UIView *transformCard = [self card:CGRectMake(kPad, y, W - 2*kPad, 120)];
    [_scroll addSubview:transformCard];

    // Zoom row
    UILabel *zoomTitleLbl = [self label:@"Zoom" font:[UIFont systemFontOfSize:13 weight:UIFontWeightMedium]
                                  color:TEXT2 frame:CGRectMake(16, 14, 60, 18)];
    [transformCard addSubview:zoomTitleLbl];

    _zoomValueLabel = [self label:[NSString stringWithFormat:@"%.1fx", _settings.zoom]
                             font:[UIFont monospacedDigitSystemFontOfSize:13 weight:UIFontWeightSemibold]
                            color:ACCENT frame:CGRectMake(W - 2*kPad - 56, 14, 50, 18)];
    _zoomValueLabel.textAlignment = NSTextAlignmentRight;
    [transformCard addSubview:_zoomValueLabel];

    _zoomSlider = [[UISlider alloc] initWithFrame:CGRectMake(16, 36, W - 2*kPad - 32, 30)];
    _zoomSlider.minimumValue = 0.3;
    _zoomSlider.maximumValue = 5.0;
    _zoomSlider.value = _settings.zoom;
    _zoomSlider.minimumTrackTintColor = ACCENT;
    _zoomSlider.thumbTintColor = TEXT;
    [_zoomSlider addTarget:self action:@selector(zoomChanged:) forControlEvents:UIControlEventValueChanged];
    [transformCard addSubview:_zoomSlider];

    // Rotate + Flip buttons
    CGFloat halfW = (W - 2*kPad - 32 - 8) / 2;
    _rotateBtn = [self grayButton:[NSString stringWithFormat:@"↻  Rotate %ld°", (long)_settings.rotationDegrees]
                            frame:CGRectMake(16, 76, halfW, 36)];
    [_rotateBtn addTarget:self action:@selector(rotateVideo:) forControlEvents:UIControlEventTouchUpInside];
    [transformCard addSubview:_rotateBtn];

    _flipBtn = [self grayButton:_settings.horizontalFlip ? @"⇄  Flip: ON" : @"⇄  Flip: OFF"
                          frame:CGRectMake(16 + halfW + 8, 76, halfW, 36)];
    [_flipBtn addTarget:self action:@selector(flipVideo:) forControlEvents:UIControlEventTouchUpInside];
    [_flipBtn setTitleColor:_settings.horizontalFlip ? ACCENT : TEXT2 forState:UIControlStateNormal];
    [transformCard addSubview:_flipBtn];
    y += 128;

    // ── OPTIONS CARD ─────────────────────────────────────────────────────────
    [_scroll addSubview:[self sectionHeader:@"OPTIONS" y:y]];
    y += 30;

    UIView *optCard = [self card:CGRectMake(kPad, y, W - 2*kPad, 60)];
    [_scroll addSubview:optCard];

    UILabel *floatTitle = [self label:@"Floating Button"
                                 font:[UIFont systemFontOfSize:15 weight:UIFontWeightMedium]
                                color:TEXT frame:CGRectMake(16, 8, 200, 20)];
    [optCard addSubview:floatTitle];
    UILabel *floatSub = [self label:@"Show control button on screen"
                               font:[UIFont systemFontOfSize:12 weight:UIFontWeightRegular]
                              color:TEXT2 frame:CGRectMake(16, 30, W - 2*kPad - 80, 16)];
    [optCard addSubview:floatSub];

    UISwitch *floatSwitch = [[UISwitch alloc] init];
    floatSwitch.center = CGPointMake(W - 2*kPad - 30, 30);
    floatSwitch.onTintColor = ACCENT;
    floatSwitch.on = _settings.floatingControlEnabled;
    [floatSwitch addTarget:self action:@selector(floatToggled:) forControlEvents:UIControlEventValueChanged];
    [optCard addSubview:floatSwitch];
    y += 68;

    // ── VERSION footer ───────────────────────────────────────────────────────
    UILabel *ver = [self label:@"VCam • iOS 15 Rootless • arm64"
                          font:[UIFont systemFontOfSize:11 weight:UIFontWeightRegular]
                         color:TEXT3
                         frame:CGRectMake(kPad, y, W - 2*kPad, 20)];
    ver.textAlignment = NSTextAlignmentCenter;
    [_scroll addSubview:ver];
    y += 40;

    _scroll.contentSize = CGSizeMake(W, y);
}

// ─────────────────────────────────────────────────────────────────────────────
#pragma mark - Actions

- (void)mainToggled:(UISwitch *)sw {
    if (!sw.on) {
        _settings.selectedMediaPath = nil;
        _settings.directMediaEnabled = NO;
    } else if (_settings.selectedMediaPath.length == 0) {
        // No media — open picker immediately
        sw.on = NO;
        [self showMediaAlert];
        return;
    }
    [self saveAndNotify];
    [self refreshPreviewCard];
}

- (void)showMediaAlert {
    UIAlertController *alert = [UIAlertController
        alertControllerWithTitle:@"No Media Selected"
        message:@"Please select a video or image to use as virtual camera."
        preferredStyle:UIAlertControllerStyleActionSheet];
    [alert addAction:[UIAlertAction actionWithTitle:@"Load Video" style:UIAlertActionStyleDefault
                                            handler:^(UIAlertAction *a) { [self pickVideo]; }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Load Image" style:UIAlertActionStyleDefault
                                            handler:^(UIAlertAction *a) { [self pickImage]; }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)zoomChanged:(UISlider *)s {
    _settings.zoom = s.value;
    _zoomValueLabel.text = [NSString stringWithFormat:@"%.1fx", s.value];
    [self saveAndNotify];
}

- (void)rotateVideo:(UIButton *)btn {
    _settings.rotationDegrees = (_settings.rotationDegrees + 90) % 360;
    [btn setTitle:[NSString stringWithFormat:@"↻  Rotate %ld°", (long)_settings.rotationDegrees]
         forState:UIControlStateNormal];
    [self saveAndNotify];
}

- (void)flipVideo:(UIButton *)btn {
    _settings.horizontalFlip = !_settings.horizontalFlip;
    BOOL on = _settings.horizontalFlip;
    [btn setTitle:on ? @"⇄  Flip: ON" : @"⇄  Flip: OFF" forState:UIControlStateNormal];
    [btn setTitleColor:on ? ACCENT : TEXT2 forState:UIControlStateNormal];
    [self saveAndNotify];
}

- (void)floatToggled:(UISwitch *)sw {
    _settings.floatingControlEnabled = sw.on;
    [self saveAndNotify];
}

- (void)clearMedia {
    UIAlertController *a = [UIAlertController
        alertControllerWithTitle:@"Clear Media"
        message:@"Stop using virtual camera?"
        preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Clear" style:UIAlertActionStyleDestructive
                                        handler:^(UIAlertAction *_) {
        self.settings.selectedMediaPath = nil;
        self.settings.directMediaEnabled = NO;
        self.mainSwitch.on = NO;
        [self saveAndNotify];
        [self refreshPreviewCard];
        [self refreshStatus];
    }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

- (void)saveAndNotify {
    [_settings save];
    CFNotificationCenterPostNotification(
        CFNotificationCenterGetDarwinNotifyCenter(),
        CFSTR("com.vcam.state.changed"), NULL, NULL, YES);
}

// ─────────────────────────────────────────────────────────────────────────────
#pragma mark - Media Picker

- (void)pickVideo {
    UIImagePickerController *p = [[UIImagePickerController alloc] init];
    p.delegate = self;
    p.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    p.mediaTypes = @[@"public.movie"];
    p.videoQuality = UIImagePickerControllerQualityTypeHigh;
    [self presentViewController:p animated:YES completion:nil];
}

- (void)pickImage {
    UIImagePickerController *p = [[UIImagePickerController alloc] init];
    p.delegate = self;
    p.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    p.mediaTypes = @[@"public.image"];
    [self presentViewController:p animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker
didFinishPickingMediaWithInfo:(NSDictionary<UIImagePickerControllerInfoKey, id> *)info {
    [picker dismissViewControllerAnimated:YES completion:nil];

    // Rootless path
    NSString *mediaDir = @"/var/jb/var/mobile/Library/VCam/Media";
    if (![[NSFileManager defaultManager] fileExistsAtPath:@"/var/jb"]) {
        mediaDir = @"/var/mobile/Library/VCam/Media";
    }
    [[NSFileManager defaultManager] createDirectoryAtPath:mediaDir
                              withIntermediateDirectories:YES attributes:nil error:nil];

    NSString *mediaType = info[UIImagePickerControllerMediaType];

    if ([mediaType isEqualToString:@"public.image"]) {
        UIImage *image = info[UIImagePickerControllerOriginalImage];
        if (!image) return;
        NSData *data = UIImageJPEGRepresentation(image, 0.95);
        NSString *dest = [mediaDir stringByAppendingPathComponent:@"virtual_image.jpg"];
        [data writeToFile:dest atomically:YES];
        _settings.selectedMediaPath = dest;
        _settings.selectedMediaKind = 0;
        _settings.directMediaEnabled = NO;
        _previewThumb.image = image;

    } else if ([mediaType isEqualToString:@"public.movie"]) {
        NSURL *url = info[UIImagePickerControllerMediaURL];
        if (!url) return;
        NSString *dest = [mediaDir stringByAppendingPathComponent:@"virtual_video.mp4"];
        [[NSFileManager defaultManager] removeItemAtPath:dest error:nil];
        [[NSFileManager defaultManager] copyItemAtURL:url toURL:[NSURL fileURLWithPath:dest] error:nil];
        _settings.selectedMediaPath = dest;
        _settings.selectedMediaKind = 1;
        _settings.directMediaEnabled = NO;
        // Generate thumbnail
        [self generateThumbnailForVideo:[NSURL fileURLWithPath:dest]];
    }

    _mainSwitch.on = YES;
    [self saveAndNotify];
    [self refreshPreviewCard];
    [self refreshStatus];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)generateThumbnailForVideo:(NSURL *)url {
    AVAsset *asset = [AVAsset assetWithURL:url];
    AVAssetImageGenerator *gen = [AVAssetImageGenerator assetImageGeneratorWithAsset:asset];
    gen.appliesPreferredTrackTransform = YES;
    CMTime t = CMTimeMakeWithSeconds(0, 600);
    CGImageRef cgImg = [gen copyCGImageAtTime:t actualTime:nil error:nil];
    if (cgImg) {
        _previewThumb.image = [UIImage imageWithCGImage:cgImg];
        CGImageRelease(cgImg);
    }
}

// ─────────────────────────────────────────────────────────────────────────────
#pragma mark - Refresh UI

- (void)refreshPreviewCard {
    NSString *path = _settings.selectedMediaPath;
    BOOL hasMedia = path.length > 0 && [[NSFileManager defaultManager] fileExistsAtPath:path];
    BOOL isVideo  = _settings.selectedMediaKind == 1;

    if (hasMedia) {
        _previewLabel.text = [path lastPathComponent];
        _previewSub.text   = isVideo ? @"Video — looping" : @"Image — static";
        _previewSub.textColor = GREEN;
        if (isVideo && !_previewThumb.image) {
            [self generateThumbnailForVideo:[NSURL fileURLWithPath:path]];
        } else if (!isVideo) {
            _previewThumb.image = [UIImage imageWithContentsOfFile:path];
        }
    } else {
        _previewLabel.text = @"No media selected";
        _previewSub.text   = @"Tap Load Video or Load Image";
        _previewSub.textColor = TEXT2;
        _previewThumb.image = nil;
        [self setSymbol:@"film.stack" toImageView:_previewThumb size:28];
    }
}

- (void)refreshStatus {
    // Read status plist
    NSArray *paths = @[
        @"/var/jb/var/mobile/Library/VCam/CameraStatus.plist",
        @"/var/mobile/Library/VCam/CameraStatus.plist"
    ];
    NSDictionary *status = nil;
    for (NSString *p in paths) {
        status = [NSDictionary dictionaryWithContentsOfFile:p];
        if (status) break;
    }

    NSString *state = status[@"state"] ?: @"unknown";
    NSUInteger count = [status[@"hookedClassCount"] unsignedIntegerValue];
    BOOL active = [state isEqualToString:@"active"];
    BOOL waiting = [state isEqualToString:@"waiting"];

    UIColor *dotColor;
    NSString *msg, *sub;

    if (active) {
        dotColor = GREEN;
        msg = @"Hook Active";
        sub = [NSString stringWithFormat:@"%lu classes hooked", (unsigned long)count];
    } else if (waiting) {
        dotColor = [UIColor colorWithRed:1 green:0.75 blue:0.2 alpha:1];
        msg = @"Waiting for camera…";
        sub = @"Open Camera app to activate";
    } else {
        dotColor = RED_CLR;
        msg = @"Not Running";
        sub = @"Install tweak and respring";
    }

    _statusDot.backgroundColor  = dotColor;
    _statusLabel.text = msg;
    _statusLabel.textColor = dotColor;
    _statusSub.text = sub;

    // Pulse animation on status dot
    [_statusDot.layer removeAllAnimations];
    if (active || waiting) {
        CABasicAnimation *pulse = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
        pulse.fromValue = @1.0; pulse.toValue = @1.4;
        pulse.duration = 0.8; pulse.autoreverses = YES;
        pulse.repeatCount = HUGE_VALF;
        [_statusDot.layer addAnimation:pulse forKey:@"pulse"];
    }
}

// ─────────────────────────────────────────────────────────────────────────────
#pragma mark - UI Helpers

- (UIView *)card:(CGRect)frame {
    UIView *v = [[UIView alloc] initWithFrame:frame];
    v.backgroundColor = CARD_BG;
    v.layer.cornerRadius = kCardR;
    v.layer.borderWidth  = 0.7;
    v.layer.borderColor  = CARD_BORDER.CGColor;
    v.layer.shadowColor  = [UIColor blackColor].CGColor;
    v.layer.shadowOpacity = 0.3;
    v.layer.shadowRadius  = 8;
    v.layer.shadowOffset  = CGSizeMake(0, 3);
    v.clipsToBounds = NO;
    return v;
}

- (UILabel *)label:(NSString *)text font:(UIFont *)font color:(UIColor *)color frame:(CGRect)frame {
    UILabel *l = [[UILabel alloc] initWithFrame:frame];
    l.text = text; l.font = font; l.textColor = color;
    l.numberOfLines = 1;
    return l;
}

- (UIView *)sectionHeader:(NSString *)text y:(CGFloat)y {
    CGFloat W = self.view.bounds.size.width;
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(kPad + 4, y, W, 20)];
    // FIX: UILabel has no 'letterSpacing' property — use attributed string with kern
    NSAttributedString *attrStr = [[NSAttributedString alloc] initWithString:[text uppercaseString]
        attributes:@{
            NSFontAttributeName:            [UIFont systemFontOfSize:10 weight:UIFontWeightBold],
            NSForegroundColorAttributeName: [UIColor colorWithWhite:1 alpha:0.35],
            NSKernAttributeName:            @1.5
        }];
    l.attributedText = attrStr;
    return l;
}


- (UIButton *)accentButton:(NSString *)sf title:(NSString *)title color:(UIColor *)color frame:(CGRect)frame {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.frame = frame;
    btn.backgroundColor = [color colorWithAlphaComponent:0.18];
    btn.layer.cornerRadius = 14;
    btn.layer.borderWidth  = 0.8;
    btn.layer.borderColor  = [color colorWithAlphaComponent:0.5].CGColor;
    btn.tintColor = color;

    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration
        configurationWithPointSize:15 weight:UIImageSymbolWeightMedium];
    UIImage *icon = [[UIImage systemImageNamed:sf] imageWithConfiguration:cfg];

    [btn setImage:icon forState:UIControlStateNormal];
    [btn setTitle:[NSString stringWithFormat:@"  %@", title] forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];

    [btn addTarget:self action:@selector(btnPressed:) forControlEvents:UIControlEventTouchDown];
    [btn addTarget:self action:@selector(btnReleased:) forControlEvents:UIControlEventTouchUpInside|UIControlEventTouchUpOutside|UIControlEventTouchCancel];
    return btn;
}

- (UIButton *)grayButton:(NSString *)title frame:(CGRect)frame {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.frame = frame;
    btn.backgroundColor = [UIColor colorWithWhite:1 alpha:0.08];
    btn.layer.cornerRadius = 10;
    [btn setTitle:title forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    [btn setTitleColor:TEXT2 forState:UIControlStateNormal];
    return btn;
}

- (void)btnPressed:(UIButton *)btn {
    [UIView animateWithDuration:0.1 animations:^{ btn.transform = CGAffineTransformMakeScale(0.95, 0.95); }];
}
- (void)btnReleased:(UIButton *)btn {
    [UIView animateWithDuration:0.15 animations:^{ btn.transform = CGAffineTransformIdentity; }];
}

- (void)setSymbol:(NSString *)name toImageView:(UIImageView *)iv size:(CGFloat)size {
    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:size weight:UIImageSymbolWeightLight];
    iv.image = [[UIImage systemImageNamed:name] imageWithConfiguration:cfg];
    iv.contentMode = UIViewContentModeCenter;
}

@end
