"""Regenerate only the approved navy app icon using installed Apple tools; no UI/hardware access."""
from pathlib import Path
import subprocess
import shutil

root = Path(__file__).resolve().parents[1]
build = root / '.build/app-icon'
iconset = build / 'AppIcon.iconset'
build.mkdir(parents=True, exist_ok=True)
subprocess.run(['xcrun', 'swiftc', '-warnings-as-errors', '-module-cache-path', str(root/'.build/phase4b2/ModuleCache'), str(root/'scripts/RenderAppIcon.swift'), '-o', str(build/'render')], check=True, timeout=90)
subprocess.run([str(build/'render'), str(iconset)], check=True, timeout=15)
subprocess.run(['iconutil', '-c', 'icns', str(iconset), '-o', str(build/'AppIcon.icns')], check=True, timeout=15)
shutil.copyfile(build/'AppIcon.icns', root/'Resources/AppIcon.icns')
print('PASS: navy app icon generated at 16–1024 pixels, Resources/AppIcon.icns updated')
