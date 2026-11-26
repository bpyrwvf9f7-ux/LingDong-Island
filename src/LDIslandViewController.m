#import "LDIslandViewController.h"
#import "LDPrefs.h"

@interface LDIslandViewController ()
@end

@implementation LDIslandViewController {
    UIView *_pill;
    UIImageView *_iconView;
    UILabel *_iconLetter;
    UILabel *_appLabel;
    UILabel *_titleLabel;
    UILabel *_bodyLabel;
    UILabel *_timeLabel;
    UIView *_badgeView;
    UILabel *_badgeLabel;

    LDNotificationItem *_item;
    NSInteger _badge;
    LDIslandState _state;
    CGRect _compactFrame;
    CGRect _expandedFrame;
    NSUInteger _token;
}

#pragma mark - Lifecycle

- (void)viewDidLoad {
    [super viewDidLoad];

    self.view.backgroundColor = [UIColor clearColor];
    self.view.userInteractionEnabled = YES;
    self.view.frame = [UIScreen mainScreen].bounds;

    _pill = [[UIView alloc] initWithFrame:CGRectZero];
    _pill.backgroundColor = [UIColor blackColor];
    _pill.clipsToBounds = YES;
    _pill.userInteractionEnabled = YES;
    _pill.layer.cornerCurve = kCACornerCurveContinuous;
    [self.view addSubview:_pill];

    _iconView = [[UIImageView alloc] initWithFrame:CGRectZero];
    _iconView.contentMode = UIViewContentModeScaleAspectFill;
    _iconView.clipsToBounds = YES;
    _iconView.layer.cornerCurve = kCACornerCurveContinuous;
    [_pill addSubview:_iconView];

    _iconLetter = [[UILabel alloc] initWithFrame:CGRectZero];
    _iconLetter.textAlignment = NSTextAlignmentCenter;
    _iconLetter.textColor = [UIColor whiteColor];
    _iconLetter.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightBold];
    _iconLetter.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.16];
    _iconLetter.clipsToBounds = YES;
    _iconLetter.layer.cornerCurve = kCACornerCurveContinuous;
    [_pill addSubview:_iconLetter];

    _appLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _appLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.55];
    _appLabel.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightSemibold];
    _appLabel.numberOfLines = 1;
    [_pill addSubview:_appLabel];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.textColor = [UIColor whiteColor];
    _titleLabel.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightSemibold];
    _titleLabel.numberOfLines = 1;
    _titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [_pill addSubview:_titleLabel];

    _bodyLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _bodyLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.78];
    _bodyLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightRegular];
    _bodyLabel.numberOfLines = 2;
    _bodyLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [_pill addSubview:_bodyLabel];

    _timeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _timeLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.45];
    _timeLabel.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightMedium];
    _timeLabel.textAlignment = NSTextAlignmentRight;
    [_pill addSubview:_timeLabel];

    _badgeView = [[UIView alloc] initWithFrame:CGRectZero];
    _badgeView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.92];
    _badgeView.layer.cornerCurve = kCACornerCurveContinuous;
    _badgeView.layer.cornerRadius = 8.0;
    _badgeView.alpha = 0.0;
    [_pill addSubview:_badgeView];

    _badgeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _badgeLabel.textColor = [UIColor blackColor];
    _badgeLabel.font = [UIFont systemFontOfSize:9.0 weight:UIFontWeightBold];
    _badgeLabel.textAlignment = NSTextAlignmentCenter;
    [_badgeView addSubview:_badgeLabel];

    UITapGestureRecognizer *tap =
        [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTap:)];
    [_pill addGestureRecognizer:tap];

    UIPanGestureRecognizer *pan =
        [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [_pill addGestureRecognizer:pan];

    self.view.hidden = YES;
}

#pragma mark - Public

- (void)presentItem:(LDNotificationItem *)item badge:(NSInteger)badge {
    _token += 1;
    _item = item;
    _badge = badge;

    [self updateFrames];
    [self updateLabels];

    self.view.hidden = NO;
    _state = LDIslandStateCompact;
    _pill.transform = CGAffineTransformIdentity;
    _pill.frame = _compactFrame;
    _pill.layer.cornerRadius = _compactFrame.size.height / 2.0;
    _pill.alpha = 0.0;

    [self layoutContentForState:LDIslandStateCompact];

    __weak typeof(self) weakSelf = self;
    [UIView animateWithDuration:0.18
                          delay:0.0
                        options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        LDIslandViewController *strongSelf = weakSelf;
        if (strongSelf) strongSelf->_pill.alpha = 1.0;
    } completion:^(BOOL finished) {
        LDIslandViewController *strongSelf = weakSelf;
        if (!strongSelf) return;
        [strongSelf applyState:LDIslandStateExpanded animated:YES];
    }];
}

