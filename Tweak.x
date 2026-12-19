#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

@interface _UIAlertControllerView : UIView
@end

@interface _UIInterfaceActionGroupView : UIView
@end

@interface _UIInterfaceActionSeparatableSequenceView : UIView
@end

@interface _UIInterfaceActionRepresentationView : UIView
@end

@interface _UIInterfaceActionCustomViewRepresentationView : UIView
@end

@interface PLPlatterView : UIView
@end

static NSString * const kSuiteName = @"com.shluzow.newnotify";

static BOOL kEnabled = YES;
static BOOL kStyleAlerts = YES;
static BOOL kLeftAlignText = YES;
static BOOL kCapsuleButtons = YES;
static BOOL kHideSeparators = YES;
static BOOL kForceDarkGlass = YES;
static BOOL kStyleBanners = YES;
static CGFloat kCornerRadius = 32.0;

static void nn_loadPrefs(void) {
    NSUserDefaults *prefs = [[NSUserDefaults alloc] initWithSuiteName:kSuiteName];
    kEnabled        = [prefs objectForKey:@"enabled"]        ? [prefs boolForKey:@"enabled"]        : YES;
    kStyleAlerts    = [prefs objectForKey:@"styleAlerts"]    ? [prefs boolForKey:@"styleAlerts"]    : YES;
    kLeftAlignText  = [prefs objectForKey:@"leftAlignText"]  ? [prefs boolForKey:@"leftAlignText"]  : YES;
    kCapsuleButtons = [prefs objectForKey:@"capsuleButtons"] ? [prefs boolForKey:@"capsuleButtons"] : YES;
    kHideSeparators = [prefs objectForKey:@"hideSeparators"] ? [prefs boolForKey:@"hideSeparators"] : YES;
    kForceDarkGlass = [prefs objectForKey:@"forceDarkGlass"] ? [prefs boolForKey:@"forceDarkGlass"] : YES;
    kStyleBanners   = [prefs objectForKey:@"styleBanners"]   ? [prefs boolForKey:@"styleBanners"]   : YES;
    kCornerRadius   = [prefs objectForKey:@"cornerRadius"]   ? [prefs floatForKey:@"cornerRadius"]  : 32.0;
}

static void nn_hideSeparatorsInView(UIView *root) {
    if (!root) return;
    for (UIView *sub in root.subviews) {
        NSString *cls = NSStringFromClass([sub class]);
        BOOL isSepClass = ([cls rangeOfString:@"Separator"].location != NSNotFound);
        BOOL isHairline = (![sub isKindOfClass:[UILabel class]] &&
                           ![sub isKindOfClass:[UIImageView class]] &&
                           sub.bounds.size.width > 0 &&
                           sub.bounds.size.height > 0 &&
                           (sub.bounds.size.width <= 1.5 || sub.bounds.size.height <= 1.5));
        if (isSepClass || isHairline) {
            sub.hidden = YES;
            sub.alpha = 0.0;
        } else {
            nn_hideSeparatorsInView(sub);
        }
    }
}

static void nn_styleHeaderLabels(UIView *root) {
    if (!root) return;
    for (UIView *sub in root.subviews) {
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls rangeOfString:@"ActionGroup"].location != NSNotFound ||
            [cls rangeOfString:@"ActionRepresentation"].location != NSNotFound) {
            continue;
        }
        if ([sub isKindOfClass:[UILabel class]]) {
            UILabel *lbl = (UILabel *)sub;
            if (kLeftAlignText) {
                lbl.textAlignment = NSTextAlignmentLeft;
            }
            UIFontDescriptorSymbolicTraits traits = lbl.font.fontDescriptor.symbolicTraits;
            BOOL isBold = (traits & UIFontDescriptorTraitBold) != 0 || lbl.font.pointSize >= 16.5;
            if (isBold) {
                lbl.textColor = [UIColor whiteColor];
            } else {
                lbl.textColor = [UIColor colorWithRed:0.88 green:0.88 blue:0.92 alpha:0.65];
            }
        } else {
            nn_styleHeaderLabels(sub);
        }
    }
}

