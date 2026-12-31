#!/bin/bash
set -e

ROOT=$(pwd)
mkdir -p layout/Library/PreferenceLoader/Preferences
mkdir -p preference/Resources
mkdir -p vendor/minizip
mkdir -p debian
mkdir -p tools

# ---------- Makefile ----------
cat > Makefile <<'MK'
export THEOS_PACKAGE_SCHEME = rootless
ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:15.0

include $(THEOS)/makefiles/common.mk
SUBPROJECTS += preference
include $(THEOS_MAKE_PATH)/aggregate.mk
MK

# ---------- control ----------
cat > control <<'CT'
Package: com.ahao.wxkb.skin
Name: 键盘换皮术
Version: 1.0.9
Architecture: iphoneos-arm64
Description: 一键导入微信输入法皮肤，含简介、功能描述、预览与备份恢复。
Maintainer: 阿豪
Author: 阿豪
Section: Tweaks
Depends: firmware (>= 15.0), mobilesubstrate, preferenceloader, ldid
CT

# ---------- PreferenceLoader plist ----------
cat > layout/Library/PreferenceLoader/Preferences/com.ahao.wxkb.skin.plist <<'PL'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
 "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>entry</key>
    <dict>
        <key>cell</key><string>PSLinkCell</string>
        <key>label</key><string>键盘换皮术</string>
        <key>bundle</key><string>WXKBSkinPrefs</string>
        <key>icon</key><string>icon.png</string>
        <key>detail</key><string>WXKBSkinRootController</string>
    </dict>
</dict>
</plist>
PL

# ---------- preference/Makefile ----------
cat > preference/Makefile <<'MK'
ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:15.0
include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = WXKBSkinPrefs
WXKBSkinPrefs_FILES = WXKBSkinRootController.m \
                      WXKBSkinManager.m \
                      WXKBSkinZip.m \
                      ../vendor/minizip/ioapi.c \
                      ../vendor/minizip/unzip.c
WXKBSkinPrefs_FRAMEWORKS = UIKit Foundation UniformTypeIdentifiers
WXKBSkinPrefs_PRIVATE_FRAMEWORKS = Preferences
WXKBSkinPrefs_CFLAGS = -fobjc-arc -I../vendor/minizip
WXKBSkinPrefs_LDFLAGS = -lz
WXKBSkinPrefs_INSTALL_PATH = /Library/PreferenceBundles

include $(THEOS_MAKE_PATH)/bundle.mk
MK

# ---------- Root.plist ----------
cat > preference/Root.plist <<'PL'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
 "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>items</key>
  <array>
    <dict><key>cell</key><string>PSGroupCell</string><key>label</key><string>插件信息</string></dict>
    <dict><key>cell</key><string>PSButtonCell</string><key>label</key><string>简介</string><key>action</key><string>showIntro</string></dict>
    <dict><key>cell</key><string>PSButtonCell</string><key>label</key><string>功能描述</string><key>action</key><string>showFeatures</string></dict>
    <dict><key>cell</key><string>PSGroupCell</string><key>label</key><string>键盘换皮术 v1.0.9 · 阿豪</string></dict>
    <dict>
      <key>cell</key><string>PSSwitchCell</string>
      <key>label</key><string>启用皮肤</string>
      <key>defaults</key><string>com.ahao.wxkb.skin</string>
      <key>key</key><string>enabled</string>
      <key>default</key><true/>
      <key>action</key><string>toggleEnabled:</string>
    </dict>
    <dict><key>cell</key><string>PSGroupCell</string><key>label</key><string>导入皮肤</string></dict>
    <dict><key>cell</key><string>PSButtonCell</string><key>label</key><string>导入微信输入法皮肤…</string><key>action</key><string>importSkin</string></dict>
    <dict>
      <key>cell</key><string>PSButtonCell</string>
      <key>label</key><string>当前导入皮肤</string>
      <key>action</key><string>showCurrentSkin</string>
      <key>get</key><string>currentSkinName:</string>
      <key>defaults</key><string>com.ahao.wxkb.skin</string>
      <key>key</key><string>currentSkinName</string>
      <key>default</key><string>未导入</string>
    </dict>
    <dict><key>cell</key><string>PSButtonCell</string><key>label</key><string>清除导入皮肤</string><key>action</key><string>clearSkin</string></dict>
    <dict><key>cell</key><string>PSGroupCell</string><key>label</key><string>预览</string></dict>
    <dict><key>cell</key><string>PSButtonCell</string><key>label</key><string>显示键盘配色预览</string><key>action</key><string>showPreview</string></dict>
  </array>