- (void)collapseAnimated:(BOOL)animated {
    if (self.view.hidden) return;
    [self applyState:LDIslandStateCompact animated:animated];
}

- (void)hideAnimated:(BOOL)animated completion:(void (^)(void))completion {
    if (self.view.hidden) {
        if (completion) completion();
        return;
    }

    NSUInteger token = _token;
    void (^finish)(BOOL) = ^(BOOL finished) {
        /* 淡出期间如果来了新通知，_token 会变化，此时不能把新内容一起隐藏掉。 */
        if (token != _token) {
            if (completion) completion();
            return;
        }
        _pill.transform = CGAffineTransformIdentity;
        _pill.alpha = 1.0;
        _pill.frame = _compactFrame;
        _pill.layer.cornerRadius = _compactFrame.size.height / 2.0;
        self.view.hidden = YES;
        _state = LDIslandStateHidden;
        if (completion) completion();
    };

    if (!animated) {
        finish(YES);
        return;
    }

    [UIView animateWithDuration:0.22
                          delay:0.0
                        options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        self->_pill.alpha = 0.0;
        self->_pill.transform = CGAffineTransformMakeScale(0.88, 0.88);
    } completion:finish];
}

- (void)reloadAppearance {
    if (self.view.hidden) return;
    [self updateFrames];
    [self updateLabels];
    [self applyState:_state animated:NO];
}

#pragma mark - Layout

- (void)updateFrames {
    LDPrefs *prefs = [LDPrefs sharedInstance];
    CGSize screen = [UIScreen mainScreen].bounds.size;
    CGFloat screenWidth = screen.width;

    CGFloat top = 11.0 + prefs.topOffset;
    CGFloat compactWidth = MIN(prefs.compactWidth, screenWidth - 40.0);
    CGFloat compactHeight = prefs.compactHeight;
    _compactFrame = CGRectMake((screenWidth - compactWidth) / 2.0, top, compactWidth, compactHeight);

    CGFloat expandedWidth = MIN(prefs.expandedWidth, screenWidth - 16.0);
    _expandedFrame = CGRectMake((screenWidth - expandedWidth) / 2.0, top,
                                expandedWidth, prefs.expandedHeight);
}

- (void)applyState:(LDIslandState)state animated:(BOOL)animated {
    _state = state;
    [self updateFrames];

    BOOL expanded = (state == LDIslandStateExpanded);
    CGRect target = expanded ? _expandedFrame : _compactFrame;
    CGFloat radius = expanded ? 38.0 : target.size.height / 2.0;

    if (animated) {
        [UIView animateWithDuration:0.46
                              delay:0.0
             usingSpringWithDamping:0.82
              initialSpringVelocity:0.35
                            options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                         animations:^{
            self->_pill.frame = target;
            [self layoutContentForState:state];
        } completion:nil];
        [self animateCornerRadius:radius];
    } else {
        _pill.frame = target;
        _pill.layer.cornerRadius = radius;
        [self layoutContentForState:state];
    }
}

- (void)animateCornerRadius:(CGFloat)radius {
    CGFloat current = _pill.layer.cornerRadius;
    if (fabs(current - radius) < 0.1) {
        _pill.layer.cornerRadius = radius;
        return;
    }

    CABasicAnimation *animation = [CABasicAnimation animationWithKeyPath:@"cornerRadius"];
    animation.fromValue = @(current);
    animation.toValue = @(radius);
    animation.duration = 0.46;
    animation.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [_pill.layer addAnimation:animation forKey:@"ld.cornerRadius"];
    _pill.layer.cornerRadius = radius;
}