static void nn_styleActionRepresentation(UIView *repView) {
    if (!kEnabled || !kStyleAlerts || !kCapsuleButtons || !repView) return;
    if (repView.bounds.size.width < 12.0 || repView.bounds.size.height < 12.0) return;

    repView.backgroundColor = [UIColor clearColor];

    for (UIView *sub in repView.subviews) {
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls rangeOfString:@"Separator"].location != NSNotFound ||
            [cls rangeOfString:@"Highlight"].location != NSNotFound) {
            sub.hidden = YES;
            sub.alpha = 0.0;
        }
    }

    // Определяем порядок кнопки среди соседних действий
    NSMutableArray<UIView *> *siblings = [NSMutableArray array];
    for (UIView *v in repView.superview.subviews) {
        if (v.hidden || v.bounds.size.width < 12.0 || v.bounds.size.height < 12.0) continue;
        NSString *cls = NSStringFromClass([v class]);
        if ([cls rangeOfString:@"ActionRepresentation"].location != NSNotFound) {
            [siblings addObject:v];
        }
    }

    BOOL isHorizontal = (repView.superview.bounds.size.width > repView.bounds.size.width * 1.35 && siblings.count > 1);
    [siblings sortUsingComparator:^NSComparisonResult(UIView *a, UIView *b) {
        CGFloat va = isHorizontal ? a.frame.origin.x : a.frame.origin.y;
        CGFloat vb = isHorizontal ? b.frame.origin.x : b.frame.origin.y;
        if (va < vb) return NSOrderedAscending;
        if (va > vb) return NSOrderedDescending;
        return NSOrderedSame;
    }];

    NSUInteger idx = [siblings indexOfObject:repView];
    if (idx == NSNotFound) idx = 0;
    NSUInteger total = MAX((NSUInteger)1, siblings.count);

    CGRect pillRect;
    if (isHorizontal) {
        CGFloat leftPad = (idx == 0) ? 14.0 : 5.0;
        CGFloat rightPad = (idx == total - 1) ? 14.0 : 5.0;
        CGFloat h = MAX(32.0, repView.bounds.size.height - 14.0);
        pillRect = CGRectMake(leftPad, 3.0, MAX(24.0, repView.bounds.size.width - leftPad - rightPad), h);
    } else {
        CGFloat h = MAX(34.0, repView.bounds.size.height - 10.0);
        pillRect = CGRectMake(14.0, 3.0, MAX(24.0, repView.bounds.size.width - 28.0), h);
    }

    CALayer *pillLayer = nil;
    for (CALayer *l in repView.layer.sublayers) {
        if ([l.name isEqualToString:@"NNButtonPill"]) {
            pillLayer = l;
            break;
        }
    }
    if (!pillLayer) {
        pillLayer = [CALayer layer];
        pillLayer.name = @"NNButtonPill";
        [repView.layer insertSublayer:pillLayer atIndex:0];
    }

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    pillLayer.frame = pillRect;
    pillLayer.cornerRadius = pillRect.size.height / 2.0;
    pillLayer.cornerCurve = kCACornerCurveContinuous;

    // Проверяем текст кнопки (первая кнопка — синяя iOS 26, удаление — красная, остальные — стеклянные)
    __block NSString *btnTitle = @"";
    void (^findLabel)(UIView *) = ^(UIView *v) {
        for (UIView *sub in v.subviews) {
            if ([sub isKindOfClass:[UILabel class]]) {
                btnTitle = ((UILabel *)sub).text ?: @"";
            } else {
                for (UIView *inner in sub.subviews) {
                    if ([inner isKindOfClass:[UILabel class]]) {
                        btnTitle = ((UILabel *)inner).text ?: @"";
                    }
                }
            }
        }
    };
    findLabel(repView);

    BOOL isDestructive = ([btnTitle rangeOfString:@"Удалить" options:NSCaseInsensitiveSearch].location != NSNotFound ||
                          [btnTitle rangeOfString:@"Delete" options:NSCaseInsensitiveSearch].location != NSNotFound ||
                          [btnTitle rangeOfString:@"Сбросить" options:NSCaseInsensitiveSearch].location != NSNotFound);

    if (isDestructive) {
        pillLayer.backgroundColor = [UIColor colorWithRed:1.0 green:0.27 blue:0.23 alpha:0.95].CGColor;
        pillLayer.borderWidth = 0.0;
    } else if (idx == 0) {
        pillLayer.backgroundColor = [UIColor colorWithRed:0.08 green:0.58 blue:1.0 alpha:1.0].CGColor;
        pillLayer.borderWidth = 0.0;
    } else {
        pillLayer.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.15].CGColor;
        pillLayer.borderWidth = 0.6;
        pillLayer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.14].CGColor;
    }
    [CATransaction commit];

    // Белый жирный шрифт по центру пилюли
    for (UIView *sub in repView.subviews) {
        if ([sub isKindOfClass:[UILabel class]]) {
            UILabel *lbl = (UILabel *)sub;
            lbl.textColor = [UIColor whiteColor];
            lbl.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightSemibold];
            lbl.center = CGPointMake(CGRectGetMidX(pillRect), CGRectGetMidY(pillRect));
        }
        for (UIView *inner in sub.subviews) {
            if ([inner isKindOfClass:[UILabel class]]) {
                UILabel *lbl = (UILabel *)inner;
                lbl.textColor = [UIColor whiteColor];
                lbl.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightSemibold];
            }
        }
    }
}

// ============================================================================
// ГРУППА 1: UIKit (Все алерты, системные окна доверия/батареи и ActionSheet)
// ============================================================================
%group UIKitAlertHooks

%hook _UIAlertControllerView

