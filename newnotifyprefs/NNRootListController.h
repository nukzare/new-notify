#import <Preferences/PSListController.h>
#import <UIKit/UIKit.h>

@interface NNRootListController : PSListController
@property (nonatomic, strong) UIView *previewCard;
@property (nonatomic, strong) UILabel *previewTitleLabel;
@property (nonatomic, strong) UILabel *previewBodyLabel;
@property (nonatomic, strong) UIView *previewDividerH;
@property (nonatomic, strong) UIView *previewDividerV;
@property (nonatomic, strong) UIButton *previewLeftBtn;
@property (nonatomic, strong) UIButton *previewRightBtn;
@end
