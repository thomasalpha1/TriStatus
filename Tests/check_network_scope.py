"""Product boundary regression; inspect artifacts only, never call networking APIs."""
from pathlib import Path
import sys

root = Path(__file__).resolve().parents[1]
app = Path(sys.argv[1])
if not app.is_absolute():
    app = root / app
binary = (app / 'Contents/MacOS/TriStatus').read_bytes()
# These selectors/metadata would ship if canceled functionality were linked again.
for symbol in [b'scanForNetworksWith', b'cachedScanResults', b'networkProfiles',
               b'associateToNetwork:', b'disassociate', b'CoreWLANScan', b'ScanSession']:
    assert symbol not in binary, f'Canceled network capability remains in app: {symbol.decode()}'
for path in (app / 'Contents/Resources').glob('*.lproj/Localizable.strings'):
    resource = path.read_text()
    for label in ['"Known Networks"', '"Other Networks"', '"Scan Nearby Networks"']:
        assert label not in resource, f'Canceled list UI remains: {path.name}: {label}'
print('PASS: shipped app has no scanning, saved-profile list, connection selectors or Known/Other UI')
