# Test scope

English · [简体中文](TESTING.zh-CN.md)

Run `python3 scripts/build.py` on a suitable development Mac. It checks state boundaries, localization, memory-backed audio writes, channel balance/partial-write readback, panel lifecycle/monitor release, SSID authorization/timeouts, Retina icon rendering and UI update isolation, then builds the ordinary app.

Audio write tests use memory backends, not actual volume, default-output or privacy changes. GUI/property probes are separate from production. The synthetic GUI harness is compiled, not automatically launched by the build. Fake-backend success is not physical hardware validation. No hosted CI result is currently claimed.

## Existing development-Mac observations

| Conditions | CPU mean / peak (100% = one core) | RSS mean / peak |
| --- | --- | --- |
| Continuous 120 minutes, awake, 5-second cadence | 0.043 / 0.410% | 38.29 / 39.70 MiB |
| 24-hour wall-clock daily use, natural sleep, 30-second cadence | 0.046 / 1.517% | 34.34 / 52.67 MiB |

The 24-hour window had about 7h46m of valid CPU intervals and about 15h14m estimated sleep. The remainder includes awake time excluded within sleep envelopes and the normal tail. Missing samples are not zero CPU; averages use valid intervals. RSS is resident memory, not physical footprint. Cadences and conditions differ, so these numbers do not establish a causal optimization percentage or absence of all leaks.

These observations apply to one development Mac/build, not a benchmark of arbitrary hardware. No unexplained sustained accumulation or new crash report was observed in those runs; brief hangs, all recovery scenarios and long-term energy are not fully covered. See [known limitations](KNOWN-ISSUES.md). The application does not enable ongoing performance monitoring by default.