- (void)layoutSubviews {
    %orig;
    if (!kEnabled || !kStyleAlerts) return;

    if (kForceDarkGlass) {
        self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    }

    self.layer.cornerRadius = kCornerRadius;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.clipsToBounds = YES;

    // Скругление и затемнение подложки стекла
    for (UIView *sub in self.subviews) {
        if (fabs(sub.bounds.size.width - self.bounds.size.width) < 4.0 &&
            fabs(sub.bounds.size.height - self.bounds.size.height) < 4.0) {
            sub.layer.cornerRadius = kCornerRadius;
            sub.layer.cornerCurve = kCACornerCurveContinuous;
            sub.clipsToBounds = YES;
            if ([sub isKindOfClass:[UIVisualEffectView class]] && kForceDarkGlass) {
                UIVisualEffectView *vev = (UIVisualEffectView *)sub;
                vev.effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark];
                vev.contentView.backgroundColor = [UIColor colorWithRed:0.15 green:0.14 blue:0.17 alpha:0.65];
            }
        }
    }

    // Тонкая стеклянная обводка Liquid Glass по периметру
    CAShapeLayer *borderLayer = nil;
    for (CALayer *l in self.layer.sublayers) {
        if ([l.name isEqualToString:@"NNGlassBorder"]) {
            borderLayer = (CAShapeLayer *)l;
            break;
        }
    }
    if (!borderLayer) {
        borderLayer = [CAShapeLayer layer];
        borderLayer.name = @"NNGlassBorder";
        borderLayer.fillColor = [UIColor clearColor].CGColor;
        [self.layer addSublayer:borderLayer];
    }
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    borderLayer.frame = self.bounds;
    borderLayer.path = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(self.bounds, 0.5, 0.5) cornerRadius:kCornerRadius].CGPath;
    borderLayer.strokeColor = [UIColor colorWithWhite:1.0 alpha:0.18].CGColor;
    borderLayer.lineWidth = 1.0;
    [CATransaction commit];

    nn_styleHeaderLabels(self);
    if (kHideSeparators) {
        nn_hideSeparatorsInView(self);
    }
}

%end

%hook _UIInterfaceActionGroupView

- (void)layoutSubviews {
    %orig;
    if (!kEnabled || !kStyleAlerts) return;
    if (kHideSeparators) {
        nn_hideSeparatorsInView(self);
    }
}

%end

%hook _UIInterfaceActionSeparatableSequenceView

- (void)layoutSubviews {
    %orig;
    if (!kEnabled || !kStyleAlerts) return;
    if (kHideSeparators) {
        nn_hideSeparatorsInView(self);
    }
}

%end

%hook _UIInterfaceActionRepresentationView

- (void)layoutSubviews {
    %orig;
    nn_styleActionRepresentation(self);
}

%end

%hook _UIInterfaceActionCustomViewRepresentationView

- (void)layoutSubviews {
    %orig;
    nn_styleActionRepresentation(self);
}

%end

%end // UIKitAlertHooks

// ============================================================================
// ГРУППА 2: SpringBoard (Баннеры и уведомления на экране блокировки)
// ============================================================================
%group SpringBoardBannerHooks

%hook PLPlatterView

- (void)layoutSubviews {
    %orig;
    if (!kEnabled || !kStyleBanners) return;
    if (self.bounds.size.height < 36.0 || self.bounds.size.width < 120.0) return;

    CGFloat r = MIN(kCornerRadius, self.bounds.size.height * 0.42);
    self.layer.cornerRadius = r;
    self.layer.cornerCurve = kCACornerCurveContinuous;

    for (UIView *sub in self.subviews) {
        if (fabs(sub.bounds.size.width - self.bounds.size.width) < 4.0 &&
            fabs(sub.bounds.size.height - self.bounds.size.height) < 4.0) {
            sub.layer.cornerRadius = r;
            sub.layer.cornerCurve = kCACornerCurveContinuous;
            sub.clipsToBounds = YES;
        }
    }

    CAShapeLayer *rim = nil;
    for (CALayer *l in self.layer.sublayers) {
        if ([l.name isEqualToString:@"NNBannerRim"]) {
            rim = (CAShapeLayer *)l;
            break;
        }
    }
    if (!rim) {
        rim = [CAShapeLayer layer];
        rim.name = @"NNBannerRim";
        rim.fillColor = [UIColor clearColor].CGColor;
        [self.layer addSublayer:rim];
    }
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    rim.frame = self.bounds;
    rim.path = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(self.bounds, 0.5, 0.5) cornerRadius:r].CGPath;
    rim.strokeColor = [UIColor colorWithWhite:1.0 alpha:0.22].CGColor;
    rim.lineWidth = 0.9;
    [CATransaction commit];
}

%end

%end // SpringBoardBannerHooks

// ============================================================================
// Инициализация
// ============================================================================
static void nn_prefsChanged(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    nn_loadPrefs();
}

%ctor {
    nn_loadPrefs();
    %init(UIKitAlertHooks);

    NSString *bundleID = [NSBundle mainBundle].bundleIdentifier ?: @"";
    if ([bundleID isEqualToString:@"com.apple.springboard"]) {
        %init(SpringBoardBannerHooks);
    }

    CFNotificationCenterAddObserver(
        CFNotificationCenterGetDarwinNotifyCenter(),
        NULL,
        nn_prefsChanged,
        CFSTR("com.shluzow.newnotify/ReloadPrefs"),
        NULL,
        CFNotificationSuspensionBehaviorDeliverImmediately
    );
}
