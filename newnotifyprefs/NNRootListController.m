#import "NNRootListController.h"
#import <Preferences/PSSpecifier.h>
#import <QuartzCore/QuartzCore.h>
#import <spawn.h>

@implementation NNRootListController

- (NSArray *)specifiers {
    if (!_specifiers) {
        _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    }
    return _specifiers;
}

- (void)viewDidLoad {
    [super viewDidLoad];

    UIBarButtonItem *respringBtn = [[UIBarButtonItem alloc] initWithTitle:@"Respring"
                                                                    style:UIBarButtonItemStylePlain
                                                                   target:self
                                                                   action:@selector(respringDevice)];
    self.navigationItem.rightBarButtonItem = respringBtn;

    [self setupPreviewHeader];
    [self updatePreview];
}

- (void)setupPreviewHeader {
    CGFloat width = self.view.bounds.size.width;
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 246)];
    header.backgroundColor = [UIColor clearColor];

    CGFloat cardW = MIN(318.0, width - 36.0);
    self.previewCard = [[UIView alloc] initWithFrame:CGRectMake((width - cardW) / 2.0, 14, cardW, 218)];
    self.previewCard.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    self.previewCard.backgroundColor = [UIColor colorWithRed:0.18 green:0.17 blue:0.20 alpha:0.94];
    self.previewCard.layer.cornerRadius = 32.0;
    self.previewCard.layer.cornerCurve = kCACornerCurveContinuous;
    self.previewCard.layer.borderWidth = 1.0;
    self.previewCard.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.18].CGColor;
    self.previewCard.clipsToBounds = YES;

    self.previewTitleLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 18, cardW - 40, 26)];
    self.previewTitleLabel.text = @"Доверять этому компьютеру?";
    self.previewTitleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightBold];
    self.previewTitleLabel.textColor = [UIColor whiteColor];
    [self.previewCard addSubview:self.previewTitleLabel];

    self.previewBodyLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 48, cardW - 40, 86)];
    self.previewBodyLabel.text = @"Настройки и данные будут доступны с этого компьютера при проводном или беспроводном подключении к нему.";
    self.previewBodyLabel.numberOfLines = 4;
    self.previewBodyLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
    self.previewBodyLabel.textColor = [UIColor colorWithRed:0.88 green:0.88 blue:0.92 alpha:0.65];
    [self.previewCard addSubview:self.previewBodyLabel];

    self.previewDividerH = [[UIView alloc] initWithFrame:CGRectMake(0, 162, cardW, 0.5)];
    self.previewDividerH.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.18];
    [self.previewCard addSubview:self.previewDividerH];

    self.previewDividerV = [[UIView alloc] initWithFrame:CGRectMake(cardW / 2.0, 162, 0.5, 56)];
    self.previewDividerV.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.18];
    [self.previewCard addSubview:self.previewDividerV];

    self.previewLeftBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.previewLeftBtn setTitle:@"Не доверять" forState:UIControlStateNormal];
    self.previewLeftBtn.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    [self.previewLeftBtn addTarget:self action:@selector(showLiveTestAlert) forControlEvents:UIControlEventTouchUpInside];
    [self.previewCard addSubview:self.previewLeftBtn];

    self.previewRightBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.previewRightBtn setTitle:@"Доверять" forState:UIControlStateNormal];
    self.previewRightBtn.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    [self.previewRightBtn addTarget:self action:@selector(showLiveTestAlert) forControlEvents:UIControlEventTouchUpInside];
    [self.previewCard addSubview:self.previewRightBtn];

    [header addSubview:self.previewCard];
    self.table.tableHeaderView = header;
}

- (void)updatePreview {
    NSUserDefaults *prefs = [[NSUserDefaults alloc] initWithSuiteName:@"com.shluzow.newnotify"];
    BOOL enabled    = [prefs objectForKey:@"enabled"]        ? [prefs boolForKey:@"enabled"]        : YES;
    BOOL leftAlign  = [prefs objectForKey:@"leftAlignText"]  ? [prefs boolForKey:@"leftAlignText"]  : YES;
    BOOL capsules   = [prefs objectForKey:@"capsuleButtons"] ? [prefs boolForKey:@"capsuleButtons"] : YES;
    BOOL hideSeps   = [prefs objectForKey:@"hideSeparators"] ? [prefs boolForKey:@"hideSeparators"] : YES;
    CGFloat radius  = [prefs objectForKey:@"cornerRadius"]   ? [prefs floatForKey:@"cornerRadius"]  : 32.0;

    CGFloat cardW = self.previewCard.bounds.size.width;
    BOOL active = enabled;

    [UIView animateWithDuration:0.18 animations:^{
        self.previewCard.layer.cornerRadius = active ? radius : 14.0;
        self.previewCard.layer.borderWidth = active ? 1.0 : 0.0;

        NSTextAlignment align = (active && leftAlign) ? NSTextAlignmentLeft : NSTextAlignmentCenter;
        self.previewTitleLabel.textAlignment = align;
        self.previewBodyLabel.textAlignment = align;
        self.previewBodyLabel.textColor = active
            ? [UIColor colorWithRed:0.88 green:0.88 blue:0.92 alpha:0.65]
            : [UIColor whiteColor];

        BOOL showDividers = (!active || !hideSeps);
        self.previewDividerH.hidden = !showDividers;
        self.previewDividerV.hidden = !showDividers;

        if (active && capsules) {
            CGFloat btnW = (cardW - 44.0) / 2.0;
            self.previewLeftBtn.frame = CGRectMake(16, 154, btnW, 46);
            self.previewLeftBtn.layer.cornerRadius = 23.0;
            self.previewLeftBtn.backgroundColor = [UIColor colorWithRed:0.08 green:0.58 blue:1.0 alpha:1.0];
            [self.previewLeftBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];

            self.previewRightBtn.frame = CGRectMake(28 + btnW, 154, btnW, 46);
            self.previewRightBtn.layer.cornerRadius = 23.0;
            self.previewRightBtn.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.15];
            [self.previewRightBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        } else {
            self.previewLeftBtn.frame = CGRectMake(0, 162, cardW / 2.0, 56);
            self.previewLeftBtn.layer.cornerRadius = 0.0;
            self.previewLeftBtn.backgroundColor = [UIColor clearColor];
            [self.previewLeftBtn setTitleColor:[UIColor systemBlueColor] forState:UIControlStateNormal];

            self.previewRightBtn.frame = CGRectMake(cardW / 2.0, 162, cardW / 2.0, 56);
            self.previewRightBtn.layer.cornerRadius = 0.0;
            self.previewRightBtn.backgroundColor = [UIColor clearColor];
            [self.previewRightBtn setTitleColor:[UIColor systemBlueColor] forState:UIControlStateNormal];
        }
    }];
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    [super setPreferenceValue:value specifier:specifier];
    [self updatePreview];
    CFNotificationCenterPostNotification(
        CFNotificationCenterGetDarwinNotifyCenter(),
        CFSTR("com.shluzow.newnotify/ReloadPrefs"),
        NULL,
        NULL,
        YES
    );
}

- (void)showLiveTestAlert {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Доверять этому компьютеру?"
                                                                   message:@"Настройки и данные будут доступны с этого компьютера при проводном или беспроводном подключении к нему."
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Не доверять" style:UIAlertActionStyleDefault handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Доверять" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)respringDevice {
    pid_t pid;
    const char *args[] = {"sbreload", NULL};
    posix_spawn(&pid, "/var/jb/usr/bin/sbreload", NULL, NULL, (char *const *)args, NULL);
}

@end
