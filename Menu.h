#import <UIKit/UIKit.h>

@interface GrockFFMenu : UIWindow
+ (instancetype)shared;
- (void)show;
- (BOOL)isAimbotOn;
- (BOOL)isEspOn;
- (int)getAimPart;
- (float)getFov;
- (void)drawESPBox:(CGRect)rect color:(UIColor *)color;
- (void)drawESPLine:(CGPoint)start end:(CGPoint)end;
- (void)clearESP;
@end
