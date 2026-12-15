#import "Menu.h"

static GrockFFMenu *g_menu = nil;

@interface GrockFFMenu ()
@property (nonatomic, strong) UIView *espOverlay;
@property (nonatomic, strong) NSMutableArray<CAShapeLayer*> *espLayers;
@end

@implementation GrockFFMenu {
    UISwitch *_aimSwitch;
    UISwitch *_espSwitch;
    UISegmentedControl *_aimPartControl;
    UISlider *_fovSlider;
}

+ (instancetype)shared {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        g_menu = [[GrockFFMenu alloc] initWithFrame:[UIScreen mainScreen].bounds];
    });
    return g_menu;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.windowLevel = UIWindowLevelAlert + 100;
    self.backgroundColor = [UIColor clearColor];
    self.rootViewController = [UIViewController new];
    self.rootViewController.view.backgroundColor = [UIColor clearColor];

    _espOverlay = [[UIView alloc] initWithFrame:frame];
    _espOverlay.backgroundColor = [UIColor clearColor];
    _espOverlay.userInteractionEnabled = NO;
    [self.rootViewController.view addSubview:_espOverlay];
    _espLayers = [NSMutableArray array];

    UIView *panel = [[UIView alloc] initWithFrame:CGRectMake(20, 100, 280, 300)];
    panel.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.85];
    panel.layer.cornerRadius = 12;
    panel.layer.borderColor = [UIColor cyanColor].CGColor;
    panel.layer.borderWidth = 1.5;
    [self.rootViewController.view addSubview:panel];

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(0, 10, 280, 30)];
    title.text = @"GROCK FF MENU";
    title.textColor = [UIColor cyanColor];
    title.textAlignment = NSTextAlignmentCenter;
    title.font = [UIFont boldSystemFontOfSize:18];
    [panel addSubview:title];

    UILabel *aimLbl = [[UILabel alloc] initWithFrame:CGRectMake(20, 55, 100, 30)];
    aimLbl.text = @"Aimbot";
    aimLbl.textColor = [UIColor whiteColor];
    [panel addSubview:aimLbl];
    _aimSwitch = [[UISwitch alloc] initWithFrame:CGRectMake(200, 55, 51, 31)];
    _aimSwitch.onTintColor = [UIColor cyanColor];
    [panel addSubview:_aimSwitch];

    UILabel *espLbl = [[UILabel alloc] initWithFrame:CGRectMake(20, 105, 100, 30)];
    espLbl.text = @"ESP";
    espLbl.textColor = [UIColor whiteColor];
    [panel addSubview:espLbl];
    _espSwitch = [[UISwitch alloc] initWithFrame:CGRectMake(200, 105, 51, 31)];
    _espSwitch.onTintColor = [UIColor cyanColor];
    [panel addSubview:_espSwitch];

    UILabel *partLbl = [[UILabel alloc] initWithFrame:CGRectMake(20, 150, 100, 30)];
    partLbl.text = @"Aim Part";
    partLbl.textColor = [UIColor whiteColor];
    [panel addSubview:partLbl];
    _aimPartControl = [[UISegmentedControl alloc] initWithItems:@[@"Head", @"Neck", @"Body"]];
    _aimPartControl.frame = CGRectMake(120, 150, 140, 32);
    _aimPartControl.selectedSegmentIndex = 0;
    _aimPartControl.selectedSegmentTintColor = [UIColor cyanColor];
    [panel addSubview:_aimPartControl];

    UILabel *fovLbl = [[UILabel alloc] initWithFrame:CGRectMake(20, 200, 100, 30)];
    fovLbl.text = @"FOV";
    fovLbl.textColor = [UIColor whiteColor];
    [panel addSubview:fovLbl];
    _fovSlider = [[UISlider alloc] initWithFrame:CGRectMake(120, 200, 140, 30)];
    _fovSlider.minimumValue = 50;
    _fovSlider.maximumValue = 600;
    _fovSlider.value = 150;
    _fovSlider.minimumTrackTintColor = [UIColor cyanColor];
    [panel addSubview:_fovSlider];

    return self;
}

- (void)show {
    self.hidden = NO;
    [self makeKeyAndVisible];
}

- (BOOL)isAimbotOn { return _aimSwitch.isOn; }
- (BOOL)isEspOn { return _espSwitch.isOn; }
- (int)getAimPart { return (int)_aimPartControl.selectedSegmentIndex; }
- (float)getFov { return _fovSlider.value; }

- (void)drawESPBox:(CGRect)rect color:(UIColor *)color {
    dispatch_async(dispatch_get_main_queue(), ^{
        CAShapeLayer *layer = [CAShapeLayer layer];
        layer.path = [UIBezierPath bezierPathWithRect:rect].CGPath;
        layer.strokeColor = color.CGColor;
        layer.fillColor = [UIColor clearColor].CGColor;
        layer.lineWidth = 1.5;
        [_espOverlay.layer addSublayer:layer];
        [_espLayers addObject:layer];
    });
}

- (void)drawESPLine:(CGPoint)start end:(CGPoint)end {
    dispatch_async(dispatch_get_main_queue(), ^{
        CAShapeLayer *layer = [CAShapeLayer layer];
        UIBezierPath *path = [UIBezierPath bezierPath];
        [path moveToPoint:start];
        [path addLineToPoint:end];
        layer.path = path.CGPath;
        layer.strokeColor = [UIColor yellowColor].CGColor;
        layer.lineWidth = 1.0;
        [_espOverlay.layer addSublayer:layer];
        [_espLayers addObject:layer];
    });
}

- (void)clearESP {
    dispatch_async(dispatch_get_main_queue(), ^{
        for (CAShapeLayer *l in _espLayers) [l removeFromSuperlayer];
        [_espLayers removeAllObjects];
    });
}
@end
