#include "MiniApple.h"
#include <stdlib.h>
#include <string.h>
#include <spawn.h>
#include <sys/wait.h>
#include <unistd.h>

extern char **environ;

static int run_argv(const char *const argv[]) {
    pid_t pid = 0;
    int rc = posix_spawn(&pid, argv[0], NULL, NULL, (char *const *)argv, environ);
    if (rc != 0) return -1;
    int status = 0;
    if (waitpid(pid, &status, 0) < 0) return -1;
    return WIFEXITED(status) ? WEXITSTATUS(status) : -1;
}

@interface IIQAppDelegate : NSObject {
    NSWindow *_window;
    NSTextField *_statusLabel;
}
- (void)applicationDidFinishLaunching:(id)notification;
- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(id)sender;
- (void)installAndEnable:(id)sender;
- (void)relaunchFinder:(id)sender;
- (void)openExtensionsSettings:(id)sender;
- (void)uninstallApp:(id)sender;
@end

@implementation IIQAppDelegate

- (void)applicationDidFinishLaunching:(id)notification {
    (void)notification;
    CGRect rect = CGRectMake(0, 0, 480, 260);
    // NSWindowStyleMaskTitled (1) | Closable (2) | Miniaturizable (4) = 7
    // NSBackingStoreBuffered = 2
    _window = [[NSWindow alloc] initWithContentRect:rect styleMask:7 backing:2 defer:NO];
    [_window setTitle:[NSString stringWithUTF8String:"IIQQuickLook v1.0.1"]];
    [_window center];

    NSView *content = [[NSView alloc] initWithFrame:rect];

    NSTextField *title = [NSTextField labelWithString:
        [NSString stringWithUTF8String:"IIQQuickLook — Phase One .IIQ Patch for macOS"]];
    [title setFont:[NSFont boldSystemFontOfSize:15.0]];
    [title setFrame:CGRectMake(24, 212, 432, 24)];
    [content addSubview:title];

    NSTextField *info = [NSTextField wrappingLabelWithString:
        [NSString stringWithUTF8String:
            "Native Finder thumbnails & 5MP Spacebar Quick Look for all Phase One .IIQ files.\n"
            "Strictly read-only. Never modifies photos or slows down JPG/PNG previews.\n\n"
            "Click \"Install & Enable\" below to copy to /Applications and activate both extensions."]];
    [info setFont:[NSFont systemFontOfSize:12.5]];
    [info setFrame:CGRectMake(24, 126, 432, 78)];
    [content addSubview:info];

    _statusLabel = [NSTextField wrappingLabelWithString:
        [NSString stringWithUTF8String:"Status: Ready."]];
    [_statusLabel setFont:[NSFont systemFontOfSize:12.0]];
    [_statusLabel setFrame:CGRectMake(24, 72, 432, 44)];
    [content addSubview:_statusLabel];

    NSButton *installBtn = [NSButton buttonWithTitle:[NSString stringWithUTF8String:"Install & Enable"]
                                              target:self
                                              action:@selector(installAndEnable:)];
    [installBtn setFrame:CGRectMake(24, 22, 130, 32)];
    [installBtn setKeyEquivalent:[NSString stringWithUTF8String:"\r"]];
    [content addSubview:installBtn];

    NSButton *finderBtn = [NSButton buttonWithTitle:[NSString stringWithUTF8String:"Relaunch Finder"]
                                             target:self
                                             action:@selector(relaunchFinder:)];
    [finderBtn setFrame:CGRectMake(162, 22, 126, 32)];
    [content addSubview:finderBtn];

    NSButton *settingsBtn = [NSButton buttonWithTitle:[NSString stringWithUTF8String:"Settings"]
                                               target:self
                                               action:@selector(openExtensionsSettings:)];
    [settingsBtn setFrame:CGRectMake(296, 22, 76, 32)];
    [content addSubview:settingsBtn];

    NSButton *uninstallBtn = [NSButton buttonWithTitle:[NSString stringWithUTF8String:"Uninstall"]
                                                target:self
                                                action:@selector(uninstallApp:)];
    [uninstallBtn setFrame:CGRectMake(380, 22, 76, 32)];
    [content addSubview:uninstallBtn];

    [_window setContentView:content];
    [_window makeKeyAndOrderFront:nil];
    [[NSApplication sharedApplication] activateIgnoringOtherApps:YES];
}