</dict>
</plist>
PL

# ---------- WXKBSkinRootController.h ----------
cat > preference/WXKBSkinRootController.h <<'OC'
#import <Preferences/Preferences.h>
@interface WXKBSkinRootController : PSListController
@end
OC

# ---------- WXKBSkinRootController.m ----------
cat > preference/WXKBSkinRootController.m <<'OC'
#import "WXKBSkinRootController.h"
#import "WXKBSkinManager.h"
#import <UIKit/UIKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

@interface WXKBSkinRootController () <UIDocumentPickerDelegate>
@end

@implementation WXKBSkinRootController
- (void)viewDidLoad { [super viewDidLoad]; self.title = @"键盘换皮术"; }
- (void)showAlert:(NSString *)title message:(NSString *)msg {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:msg preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)showIntro { [self showAlert:@"简介" message:@"键盘换皮术 v1.0.9\n作者：阿豪\n\n一键导入微信输入法皮肤包（zip），自动替换原生皮肤资源。适配 iOS 15-16 Dopamine rootless。\n\n不注入系统进程，操作前自动备份。"]; }
- (void)showFeatures { [self showAlert:@"功能描述" message:@"1. 一键导入微信输入法皮肤 zip\n2. 自动识别 t9_pinyin.ini / t26_pinyin.ini / style.ini\n3. 写入前备份，可一键恢复\n4. 写入后伪签并刷新键盘扩展\n5. 内置九宫格配色预览"]; }
- (void)toggleEnabled:(PSSpecifier *)specifier {
    BOOL enabled = [[specifier propertyForKey:@"value"] boolValue];
    [[WXKBSkinManager shared] applyEnabledState:enabled];
}
- (id)currentSkinName:(PSSpecifier *)specifier { return [[WXKBSkinManager shared] currentSkinName]; }
- (void)showCurrentSkin {
    NSString *name = [[WXKBSkinManager shared] currentSkinName];
    NSString *path = [[WXKBSkinManager shared] wxkbPluginPath] ?: @"未检测到微信输入法";
    [self showAlert:@"当前导入皮肤" message:[NSString stringWithFormat:@"皮肤：%@\n路径：%@", name, path]];
}
- (void)importSkin {
    if (![[WXKBSkinManager shared] isWXKBInstalled]) {
        [self showAlert:@"无法导入" message:@"未检测到微信输入法，请先安装并启用键盘。"];
        return;
    }
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[[UTType typeWithIdentifier:@"public.zip-archive"]]];
    picker.delegate = self;
    picker.allowsMultipleSelection = NO;
    [self presentViewController:picker animated:YES completion:nil];
}
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject; if (!url) return;
    BOOL access = [url startAccessingSecurityScopedResource];
    NSURL *tmp = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:url.lastPathComponent]];
    [[NSFileManager defaultManager] removeItemAtURL:tmp error:nil];
    [[NSFileManager defaultManager] copyItemAtURL:url toURL:tmp error:nil];
    if (access) [url stopAccessingSecurityScopedResource];
    NSError *err = nil;
    BOOL ok = [[WXKBSkinManager shared] importZipAtPath:tmp.path error:&err];
    [self showAlert:ok ? @"导入成功" : @"导入失败" message:ok ? @"皮肤已替换，请重新打开键盘查看效果。" : (err.localizedDescription ?: @"未知错误")];
    [self reloadSpecifiers];
}
- (void)clearSkin {
    [[WXKBSkinManager shared] restoreOriginal];
    [self showAlert:@"已恢复" message:@"已恢复微信输入法原皮肤。"];
    [self reloadSpecifiers];
}
- (void)showPreview {
    NSDictionary *colors = [[WXKBSkinManager shared] previewColorsFromImportedSkin];
    if (colors.count == 0) { [self showAlert:@"暂无预览" message:@"请先导入皮肤，且包内需含 t9_pinyin.ini。"]; return; }
    UIViewController *vc = [UIViewController new]; vc.view.backgroundColor = [UIColor systemBackgroundColor]; vc.title = @"键盘预览";
    UIView *grid = [UIView new]; grid.translatesAutoresizingMaskIntoConstraints = NO; [vc.view addSubview:grid];
    NSArray *keys = @[@"1",@"2",@"3",@"4",@"5",@"6",@"7",@"8",@"9"];
    for (int i = 0; i < keys.count; i++) {
        NSString *hex = colors[[NSString stringWithFormat:@"KEY_%@", keys[i]]] ?: @"#FFFFFF";
        UIView *key = [UIView new]; key.translatesAutoresizingMaskIntoConstraints = NO;
        key.backgroundColor = [self colorFromHex:hex]; key.layer.cornerRadius = 8; key.layer.borderWidth = 0.5; key.layer.borderColor = [UIColor separatorColor].CGColor;
        UILabel *label = [UILabel new]; label.translatesAutoresizingMaskIntoConstraints = NO; label.text = keys[i]; label.textAlignment = NSTextAlignmentCenter; label.textColor = [UIColor labelColor];
        [key addSubview:label];
        [NSLayoutConstraint activateConstraints:@[[label.centerXAnchor constraintEqualToAnchor:key.centerXAnchor],[label.centerYAnchor constraintEqualToAnchor:key.centerYAnchor]]];
        [grid addSubview:key];
        NSInteger row = i / 3, col = i % 3;
        [NSLayoutConstraint activateConstraints:@[[key.widthAnchor constraintEqualToConstant:92],[key.heightAnchor constraintEqualToConstant:48],[key.leadingAnchor constraintEqualToAnchor:grid.leadingAnchor constant:col * 100],[key.topAnchor constraintEqualToAnchor:grid.topAnchor constant:row * 56]]];
    }
    [NSLayoutConstraint activateConstraints:@[[grid.centerXAnchor constraintEqualToAnchor:vc.view.centerXAnchor],[grid.centerYAnchor constraintEqualToAnchor:vc.view.centerYAnchor],[grid.widthAnchor constraintEqualToConstant:292],[grid.heightAnchor constraintEqualToConstant:160]]];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    [self presentViewController:nav animated:YES completion:nil];
}
- (UIColor *)colorFromHex:(NSString *)hex {
    NSString *s = [hex stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([s hasPrefix:@"#"]) s = [s substringFromIndex:1];
    unsigned int v = 0; [[NSScanner scannerWithString:s] scanHexInt:&v];
    if (s.length == 6) return [UIColor colorWithRed:((v>>16)&0xFF)/255.0 green:((v>>8)&0xFF)/255.0 blue:(v&0xFF)/255.0 alpha:1];
    return [UIColor whiteColor];
}
@end
OC

# ---------- WXKBSkinManager.h ----------
cat > preference/WXKBSkinManager.h <<'OC'
#import <Foundation/Foundation.h>
@interface WXKBSkinManager : NSObject
+ (instancetype)shared;
- (NSString *)wxkbPluginPath;
- (BOOL)isWXKBInstalled;
- (BOOL)hasBackup;
- (NSString *)currentSkinName;
- (BOOL)importZipAtPath:(NSString *)zipPath error:(NSError **)error;
- (void)restoreOriginal;
- (void)applyEnabledState:(BOOL)enabled;
- (NSDictionary *)previewColorsFromImportedSkin;
@end
OC

# ---------- WXKBSkinManager.m ----------
cat > preference/WXKBSkinManager.m <<'OC'
#import "WXKBSkinManager.h"
#import "WXKBSkinZip.h"
#import <objc/runtime.h>
#import <spawn.h>
#import <sys/wait.h>

static NSString *const kPrefDomain = @"com.ahao.wxkb.skin";
static NSString *const kBackupDir  = @"/var/mobile/Library/KeyboardSkinChanger/backup";

@implementation WXKBSkinManager
+ (instancetype)shared { static WXKBSkinManager *s; static dispatch_once_t o; dispatch_once(&o, ^{ s = [self new]; }); return s; }

- (NSString *)wxkbPluginPath {
    Class wsClass = objc_getClass("LSApplicationWorkspace"); if (!wsClass) return nil;
    id ws = ((id(*)(id,SEL))objc_msgSend)(wsClass, @selector(defaultWorkspace));
    NSArray *apps = ((NSArray*(*)(id,SEL))objc_msgSend)(ws, @selector(allInstalledApplications));
    for (id app in apps) {
        NSString *bid = ((NSString*(*)(id,SEL))objc_msgSend)(app, @selector(applicationIdentifier));
        if ([bid hasPrefix:@"com.tencent.wxkb"]) {
            NSURL *u = ((NSURL*(*)(id,SEL))objc_msgSend)(app, @selector(bundleURL));
            return [[u path] stringByAppendingPathComponent:@"PlugIns/wxkb_plugin.appex"];
        }
    }
    return nil;
}
- (BOOL)isWXKBInstalled { return [self wxkbPluginPath] != nil; }
- (BOOL)hasBackup { return [[NSFileManager defaultManager] fileExistsAtPath:[kBackupDir stringByAppendingPathComponent:@"style.ini"]]; }
- (NSString *)currentSkinName { return [[NSUserDefaults standardUserDefaults] stringForKey:@"currentSkinName"] ?: @"未导入"; }

- (void)ensureBackup:(NSString *)pluginPath {
    NSFileManager *fm = [NSFileManager defaultManager];
    [fm createDirectoryAtPath:kBackupDir withIntermediateDirectories:YES attributes:nil error:nil];
    for (NSString *n in @[@"style.ini", @"t9_pinyin.ini", @"t26_pinyin.ini"]) {
        NSString *src = [pluginPath stringByAppendingPathComponent:n];
        NSString *dst = [kBackupDir stringByAppendingPathComponent:n];
        if ([fm fileExistsAtPath:src] && ![fm fileExistsAtPath:dst]) [fm copyItemAtPath:src toPath:dst error:nil];
    }
}
- (BOOL)importZipAtPath:(NSString *)zipPath error:(NSError **)error {
    NSString *pluginPath = [self wxkbPluginPath];
    if (!pluginPath) { if (error) *error = [NSError errorWithDomain:kPrefDomain code:-1 userInfo:@{NSLocalizedDescriptionKey:@"未检测到微信输入法"}]; return NO; }
    [self ensureBackup:pluginPath];
    NSString *tmpDir = [NSTemporaryDirectory() stringByAppendingPathComponent:@"wxkb_skin_import"];
    NSFileManager *fm = [NSFileManager defaultManager];
    [fm removeItemAtPath:tmpDir error:nil];
    [fm createDirectoryAtPath:tmpDir withIntermediateDirectories:YES attributes:nil error:nil];
    if (![WXKBSkinZip unzipFileAtPath:zipPath toDirectory:tmpDir error:error]) return NO;
    NSDirectoryEnumerator *en = [fm enumeratorAtPath:tmpDir]; NSString *rel;
    while ((rel = [en nextObject])) {
        NSString *ext = rel.pathExtension.lowercaseString;
        if ([@[@"ini", @"png", @"jpg", @"jpeg"] containsObject:ext]) {
            NSString *src = [tmpDir stringByAppendingPathComponent:rel];
            NSString *dst = [pluginPath stringByAppendingPathComponent:rel.lastPathComponent];
            [fm removeItemAtPath:dst error:nil];
            [fm copyItemAtPath:src toPath:dst error:nil];
        }
    }
    [self fakeSignPlugin:pluginPath];
    [self killWXKBProcess];
    NSString *skinName = zipPath.lastPathComponent.stringByDeletingPathExtension;
    [[NSUserDefaults standardUserDefaults] setObject:skinName forKey:@"currentSkinName"];
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"enabled"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    return YES;
}
- (void)restoreOriginal {
    NSString *pluginPath = [self wxkbPluginPath]; NSFileManager *fm = [NSFileManager defaultManager];
    if (!pluginPath || ![fm fileExistsAtPath:kBackupDir]) return;
    for (NSString *n in [fm contentsOfDirectoryAtPath:kBackupDir error:nil]) {
        NSString *src = [kBackupDir stringByAppendingPathComponent:n];
        NSString *dst = [pluginPath stringByAppendingPathComponent:n];
        [fm removeItemAtPath:dst error:nil];
        [fm copyItemAtPath:src toPath:dst error:nil];
    }
    [self fakeSignPlugin:pluginPath]; [self killWXKBProcess];
    [[NSUserDefaults standardUserDefaults] setObject:@"未导入" forKey:@"currentSkinName"];
    [[NSUserDefaults standardUserDefaults] synchronize];
}
- (void)applyEnabledState:(BOOL)enabled { if (!enabled) [self restoreOriginal]; else [self killWXKBProcess]; }
- (void)fakeSignPlugin:(NSString *)pluginPath { [self runCommand:@"/var/jb/usr/bin/ldid" args:@[@"-S", pluginPath]]; }
- (void)killWXKBProcess { [self runCommand:@"/var/jb/usr/bin/killall" args:@[@"wxkb_plugin"]]; }
- (int)runCommand:(NSString *)path args:(NSArray<NSString *> *)args {
    const char *argv[args.count + 2]; argv[0] = path.UTF8String;
    for (NSUInteger i = 0; i < args.count; i++) argv[i+1] = args[i].UTF8String;
    argv[args.count+1] = NULL;
    pid_t pid; int status = posix_spawn(&pid, path.UTF8String, NULL, NULL, (char *const *)argv, NULL);
    if (status != 0) return status;
    waitpid(pid, &status, 0);
    return WIFEXITED(status) ? WEXITSTATUS(status) : -1;
}
- (NSDictionary *)previewColorsFromImportedSkin {
    NSString *pluginPath = [self wxkbPluginPath]; if (!pluginPath) return @{};
    NSString *ini = [pluginPath stringByAppendingPathComponent:@"t9_pinyin.ini"];
    NSString *content = [NSString stringWithContentsOfFile:ini encoding:NSUTF8StringEncoding error:nil];
    if (!content) return @{};
    NSMutableDictionary *dict = [NSMutableDictionary dictionary]; NSString *section = nil;
    for (NSString *line in [content componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]]) {
        NSString *t = [line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        if (t.length == 0 || [t hasPrefix:@"#"] || [t hasPrefix:@";"]) continue;
        if ([t hasPrefix:@"["] && [t hasSuffix:@"]"]) section = [t substringWithRange:NSMakeRange(1, t.length - 2)];
        else if ([t hasPrefix:@"BG="] && section) dict[section] = [t substringFromIndex:3];
    }
    return dict;
}
@end
OC

# ---------- WXKBSkinZip.h ----------
cat > preference/WXKBSkinZip.h <<'OC'
#import <Foundation/Foundation.h>
@interface WXKBSkinZip : NSObject
+ (BOOL)unzipFileAtPath:(NSString *)zipPath toDirectory:(NSString *)destDir error:(NSError **)error;
@end
OC

# ---------- WXKBSkinZip.m ----------
cat > preference/WXKBSkinZip.m <<'OC'
#import "WXKBSkinZip.h"
#import <zlib.h>
#import "unzip.h"
#define CHUNK 16384
@implementation WXKBSkinZip
+ (BOOL)unzipFileAtPath:(NSString *)zipPath toDirectory:(NSString *)destDir error:(NSError **)error {
    unzFile uf = unzOpen(zipPath.fileSystemRepresentation);
    if (!uf) { if (error) *error = [NSError errorWithDomain:@"WXKBSkinZip" code:-1 userInfo:@{NSLocalizedDescriptionKey:@"无法打开 zip 文件"}]; return NO; }
    NSFileManager *fm = [NSFileManager defaultManager];
    [fm createDirectoryAtPath:destDir withIntermediateDirectories:YES attributes:nil error:nil];
    unz_global_info gi;
    if (unzGetGlobalInfo(uf, &gi) != UNZ_OK) { unzClose(uf); return NO; }
    BOOL ok = YES;
    for (ZPOS64_T i = 0; i < gi.number_entry; i++) {
        char filename[1024]; unz_file_info fi;
        if (unzGetCurrentFileInfo(uf, &fi, filename, sizeof(filename), NULL, 0, NULL, 0) != UNZ_OK) { ok = NO; break; }
        NSString *name = [NSString stringWithUTF8String:filename];
        if ([name hasPrefix:@"__MACOSX/"] || [name containsString:@"/."]) {
        } else if ([name hasSuffix:@"/"]) {
            [fm createDirectoryAtPath:[destDir stringByAppendingPathComponent:name] withIntermediateDirectories:YES attributes:nil error:nil];
        } else {
            if (unzOpenCurrentFile(uf) != UNZ_OK) { ok = NO; break; }
            NSString *outPath = [destDir stringByAppendingPathComponent:name];
            [fm createDirectoryAtPath:[outPath stringByDeletingLastPathComponent] withIntermediateDirectories:YES attributes:nil error:nil];
            NSMutableData *data = [NSMutableData data]; unsigned char buf[CHUNK]; int n;
            while ((n = unzReadCurrentFile(uf, buf, CHUNK)) > 0) [data appendBytes:buf length:n];
            unzCloseCurrentFile(uf);
            if (n < 0) { ok = NO; break; }
            if (![data writeToFile:outPath atomically:YES]) { ok = NO; break; }
        }
        if (i + 1 < gi.number_entry && unzGoToNextFile(uf) != UNZ_OK) { ok = NO; break; }
    }
    unzClose(uf); return ok;
}
@end
OC

# ---------- debian ----------
cat > debian/postinst <<'SH'
#!/bin/sh
mkdir -p /var/mobile/Library/KeyboardSkinChanger/backup
chown -R mobile:mobile /var/mobile/Library/KeyboardSkinChanger
killall -9 Settings 2>/dev/null
exit 0
SH

cat > debian/prerm <<'SH'
#!/bin/sh
BACKUP=/var/mobile/Library/KeyboardSkinChanger/backup
if [ -d "$BACKUP" ]; then
  for f in style.ini t9_pinyin.ini t26_pinyin.ini; do
    if [ -f "$BACKUP/$f" ]; then
      find /var/containers/Bundle/Application -path "*wxkb_plugin.appex/$f" -exec cp "$BACKUP/$f" {} \; 2>/dev/null
    fi
  done
fi
exit 0
SH

cat > debian/postrm <<'SH'
#!/bin/sh
rm -rf /var/mobile/Library/KeyboardSkinChanger
exit 0
SH
chmod +x debian/postinst debian/prerm debian/postrm

# ---------- icon ----------
cat > tools/gen_icon.py <<'PY'
from PIL import Image, ImageDraw
def make(size, path):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pad = size * 0.1; radius = size * 0.2
    d.rounded_rectangle([pad, pad, size - pad, size - pad], radius=radius, fill=(40, 120, 220, 255))
    key = size * 0.14; gap = size * 0.05; sx, sy = size * 0.22, size * 0.28
    for r in range(3):
        for c in range(3):
            x = sx + c * (key + gap); y = sy + r * (key + gap)
            color = (255, 255, 255, 235) if (r + c) % 2 == 0 else (255, 210, 120, 255)
            d.rounded_rectangle([x, y, x + key, y + key], radius=size * 0.03, fill=color)
    img.save(path)
make(58, "preference/Resources/icon.png")
make(116, "preference/Resources/icon@2x.png")
make(174, "preference/Resources/icon@3x.png")
PY

python3 tools/gen_icon.py

echo "工程文件已生成..."
