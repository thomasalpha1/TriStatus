"""Render documentation images from actual views with isolated demo state only."""
from pathlib import Path
import platform
import plistlib
import shutil
import subprocess

root = Path(__file__).resolve().parents[1]
build = root / '.build' / 'documentation'
build.mkdir(parents=True, exist_ok=True)
app = build / 'PanelPreview.app'
binary = app / 'Contents/MacOS/PanelPreview'
binary.parent.mkdir(parents=True, exist_ok=True)
(app / 'Contents/Info.plist').write_bytes(plistlib.dumps({
    'CFBundleExecutable': 'PanelPreview', 'CFBundleIdentifier': 'local.TriStatus.DocumentationPreview',
    'CFBundlePackageType': 'APPL', 'LSUIElement': True, 'CFBundleDevelopmentRegion': 'en'}))
resources = app / 'Contents/Resources'
resources.mkdir(exist_ok=True)
for folder in (root / 'Resources').glob('*.lproj'):
    shutil.copytree(folder, resources / folder.name, dirs_exist_ok=True)
sdk = subprocess.check_output(['xcrun', '--sdk', 'macosx', '--show-sdk-path'], text=True).strip()
sources = sorted(str(p) for p in (root / 'Sources/TriStatus').glob('*.swift')
                 if p.name not in ('main.swift', 'CoreAudioOutput.swift'))
subprocess.run(['xcrun', 'swiftc', '-swift-version', '6', '-warnings-as-errors',
                '-sdk', sdk, '-target', platform.machine() + '-apple-macosx14.0',
                '-module-cache-path', str(build / 'ModuleCache'), '-parse-as-library']
               + sources + ['Tests/ReadOnlyAudioBackend.swift', 'probes/PanelPreview.swift',
                            '-o', str(binary)], cwd=root, check=True, timeout=180)
subprocess.run(['codesign', '--force', '--sign', '-', str(app)], check=True, timeout=30)
subprocess.run([str(binary), str(root / 'docs/images')], cwd=root, check=True, timeout=30)