- (void)layoutContentForState:(LDIslandState)state {
    LDPrefs *prefs = [LDPrefs sharedInstance];
    CGRect bounds = _pill.bounds;
    CGFloat width = bounds.size.width;
    CGFloat height = bounds.size.height;
    BOOL expanded = (state == LDIslandStateExpanded);

    _badgeView.frame = CGRectMake(width - 24.0, (height - 16.0) / 2.0, 16.0, 16.0);
    _badgeLabel.frame = _badgeView.bounds;

    if (expanded) {
        CGFloat iconSize = 40.0;
        _iconView.frame = CGRectMake(16.0, 16.0, iconSize, iconSize);
        _iconLetter.frame = _iconView.frame;
        _iconView.layer.cornerRadius = 11.0;
        _iconLetter.layer.cornerRadius = 11.0;

        CGFloat textLeft = prefs.showAppIcon ? CGRectGetMaxX(_iconView.frame) + 12.0 : 16.0;
        CGFloat textRight = width - 16.0;
        CGFloat textWidth = MAX(40.0, textRight - textLeft);

        _appLabel.frame = CGRectMake(textLeft, 14.0, MAX(40.0, textWidth - 56.0), 14.0);
        _titleLabel.frame = CGRectMake(textLeft, 29.0, textWidth, 21.0);
        _bodyLabel.frame = CGRectMake(textLeft, 51.0, textWidth, 38.0);
        _timeLabel.frame = CGRectMake(width - 16.0 - 52.0, 14.0, 52.0, 14.0);

        _titleLabel.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightSemibold];
        _appLabel.alpha = 1.0;
        _timeLabel.alpha = 1.0;
        _bodyLabel.alpha = prefs.showContent ? 1.0 : 0.0;
        _badgeView.alpha = 0.0;
    } else {
        CGFloat iconSize = 22.0;
        _iconView.frame = CGRectMake(10.0, (height - iconSize) / 2.0, iconSize, iconSize);
        _iconLetter.frame = _iconView.frame;
        _iconView.layer.cornerRadius = 6.0;
        _iconLetter.layer.cornerRadius = 6.0;

        CGFloat textLeft = prefs.showAppIcon ? (10.0 + iconSize + 8.0) : 12.0;
        CGFloat textRight = width - 12.0 - (_badge > 1 ? 20.0 : 0.0);
        _titleLabel.frame = CGRectMake(textLeft, 0.0, MAX(20.0, textRight - textLeft), height);

        _titleLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightSemibold];
        _appLabel.alpha = 0.0;
        _timeLabel.alpha = 0.0;
        _bodyLabel.alpha = 0.0;
        _badgeView.alpha = (_badge > 1) ? 1.0 : 0.0;
    }

    _iconView.alpha = (prefs.showAppIcon && _item.icon) ? 1.0 : 0.0;
    _iconLetter.alpha = (prefs.showAppIcon && !_item.icon) ? 1.0 : 0.0;
}

- (void)updateLabels {
    LDPrefs *prefs = [LDPrefs sharedInstance];
    NSString *appName = _item.appName.length > 0 ? _item.appName : @"通知";
    NSString *title = _item.title.length > 0 ? _item.title : appName;

    _appLabel.text = appName.uppercaseString;
    _titleLabel.text = title;

    if (prefs.showContent && _item.message.length > 0) {
        _bodyLabel.text = _item.message;
    } else if (prefs.showContent && _item.subtitle.length > 0) {
        _bodyLabel.text = _item.subtitle;
    } else {
        _bodyLabel.text = nil;
    }

    static NSDateFormatter *formatter = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        formatter = [[NSDateFormatter alloc] init];
        formatter.dateFormat = @"HH:mm";
    });
    _timeLabel.text = [formatter stringFromDate:(_item.date ?: [NSDate date])];

    if (_item.icon) {
        _iconView.image = _item.icon;
    } else {
        _iconView.image = nil;
        _iconLetter.text = appName.length > 0 ? [appName substringToIndex:1] : @"通";
    }

    if (_badge > 1) {
        _badgeLabel.text = [NSString stringWithFormat:@"+%ld", (long)(_badge - 1)];
    } else {
        _badgeLabel.text = @"";
    }
}

#pragma mark - Gestures

- (void)handleTap:(UITapGestureRecognizer *)recognizer {
    if (self.view.hidden) return;

    if (_state == LDIslandStateExpanded) {
        if (self.onOpen) self.onOpen(_item);
    } else {
        if (self.onExpand) self.onExpand();
        [self applyState:LDIslandStateExpanded animated:YES];
    }
}

- (void)handlePan:(UIPanGestureRecognizer *)recognizer {
    if (self.view.hidden) return;

    CGPoint translation = [recognizer translationInView:self.view];

    if (recognizer.state == UIGestureRecognizerStateChanged) {
        CGFloat offset = MAX(0.0, translation.y);
        _pill.transform = CGAffineTransformMakeTranslation(0.0, offset * 0.45);
        _pill.alpha = MAX(0.35, 1.0 - offset / 260.0);
    } else if (recognizer.state == UIGestureRecognizerStateEnded ||
               recognizer.state == UIGestureRecognizerStateCancelled) {
        if (translation.y > 36.0) {
            __weak typeof(self) weakSelf = self;
            [self hideAnimated:YES completion:^{
                LDIslandViewController *strongSelf = weakSelf;
                if (strongSelf && strongSelf.onDismiss) strongSelf.onDismiss();
            }];
        } else {
            [UIView animateWithDuration:0.30
                                  delay:0.0
                 usingSpringWithDamping:0.80
                  initialSpringVelocity:0.40
                                options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                             animations:^{
                self->_pill.transform = CGAffineTransformIdentity;
                self->_pill.alpha = 1.0;
            } completion:nil];
        }
    }
}

@end
