#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <vector>

// ============================================================================
// TRBAOShareMap.mm — Xcode / GitHub Actions iOS Dylib
// - Thêm nút/bật tắt "Share Map" liên kết với web TRBAO · Share Map
// - Sinh mã 6 ký tự ngẫu nhiên cho từng người dùng
// - Hiện link web + nút Copy mã + Mở trình duyệt
// - Gửi dữ liệu tọa độ lên POST /api/sessions/<code>/update
// ============================================================================

static NSString *const kShareMapBaseURL = @"https://map.trbao.com"; // Đổi thành URL server của sếp

struct HeroCoord {
    float x; // Chuẩn hóa 0.0 -> 1.0
    float y; // Chuẩn hóa 0.0 -> 1.0
    int team; // 1 = Xanh, 2 = Đỏ
    const char *name;
};

@interface TRBAOShareMapManager : NSObject
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, copy) NSString *sessionCode;
@property (nonatomic, strong) NSTimer *syncTimer;
@property (nonatomic, strong) UIButton *floatingBtn;
+ (instancetype)shared;
- (void)installUI;
- (void)toggleShareMap;
@end

@implementation TRBAOShareMapManager

+ (instancetype)shared {
    static TRBAOShareMapManager *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[TRBAOShareMapManager alloc] init];
    });
    return instance;
}

- (NSString *)generateRandomCode {
    static NSString *const charset = @"ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
    NSMutableString *code = [NSMutableString stringWithCapacity:6];
    for (int i = 0; i < 6; i++) {
        uint32_t idx = arc4random_uniform((uint32_t)charset.length);
        [code appendFormat:@"%C", [charset characterAtIndex:idx]];
    }
    return code;
}

- (UIWindow *)activeKeyWindow {
    if (@available(iOS 13.0, *)) {
        for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
            if ([scene isKindOfClass:[UIWindowScene class]]) {
                UIWindowScene *ws = (UIWindowScene *)scene;
                for (UIWindow *w in ws.windows) {
                    if (w.isKeyWindow) return w;
                }
                if (ws.windows.firstObject) return ws.windows.firstObject;
            }
        }
    }
    return [UIApplication sharedApplication].keyWindow;
}

- (void)installUI {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *win = [self activeKeyWindow];
        if (!win || self.floatingBtn) return;

        UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
        btn.frame = CGRectMake(20, 90, 128, 34);
        btn.backgroundColor = [UIColor colorWithRed:0.08 green:0.09 blue:0.11 alpha:0.9];
        btn.layer.cornerRadius = 8;
        btn.layer.borderWidth = 1;
        btn.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.15].CGColor;
        [btn setTitle:@"Share Map: OFF" forState:UIControlStateNormal];
        [btn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        btn.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        [btn addTarget:self action:@selector(toggleShareMap) forControlEvents:UIControlEventTouchUpInside];

        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleDrag:)];
        [btn addGestureRecognizer:pan];

        [win addSubview:btn];
        self.floatingBtn = btn;
    });
}

- (void)handleDrag:(UIPanGestureRecognizer *)pan {
    UIView *v = pan.view;
    CGPoint delta = [pan translationInView:v.superview];
    v.center = CGPointMake(v.center.x + delta.x, v.center.y + delta.y);
    [pan setTranslation:CGPointZero inView:v.superview];
}

- (void)toggleShareMap {
    self.enabled = !self.enabled;
    if (self.enabled) {
        self.sessionCode = [self generateRandomCode];
        [self.floatingBtn setTitle:[NSString stringWithFormat:@"Map: %@", self.sessionCode] forState:UIControlStateNormal];
        [self showCodeAlert];
        [self startSyncLoop];
    } else {
        [self.floatingBtn setTitle:@"Share Map: OFF" forState:UIControlStateNormal];
        [self.syncTimer invalidate];
        self.syncTimer = nil;
    }
}

- (void)showCodeAlert {
    UIWindow *win = [self activeKeyWindow];
    UIViewController *vc = win.rootViewController;
    while (vc.presentedViewController) vc = vc.presentedViewController;
    if (!vc) return;

    NSString *msg = [NSString stringWithFormat:@"Mã trận của bạn: %@\nWeb: %@\n\nNhấn Mở Web rồi dán mã để xem bản đồ trực tiếp.", self.sessionCode, kShareMapBaseURL];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"TRBAO · Share Map"
                                                                   message:msg
                                                            preferredStyle:UIAlertControllerStyleAlert];

    [alert addAction:[UIAlertAction actionWithTitle:@"Copy mã" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        [UIPasteboard generalPasteboard].string = self.sessionCode;
    }]];

    [alert addAction:[UIAlertAction actionWithTitle:@"Mở Web" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        [UIPasteboard generalPasteboard].string = self.sessionCode;
        NSURL *url = [NSURL URLWithString:kShareMapBaseURL];
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
    }]];

    [alert addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleCancel handler:nil]];
    [vc presentViewController:alert animated:YES completion:nil];
}

// TODO: Gắn offset il2cpp của UnityFramework theo từng phiên bản game tại đây
- (std::vector<HeroCoord>)collectHeroCoordinates {
    std::vector<HeroCoord> list;
    // Ví dụ dữ liệu mẫu khi test kết nối với server:
    // list.push_back({0.25f, 0.30f, 1, "Ally"});
    // list.push_back({0.75f, 0.70f, 2, "Enemy"});
    return list;
}

- (void)startSyncLoop {
    [self.syncTimer invalidate];
    self.syncTimer = [NSTimer scheduledTimerWithTimeInterval:0.5 repeats:YES block:^(NSTimer * _Nonnull timer) {
        if (!self.enabled || self.sessionCode.length != 6) return;
        std::vector<HeroCoord> coords = [self collectHeroCoordinates];

        NSMutableArray *heroes = [NSMutableArray arrayWithCapacity:coords.size()];
        for (const auto &c : coords) {
            [heroes addObject:@{
                @"x": @(c.x),
                @"y": @(c.y),
                @"team": @(c.team),
                @"name": c.name ? [NSString stringWithUTF8String:c.name] : @""
            }];
        }

        NSString *endpoint = [NSString stringWithFormat:@"%@/api/sessions/%@/update", kShareMapBaseURL, self.sessionCode];
        NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:endpoint]];
        req.HTTPMethod = @"POST";
        [req setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
        req.HTTPBody = [NSJSONSerialization dataWithJSONObject:@{@"heroes": heroes} options:0 error:nil];

        [[[NSURLSession sharedSession] dataTaskWithRequest:req] resume];
    }];
}

@end

__attribute__((constructor))
static void TRBAOShareMapInit(void) {
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidFinishLaunchingNotification
                                                      object:nil
                                                       queue:[NSOperationQueue mainQueue]
                                                  usingBlock:^(NSNotification * _Nonnull note) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(4.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [[TRBAOShareMapManager shared] installUI];
        });
    }];
}
