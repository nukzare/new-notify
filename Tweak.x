#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

@protocol NNInterfaceActionLike <NSObject>
@optional
- (NSString *)title;
- (NSInteger)type;
@end

@interface _UIAlertControllerView : UIView
@end

@interface _UIInterfaceActionGroupView : UIView
@end

@interface _UIInterfaceActionSeparatableSequenceView : UIView
@end

@interface _UIInterfaceActionRepresentationView : UIView
- (id<NNInterfaceActionLike>)action;
@end

@interface _UIInterfaceActionCustomViewRepresentationView : UIView
- (id<NNInterfaceActionLike>)action;
@end

@interface PLPlatterView : UIView
@end

static NSString * const kSuiteName = @"com.shluzow.newnotify";
static const NSInteger kNNPillViewTag = 26901;
static const NSInteger kNNButtonLabelTag = 26902;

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
        if (sub.tag == kNNPillViewTag) continue;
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
        if (sub.tag == kNNPillViewTag) continue;
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls rangeOfString:@"SeparatableSequence"].location != NSNotFound ||
            [cls rangeOfString:@"ActionRepresentation"].location != NSNotFound) {
            continue;
        }
        if ([sub isKindOfClass:[UILabel class]]) {
            UILabel *lbl = (UILabel *)sub;
            if (lbl.tag == kNNButtonLabelTag) continue;

            if (kLeftAlignText) {
                if (lbl.textAlignment != NSTextAlignmentLeft) {
                    lbl.textAlignment = NSTextAlignmentLeft;
                }
                if (lbl.attributedText.length > 0) {
                    NSParagraphStyle *existing = [lbl.attributedText attribute:NSParagraphStyleAttributeName atIndex:0 effectiveRange:NULL];
                    if (!existing || existing.alignment != NSTextAlignmentLeft) {
                        NSMutableAttributedString *m = [lbl.attributedText mutableCopy];
                        NSMutableParagraphStyle *ps = existing ? [existing mutableCopy] : [[NSMutableParagraphStyle alloc] init];
                        ps.alignment = NSTextAlignmentLeft;
                        [m addAttribute:NSParagraphStyleAttributeName value:ps range:NSMakeRange(0, m.length)];
                        lbl.attributedText = m;
                    }
                }
            }

            UIFontDescriptorSymbolicTraits traits = lbl.font.fontDescriptor.symbolicTraits;
            BOOL isBold = (traits & UIFontDescriptorTraitBold) != 0 || lbl.font.pointSize >= 16.5;
            UIColor *targetColor = isBold
                ? [UIColor whiteColor]
                : [UIColor colorWithRed:0.88 green:0.88 blue:0.92 alpha:0.65];
            if (![lbl.textColor isEqual:targetColor]) {
                lbl.textColor = targetColor;
            }
        } else {
            nn_styleHeaderLabels(sub);
        }
    }
}

static void nn_collectRepresentations(UIView *root, NSMutableArray<UIView *> *outList) {
    if (!root) return;
    for (UIView *sub in root.subviews) {
        if (sub.hidden || sub.alpha < 0.01) continue;
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls rangeOfString:@"ActionRepresentation"].location != NSNotFound) {
            if (sub.bounds.size.width >= 12.0 && sub.bounds.size.height >= 12.0) {
                [outList addObject:sub];
            }
        } else {
            nn_collectRepresentations(sub, outList);
        }
    }
}

