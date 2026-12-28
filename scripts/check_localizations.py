"""Validate native resource parity and formatting without changing system language."""
import json
import pathlib
import re
import subprocess

ROOT = pathlib.Path(__file__).resolve().parents[1]
def table(lang):
    path = ROOT / 'Resources' / f'{lang}.lproj' / 'Localizable.strings'
    return json.loads(subprocess.check_output(['plutil', '-convert', 'json', '-o', '-', str(path)], text=True))
en, zh = table('en'), table('zh-Hans')
assert en.keys() == zh.keys()
for key in en:
    placeholders = lambda text: sorted(re.findall(r'%(?:\d+\$)?[@df]', text))
    assert placeholders(en[key]) == placeholders(zh[key]), key
    assert zh[key].strip() and en[key].strip(), key
    if not key.endswith('.body'):
        assert en[key] == key, key
# Literal presentation keys must exist; dynamic values remain measurement/device data.
for path in (ROOT / 'Sources' / 'TriStatus').glob('*.swift'):
    for key in re.findall(r'(?:strings|Strings\(.*?\))\.(?:text|format)\("([^"\\]+)"', path.read_text()):
        assert key in en, f'{path.name}: missing {key}'
for lang in ['en', 'zh-Hans']:
    for table_name in ['Localizable.strings', 'InfoPlist.strings']:
        subprocess.run(['plutil', '-lint', str(ROOT / 'Resources' / f'{lang}.lproj' / table_name)], check=True, capture_output=True)
print(f'PASS: {len(en)} native bilingual keys, format parity, nonempty translations and privacy-purpose resources')
