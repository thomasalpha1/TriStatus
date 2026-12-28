"""Check compiled diagnostic gate; inspect artifacts only."""
from pathlib import Path
import sys
app=Path(sys.argv[1]);expected=sys.argv[2]
binary=(app/'Contents/MacOS/TriStatus').read_bytes()
assert (b'diagnostics.json' in binary)==(expected=='on'), 'Diagnostic writer compiled into wrong build configuration'
print('PASS: diagnostic file writer '+('opt-in enabled' if expected=='on' else 'excluded from normal build'))