static void nn_forceWhiteTextRecursive(UIView *root, UIView *skipView, NSMutableString *foundTitle) {
    if (!root || root == skipView) return;

    NSString *cls = NSStringFromClass([root class]);
    if ([cls rangeOfString:@"Separator"].location != NSNotFound ||
        [cls rangeOfString:@"Highlight"].location != NSNotFound) {
        root.hidden = YES;
        root.alpha = 0.0;
        return;
    }

    root.tintColor = [UIColor whiteColor];
    root.tintAdjustmentMode = UIViewTintAdjustmentModeNormal;

    if ([root isKindOfClass:[UIVisualEffectView class]]) {
        UIVisualEffectView *vev = (UIVisualEffectView *)root;
        if ([vev.effect isKindOfClass:[UIVibrancyEffect class]]) {
            vev.effect = nil;
        }
    }

    if ([root isKindOfClass:[UILabel class]]) {
        UILabel *lbl = (UILabel *)root;
        lbl.tag = kNNButtonLabelTag;
        lbl.hidden = NO;
        lbl.alpha = 1.0;
        lbl.tintColor = [UIColor whiteColor];
        lbl.tintAdjustmentMode = UIViewTintAdjustmentModeNormal;
        lbl.backgroundColor = [UIColor clearColor];
        lbl.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightSemibold];
        lbl.adjustsFontSizeToFitWidth = YES;
        lbl.minimumScaleFactor = 0.72;

        if (![lbl.textColor isEqual:[UIColor whiteColor]]) {
            lbl.textColor = [UIColor whiteColor];
        }
        if (lbl.attributedText.length > 0) {
            UIColor *cur = [lbl.attributedText attribute:NSForegroundColorAttributeName atIndex:0 effectiveRange:NULL];
            if (![cur isEqual:[UIColor whiteColor]]) {
                NSMutableAttributedString *m = [lbl.attributedText mutableCopy];
                [m addAttribute:NSForegroundColorAttributeName value:[UIColor whiteColor] range:NSMakeRange(0, m.length)];
                lbl.attributedText = m;
            }
        }
        if (foundTitle.length == 0 && lbl.text.length > 0) {
            [foundTitle appendString:lbl.text];
        }
        return;
    }

    if (![root isKindOfClass:[UIImageView class]]) {
        root.backgroundColor = [UIColor clearColor];
    }

    for (UIView *sub in root.subviews) {
        if (sub == skipView) continue;
        nn_forceWhiteTextRecursive(sub, skipView, foundTitle);
    }
}

static void nn_styleActionRepresentation(UIView *repView) {
    if (!repView) return;

    if (!kEnabled || !kStyleAlerts || !kCapsuleButtons) {
        [[repView viewWithTag:kNNPillViewTag] removeFromSuperview];
        return;
    }

    if (repView.bounds.size.width < 12.0 || repView.bounds.size.height < 12.0) return;

    repView.backgroundColor = [UIColor clearColor];
    repView.tintColor = [UIColor whiteColor];
    repView.tintAdjustmentMode = UIViewTintAdjustmentModeNormal;

    // 1. Находим общий контейнер кнопок (SeparatableSequenceView), чтобы видеть всех соседей
    UIView *container = repView.superview;
    UIView *walk = repView.superview;
    while (walk) {
        NSString *wCls = NSStringFromClass([walk class]);
        if ([wCls rangeOfString:@"SeparatableSequence"].location != NSNotFound ||
            [wCls rangeOfString:@"ActionGroup"].location != NSNotFound) {
            container = walk;
            break;
        }
        walk = walk.superview;
    }

    NSMutableArray<UIView *> *siblings = [NSMutableArray array];
    nn_collectRepresentations(container, siblings);

    BOOL isHorizontal = NO;
    if (siblings.count > 1) {
        CGRect f0 = [siblings[0] convertRect:siblings[0].bounds toView:container];
        CGRect f1 = [siblings[1] convertRect:siblings[1].bounds toView:container];
        isHorizontal = (fabs(f0.origin.x - f1.origin.x) > 20.0);
    }

    [siblings sortUsingComparator:^NSComparisonResult(UIView *a, UIView *b) {
        CGRect fa = [a convertRect:a.bounds toView:container];
        CGRect fb = [b convertRect:b.bounds toView:container];
        CGFloat va = isHorizontal ? fa.origin.x : fa.origin.y;
        CGFloat vb = isHorizontal ? fb.origin.x : fb.origin.y;
        if (va < vb) return NSOrderedAscending;
        if (va > vb) return NSOrderedDescending;
        return NSOrderedSame;
    }];

    NSUInteger idx = [siblings indexOfObject:repView];
    if (idx == NSNotFound) idx = 0;
    NSUInteger total = MAX((NSUInteger)1, siblings.count);

    // 2. Создаём подложку-пилюлю как UIView и жёстко отправляем на самый нижний слой
    UIView *pillView = [repView viewWithTag:kNNPillViewTag];
    if (!pillView) {
        pillView = [[UIView alloc] init];
        pillView.tag = kNNPillViewTag;
        pillView.userInteractionEnabled = NO;
        [repView insertSubview:pillView atIndex:0];
    }

    CGRect pillRect;
    if (isHorizontal) {
        CGFloat leftPad = (idx == 0) ? 14.0 : 5.0;
        CGFloat rightPad = (idx == total - 1) ? 14.0 : 5.0;
        CGFloat vPad = 6.0;
        CGFloat h = MAX(32.0, repView.bounds.size.height - vPad * 2.0);
        pillRect = CGRectMake(leftPad, vPad, MAX(24.0, repView.bounds.size.width - leftPad - rightPad), h);
    } else {
        CGFloat hPad = 10.0;
        CGFloat vPad = 5.0;
        CGFloat h = MAX(34.0, repView.bounds.size.height - vPad * 2.0);
        pillRect = CGRectMake(hPad, vPad, MAX(24.0, repView.bounds.size.width - hPad * 2.0), h);
    }

    pillView.frame = pillRect;
    pillView.layer.cornerRadius = pillRect.size.height / 2.0;
    pillView.layer.cornerCurve = kCACornerCurveContinuous;
    pillView.layer.zPosition = -10.0;
    [repView sendSubviewToBack:pillView];

    // 3. Поднимаем весь текст над пилюлей и принудительно красим в белый
    NSMutableString *foundTitle = [NSMutableString string];
    for (UIView *sub in repView.subviews) {
        if (sub == pillView) continue;
        sub.layer.zPosition = 10.0;
        nn_forceWhiteTextRecursive(sub, pillView, foundTitle);
    }

    // 4. Определяем тип действия (Destructive / Cancel / Primary)
    NSInteger actionType = 0;
    NSString *actionTitle = foundTitle;
    if ([repView respondsToSelector:@selector(action)]) {
        id<NNInterfaceActionLike> act = [(_UIInterfaceActionRepresentationView *)repView action];
        if (act) {
            if ([act respondsToSelector:@selector(type)]) {
                actionType = [act type];
            }
            if ([act respondsToSelector:@selector(title)] && [act title].length > 0) {
                actionTitle = [act title];
            }
        }
    }

    BOOL isDestructive = (actionType == 2 ||
                          [actionTitle rangeOfString:@"Удалить" options:NSCaseInsensitiveSearch].location != NSNotFound ||
                          [actionTitle rangeOfString:@"Delete" options:NSCaseInsensitiveSearch].location != NSNotFound ||
                          [actionTitle rangeOfString:@"Сбросить" options:NSCaseInsensitiveSearch].location != NSNotFound ||
                          [actionTitle rangeOfString:@"Reset" options:NSCaseInsensitiveSearch].location != NSNotFound);

    BOOL isCancel = (actionType == 1 ||
                     [actionTitle caseInsensitiveCompare:@"Отменить"] == NSOrderedSame ||
                     [actionTitle caseInsensitiveCompare:@"Отмена"] == NSOrderedSame ||
                     [actionTitle caseInsensitiveCompare:@"Cancel"] == NSOrderedSame);

    if (isDestructive) {
        pillView.backgroundColor = [UIColor colorWithRed:0.92 green:0.22 blue:0.20 alpha:0.92];
        pillView.layer.borderWidth = 0.0;
    } else if (isHorizontal && idx == 0) {
        pillView.backgroundColor = [UIColor colorWithRed:0.08 green:0.58 blue:1.0 alpha:1.0];
        pillView.layer.borderWidth = 0.0;
    } else if (!isHorizontal && total <= 2 && idx == 0 && !isCancel) {
        pillView.backgroundColor = [UIColor colorWithRed:0.08 green:0.58 blue:1.0 alpha:1.0];
        pillView.layer.borderWidth = 0.0;
    } else {
        pillView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.16];
        pillView.layer.borderWidth = 0.6;
        pillView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.16].CGColor;
    }
}