- (void)installAndEnable:(id)sender {
    (void)sender;
    const char *dest = "/Applications/IIQQuickLook.app";
    NSString *bundlePath = [[NSBundle mainBundle] bundlePath];
    const char *src = bundlePath ? [bundlePath UTF8String] : NULL;
    if (!src) {
        [_statusLabel setStringValue:[NSString stringWithUTF8String:"Error: Could not locate app bundle path."]];
        return;
    }

    if (strcmp(src, dest) != 0) {
        const char *rm_args[] = { "/bin/rm", "-rf", dest, NULL };
        run_argv(rm_args);
        const char *cp_args[] = { "/bin/cp", "-R", src, dest, NULL };
        if (run_argv(cp_args) != 0) {
            [_statusLabel setStringValue:[NSString stringWithUTF8String:"Failed to copy to /Applications. Please move IIQQuickLook.app there manually."]];
            return;
        }
    }

    const char *xattr_args[] = { "/usr/bin/xattr", "-rd", "com.apple.quarantine", dest, NULL };
    run_argv(xattr_args);

    const char *lsreg_args[] = {
        "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister",
        "-f", dest, NULL
    };
    run_argv(lsreg_args);

    const char *add1[] = { "/usr/bin/pluginkit", "-a", "/Applications/IIQQuickLook.app/Contents/PlugIns/IIQThumbnailExtension.appex", NULL };
    const char *add2[] = { "/usr/bin/pluginkit", "-a", "/Applications/IIQQuickLook.app/Contents/PlugIns/IIQPreviewExtension.appex", NULL };
    const char *use1[] = { "/usr/bin/pluginkit", "-e", "use", "-i", "com.local.IIQQuickLook.ThumbnailExtension", NULL };
    const char *use2[] = { "/usr/bin/pluginkit", "-e", "use", "-i", "com.local.IIQQuickLook.PreviewExtension", NULL };
    run_argv(add1);
    run_argv(add2);
    int r1 = run_argv(use1);
    int r2 = run_argv(use2);

    const char *k1[] = { "/usr/bin/killall", "-9", "IIQThumbnailExtension", NULL };
    const char *k2[] = { "/usr/bin/killall", "-9", "IIQPreviewExtension", NULL };
    const char *k3[] = { "/usr/bin/killall", "-9", "com.apple.quicklook.ThumbnailsAgent", NULL };
    const char *k4[] = { "/usr/bin/killall", "-9", "QuickLookUIService", NULL };
    run_argv(k1);
    run_argv(k2);
    run_argv(k3);
    run_argv(k4);

    if (r1 == 0 && r2 == 0) {
        [_statusLabel setStringValue:[NSString stringWithUTF8String:
            "Installed & enabled! Open any .IIQ folder in Finder (click \"Relaunch Finder\" if old blank icons remain)."]];
    } else {
        [_statusLabel setStringValue:[NSString stringWithUTF8String:
            "Copied to /Applications. Please verify toggles in Settings -> Login Items & Extensions -> Quick Look."]];
    }
}

- (void)relaunchFinder:(id)sender {
    (void)sender;
    const char *kf[] = { "/usr/bin/killall", "Finder", NULL };
    run_argv(kf);
    [_statusLabel setStringValue:[NSString stringWithUTF8String:"Finder relaunched. Your .IIQ thumbnails should now refresh."]];
}

- (void)openExtensionsSettings:(id)sender {
    (void)sender;
    NSURL *url = [NSURL URLWithString:[NSString stringWithUTF8String:"x-apple.systempreferences:com.apple.ExtensionsPreferences"]];
    [[NSWorkspace sharedWorkspace] openURL:url];
}

- (void)uninstallApp:(id)sender {
    (void)sender;
    const char *rem1[] = { "/usr/bin/pluginkit", "-r", "/Applications/IIQQuickLook.app/Contents/PlugIns/IIQThumbnailExtension.appex", NULL };
    const char *rem2[] = { "/usr/bin/pluginkit", "-r", "/Applications/IIQQuickLook.app/Contents/PlugIns/IIQPreviewExtension.appex", NULL };
    run_argv(rem1);
    run_argv(rem2);
    const char *rm_args[] = { "/bin/rm", "-rf", "/Applications/IIQQuickLook.app", NULL };
    run_argv(rm_args);
    const char *k1[] = { "/usr/bin/killall", "-9", "IIQThumbnailExtension", NULL };
    const char *k2[] = { "/usr/bin/killall", "-9", "IIQPreviewExtension", NULL };
    const char *k3[] = { "/usr/bin/killall", "-9", "com.apple.quicklook.ThumbnailsAgent", NULL };
    const char *k4[] = { "/usr/bin/killall", "-9", "QuickLookUIService", NULL };
    run_argv(k1);
    run_argv(k2);
    run_argv(k3);
    run_argv(k4);
    [_statusLabel setStringValue:[NSString stringWithUTF8String:"Uninstalled /Applications/IIQQuickLook.app and unregistered extensions."]];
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
        [app setActivationPolicy:0];
        [app run];
    }
    return 0;
}
