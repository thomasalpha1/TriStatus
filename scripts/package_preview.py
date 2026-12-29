"""Create a local arm64 preview DMG. Never uploads, installs, or changes Gatekeeper."""
import argparse
import hashlib
import json
from pathlib import Path
import plistlib
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[1]

def run(args):
    subprocess.run(args, check=True, cwd=ROOT, timeout=120)

def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--app', type=Path, default=ROOT / '.build/phase4b2/TriStatus.app')
    parser.add_argument('--output', type=Path, default=ROOT / '.build/release-preview')
    args = parser.parse_args()
    app = args.app.resolve()
    out = args.output.resolve()
    if not app.is_dir() or not out.is_relative_to(ROOT / '.build'):
        parser.error('Use an existing app and an output folder under this repository .build')
    out.mkdir(parents=True, exist_ok=True)
    stage = out / 'staging'
    if stage.exists():
        parser.error('Staging already exists; use a fresh output directory')
    stage.mkdir()
    copy = stage / 'TriStatus.app'
    shutil.copytree(app, copy)
    info = plistlib.loads((copy / 'Contents/Info.plist').read_bytes())
    binary = copy / 'Contents/MacOS/TriStatus'
    arch = subprocess.check_output(['lipo', '-archs', str(binary)], text=True).strip()
    if arch != 'arm64':
        parser.error('This preview packaging recipe is validated only for arm64')
    run(['xcrun', 'strip', '-S', str(binary)])
    # Re-sign only the staging copy after removing debug information.
    run(['codesign', '--force', '--sign', '-', str(copy)])
    run(['codesign', '--verify', '--deep', '--strict', str(copy)])
    strings = subprocess.check_output(['strings', str(binary)], text=True)
    if '/Users/' in strings or '/private/var/folders/' in strings:
        raise RuntimeError('Potential personal build paths remain in preview executable')
    (stage / 'Applications').symlink_to('/Applications', target_is_directory=True)
    notice = '''TriStatus — Apple Silicon Preview / 预览测试版

Requires macOS 14+ on Apple Silicon. Intel is not supported by this package.
Ad-hoc signed, NOT Developer ID-signed, NOT notarized by Apple.
macOS may block this app. This is not a friction-free public installer.
Do not disable Gatekeeper or remove quarantine using terminal commands.
Only make an individual trust decision after reviewing the source and release.
Apple's explanation: https://support.apple.com/en-us/102445

Drag TriStatus.app to Applications. Quit an existing copy before replacing it.
Open it from Applications and look in the menu bar, not the Dock.
No launch-at-login or automatic update service is installed.
Known issue: current Wi-Fi name permission may occasionally be requested again.

本包仅支持 Apple Silicon，部署目标 macOS 14+；不保证所有目标系统已测试。
采用 ad-hoc 签名，没有 Developer ID 或 Apple 公证，系统可能拦截运行。
请勿关闭系统安全保护或执行去除隔离属性的终端命令。
是否信任该应用应由你阅读源码和发行说明后自行决定；无法确认时请停止安装。
将完整 App 拖入 Applications，替换前先退出旧副本。打开后查看菜单栏。
没有 Dock 图标、登录自启或自动更新。Wi-Fi 名称重复授权仍是已知限制。

Source / 源码: https://github.com/thomasalpha1/TriStatus
License / 许可证: MIT (included)
'''
    (stage / 'READ-ME-FIRST.txt').write_text(notice)
    shutil.copyfile(ROOT / 'LICENSE', stage / 'LICENSE.txt')
    dmg = out / 'TriStatus-macOS-arm64-preview.dmg'
    run(['hdiutil', 'create', '-volname', 'TriStatus Preview', '-srcfolder', str(stage),
         '-format', 'UDZO', '-o', str(dmg)])
    run(['hdiutil', 'verify', str(dmg)])
    (out / 'SHA256SUMS.txt').write_text(sha(dmg) + '  ' + dmg.name + '\n')
    version = info['CFBundleShortVersionString']; build = info['CFBundleVersion']
    manifest = {'version': version, 'build': build, 'architecture': arch,
                'deploymentTarget': info['LSMinimumSystemVersion'], 'bundleIdentifier': info['CFBundleIdentifier'],
                'sourceCommit': subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=ROOT, text=True).strip(),
                'sourceWorktreeDirty': bool(subprocess.check_output(['git', 'status', '--porcelain'], cwd=ROOT)),
                'signature': 'ad-hoc', 'notarized': False, 'publiclyUploaded': False,
                'dmg': dmg.name, 'sha256': sha(dmg), 'bytes': dmg.stat().st_size,
                'stagedExecutableSHA256': sha(binary)}
    (out / 'BUILD-INFO.json').write_text(json.dumps(manifest, indent=2) + '\n')
    print(json.dumps(manifest, indent=2))

if __name__ == '__main__':
    main()
