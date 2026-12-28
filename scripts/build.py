"""Local, dependency-free developer build. Does not launch the app or access the network."""
import argparse
import pathlib
import platform
import plistlib
import shutil
import subprocess

ROOT = pathlib.Path(__file__).resolve().parents[1]
BUILD = ROOT / '.build' / 'phase4b2'


def run(args, timeout=120):
    subprocess.run(args, cwd=ROOT, check=True, timeout=timeout)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--configuration', choices=['release', 'debug', 'diagnostic'], default='release')
    configuration = parser.parse_args().configuration
    app_build = BUILD if configuration == 'release' else ROOT / '.build' / 'phase5a' / configuration
    app_build.mkdir(parents=True, exist_ok=True)
    BUILD.mkdir(parents=True, exist_ok=True)
    sdk = subprocess.check_output(['xcrun', '--sdk', 'macosx', '--show-sdk-path'], text=True, timeout=30).strip()
    flags = ['xcrun', 'swiftc', '-swift-version', '6', '-warnings-as-errors', '-sdk', sdk,
             '-target', platform.machine() + '-apple-macosx14.0', '-module-cache-path', str(BUILD / 'ModuleCache')]
    run(flags + ['-parse-as-library', 'Sources/TriStatus/Models.swift', 'Tests/StateTests.swift', '-o', str(BUILD / 'StateTests')])
    run([str(BUILD / 'StateTests')], 10)
    run(flags + ['-parse-as-library', 'Sources/TriStatus/Models.swift', 'Sources/TriStatus/AudioDiagnostic.swift',
                 'Tests/DiagnosticsTests.swift', '-o', str(BUILD / 'DiagnosticsTests')])
    run([str(BUILD / 'DiagnosticsTests')], 10)
    run(flags + ['-parse-as-library', 'Sources/TriStatus/VolumeSlider.swift', 'Tests/VolumeSliderTests.swift',
                 '-o', str(BUILD / 'VolumeSliderTests')])
    run([str(BUILD / 'VolumeSliderTests')], 10)
    run(flags + ['-parse-as-library', 'Sources/TriStatus/AppPreferences.swift', 'Sources/TriStatus/AppStrings.swift',
                 'Sources/TriStatus/Models.swift', 'Sources/TriStatus/StatusIcon.swift', 'Tests/PreferencesTests.swift',
                 '-o', str(BUILD / 'PreferencesTests')])
    run([str(BUILD / 'PreferencesTests')], 10)
    run(['python3', 'scripts/check_localizations.py'], 10)
    # MemoryAudio is the only write backend in this test executable; no HAL writer is linked.
    run(flags + ['-parse-as-library', 'Sources/TriStatus/Models.swift', 'Sources/TriStatus/AudioControls.swift',
                 'Tests/AudioControlTests.swift', '-o', str(BUILD / 'AudioControlTests')])
    run([str(BUILD / 'AudioControlTests')], 10)
    run(flags + ['-parse-as-library', 'Sources/TriStatus/PanelTransition.swift', 'Sources/TriStatus/PopoverEvidence.swift', 'Tests/PopoverLifecycleTests.swift',
                 '-o', str(BUILD / 'PopoverLifecycleTests')])
    run([str(BUILD / 'PopoverLifecycleTests')], 10)
    run(flags + ['-parse-as-library', 'Sources/TriStatus/PopoverAnchor.swift', 'Tests/PopoverAnchorTests.swift',
                 '-o', str(BUILD / 'PopoverAnchorTests')])
    run([str(BUILD / 'PopoverAnchorTests')], 10)
    run(flags + ['-parse-as-library', 'Sources/TriStatus/PanelMouseMonitors.swift', 'Tests/PanelMonitorTests.swift',
                 '-o', str(BUILD / 'PanelMonitorTests')])
    run([str(BUILD / 'PanelMonitorTests')], 10)
    run(flags + ['-parse-as-library', 'Sources/TriStatus/WiFiNameModels.swift', 'Tests/WiFiNameTests.swift',
                 '-o', str(BUILD / 'WiFiNameTests')])
    run([str(BUILD / 'WiFiNameTests')], 10)
    run(flags + ['-parse-as-library', 'Sources/TriStatus/WiFiNameModels.swift', 'Sources/TriStatus/WiFiNameState.swift',
                 'Tests/WiFiNameLifecycleTests.swift', '-o', str(BUILD / 'WiFiNameLifecycleTests')])
    run([str(BUILD / 'WiFiNameLifecycleTests')], 10)
    run(flags + ['-parse-as-library', 'Sources/TriStatus/Models.swift', 'Sources/TriStatus/StatusIcon.swift',
                 'Tests/StatusIconTests.swift', '-o', str(BUILD / 'StatusIconTests')])
    run([str(BUILD / 'StatusIconTests')], 10)
    run(flags + ['-parse-as-library', 'Sources/TriStatus/Models.swift', 'Sources/TriStatus/StatusIcon.swift',
                 'probes/IconPreview.swift', '-o', str(BUILD / 'IconPreview')])
    run([str(BUILD / 'IconPreview'), str(BUILD)], 10)
    # Actual SwiftUI views/state with a compile-time replacement for the HAL writer.
    ui_sources = sorted(str(p) for p in (ROOT / 'Sources' / 'TriStatus').glob('*.swift')
                        if p.name not in ('main.swift', 'CoreAudioOutput.swift'))
    run(flags + ['-D', 'DEBUG', '-parse-as-library'] + ui_sources +
        ['Tests/ReadOnlyAudioBackend.swift', 'Tests/PanelUpdateTests.swift', '-o', str(BUILD / 'PanelUpdateTests')])
    run([str(BUILD / 'PanelUpdateTests')], 15)
    # Opt-in GUI harness, synthetic state and isolated app preferences. Compile only.
    harness = BUILD / 'Phase3GUIHarness.app'
    harness_bin = harness / 'Contents' / 'MacOS'
    harness_bin.mkdir(parents=True, exist_ok=True)
    (harness / 'Contents' / 'Info.plist').write_bytes(plistlib.dumps({
        'CFBundleExecutable': 'Phase3GUIHarness', 'CFBundleIdentifier': 'local.TriStatus.Phase3GUIHarness',
        'CFBundlePackageType': 'APPL', 'LSUIElement': True, 'CFBundleDevelopmentRegion': 'en'}))
    harness_resources = harness / 'Contents' / 'Resources'
    harness_resources.mkdir(exist_ok=True)
    for folder in (ROOT / 'Resources').glob('*.lproj'):
        shutil.copytree(folder, harness_resources / folder.name, dirs_exist_ok=True)
    run(flags + ['-parse-as-library'] + ui_sources + ['Tests/ReadOnlyAudioBackend.swift',
        'Tests/Phase3GUIHarness.swift', '-o', str(harness_bin / 'Phase3GUIHarness')])
    run(['codesign', '--force', '--sign', '-', str(harness)], 30)
    app = app_build / 'TriStatus.app'
    executable_dir = app / 'Contents' / 'MacOS'
    executable_dir.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(ROOT / 'Resources' / 'Info.plist', app / 'Contents' / 'Info.plist')
    resources = app / 'Contents' / 'Resources'
    resources.mkdir(exist_ok=True)
    shutil.copyfile(ROOT / 'Resources' / 'AppIcon.icns', resources / 'AppIcon.icns')
    for folder in (ROOT / 'Resources').glob('*.lproj'):
        shutil.copytree(folder, resources / folder.name, dirs_exist_ok=True)
        for table in (resources / folder.name).glob('*.strings'):
            run(['plutil', '-lint', str(table)], 10)
    sources = sorted(str(p) for p in (ROOT / 'Sources' / 'TriStatus').glob('*.swift'))
    app_flags = ['-O', '-g'] if configuration == 'release' else ['-Onone', '-g', '-D', 'DEBUG']
    if configuration == 'diagnostic':
        app_flags += ['-D', 'TRISTATUS_DIAGNOSTICS']
    run(flags + app_flags + sources + ['-o', str(executable_dir / 'TriStatus')])
    run(['plutil', '-lint', str(app / 'Contents' / 'Info.plist')], 10)
    run(['codesign', '--force', '--sign', '-', str(app)], 30)
    run(['codesign', '--verify', '--strict', str(app)], 10)
    run(['python3', 'Tests/check_network_scope.py', str(app)], 10)
    run(['python3', 'Tests/check_diagnostic_scope.py', str(app), 'on' if configuration == 'diagnostic' else 'off'], 10)
    # Compile a short-lived, explicitly launched read-only GUI property probe. Never launch here.
    probe = BUILD / 'AudioCompatibilityProbe.app'
    probe_bin = probe / 'Contents' / 'MacOS'
    probe_bin.mkdir(parents=True, exist_ok=True)
    (probe / 'Contents' / 'Info.plist').write_bytes(plistlib.dumps({
        'CFBundleExecutable': 'AudioCompatibilityProbe', 'CFBundleIdentifier': 'local.TriStatus.CompatibilityProbe',
        'CFBundlePackageType': 'APPL', 'LSUIElement': True}))
    run(flags + ['-parse-as-library', 'probes/AudioCompatibilityProbe.swift', '-o', str(probe_bin / 'AudioCompatibilityProbe')])
    run(['codesign', '--force', '--sign', '-', str(probe)], 30)
    print(f'BUILD PASS: {app} ({configuration}, local ad-hoc, current architecture, macOS 14+)')


if __name__ == '__main__':
    main()
