#include "MiniApple.h"

@interface IIQAppDelegate : NSObject {
    NSWindow *_window;
}
- (void)applicationDidFinishLaunching:(id)notification;
- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(id)sender;
- (void)openExtensionsSettings:(id)sender;
- (void)quitApp:(id)sender;
@end

@implementation IIQAppDelegate

- (void)applicationDidFinishLaunching:(id)notification {
    (void)notification;
    CGRect rect = CGRectMake(0, 0, 460, 210);
    // NSWindowStyleMaskTitled (1) | Closable (2) | Miniaturizable (4) = 7
    // NSBackingStoreBuffered = 2
    _window = [[NSWindow alloc] initWithContentRect:rect styleMask:7 backing:2 defer:NO];
    [_window setTitle:[NSString stringWithUTF8String:"IIQQuickLook"]];
    [_window center];

    NSView *content = [[NSView alloc] initWithFrame:rect];

    NSTextField *title = [NSTextField labelWithString:
        [NSString stringWithUTF8String:"Phase One IIQ Quick Look 扩展已就绪"]];
    [title setFont:[NSFont boldSystemFontOfSize:16.0]];
    [title setFrame:CGRectMake(24, 156, 412, 24)];
    [content addSubview:title];

    NSTextField *info = [NSTextField wrappingLabelWithString:
        [NSString stringWithUTF8String:
            "本应用为 macOS 访达（Finder）提供 .IIQ 文件缩略图与空格键预览扩展，\n"
            "仅只读解析内嵌预览图，绝不修改或删除任何照片文件。\n\n"
            "如需手动确认扩展开关，请前往：\n"
            "系统设置 → 通用 → 登录项与扩展 → 快速查看（Quick Look）"]];
    [info setFont:[NSFont systemFontOfSize:13.0]];
    [info setFrame:CGRectMake(24, 64, 412, 84)];
    [content addSubview:info];

    NSButton *openBtn = [NSButton buttonWithTitle:[NSString stringWithUTF8String:"打开系统扩展设置"]
                                           target:self
                                           action:@selector(openExtensionsSettings:)];
    [openBtn setFrame:CGRectMake(24, 18, 170, 32)];
    [content addSubview:openBtn];

    NSButton *quitBtn = [NSButton buttonWithTitle:[NSString stringWithUTF8String:"关闭窗口"]
                                           target:self
                                           action:@selector(quitApp:)];
    [quitBtn setFrame:CGRectMake(336, 18, 100, 32)];
    [quitBtn setKeyEquivalent:[NSString stringWithUTF8String:"\r"]];
    [content addSubview:quitBtn];

    [_window setContentView:content];
    [_window makeKeyAndOrderFront:nil];
    [[NSApplication sharedApplication] activateIgnoringOtherApps:YES];
}

- (void)openExtensionsSettings:(id)sender {
    (void)sender;
    NSURL *url = [NSURL URLWithString:[NSString stringWithUTF8String:"x-apple.systempreferences:com.apple.ExtensionsPreferences"]];
    [[NSWorkspace sharedWorkspace] openURL:url];
}

- (void)quitApp:(id)sender {
    (void)sender;
    [[NSApplication sharedApplication] terminate:nil];
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(id)sender {
    (void)sender;
    return YES;
}

@end

int main(int argc, const char *argv[]) {
    (void)argc;
    (void)argv;
    @autoreleasepool {
        NSApplication *app = [NSApplication sharedApplication];
        IIQAppDelegate *delegate = [[IIQAppDelegate alloc] init];
        [app setDelegate:delegate];
        [app setActivationPolicy:0]; // NSApplicationActivationPolicyRegular
        [app run];
    }
    return 0;
}