// ============================================================================
// ГРУППА 1: UIKit (Все алерты, системные окна, ActionSheet и защита белого текста)
// ============================================================================
%group UIKitAlertHooks

%hook UILabel

- (void)setTextColor:(UIColor *)color {
    if (self.tag == kNNButtonLabelTag && kEnabled && kStyleAlerts && kCapsuleButtons) {
        %orig([UIColor whiteColor]);
        return;
    }
    %orig;
}

- (void)setAttributedText:(NSAttributedString *)attributedText {
    if (self.tag == kNNButtonLabelTag && kEnabled && kStyleAlerts && kCapsuleButtons && attributedText.length > 0) {
        NSMutableAttributedString *m = [attributedText mutableCopy];
        [m addAttribute:NSForegroundColorAttributeName value:[UIColor whiteColor] range:NSMakeRange(0, m.length)];
        %orig(m);
        return;
    }
    %orig;
}

%end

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
    nn_styleHeaderLabels(self);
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

- (void)didMoveToWindow {
    %orig;
    if (self.window) {
        nn_styleActionRepresentation(self);
    }
}

- (void)tintColorDidChange {
    %orig;
    nn_styleActionRepresentation(self);
}

%end

%hook _UIInterfaceActionCustomViewRepresentationView

- (void)layoutSubviews {
    %orig;
    nn_styleActionRepresentation(self);
}

- (void)didMoveToWindow {
    %orig;
    if (self.window) {
        nn_styleActionRepresentation(self);
    }
}

- (void)tintColorDidChange {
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
