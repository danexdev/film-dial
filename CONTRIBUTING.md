# Contributing to Film Dial

## Check a camera

Compare **Film Simulation** in Lightroom Classic against the camera playback display. Include a color simulation and, if available, Acros or Monochrome with a filter. If you shoot RAW+JPEG, check separately imported originals of both types.

[Report what worked or what differed](https://github.com/danexdev/film-dial/issues/new?template=camera-report.md). A text report is enough. Please keep originals, EXIF dumps and catalogs private.

## Test a change

Use macOS, Python 3 and ExifTool. From the repository root, create a local test environment.

```sh
python3 -m venv .venv
.venv/bin/python -m pip install lupa
.venv/bin/python tests/check.py
```

The test harness uses Lua 5.1 and synthetic metadata. For changes to the Lightroom interface, also test in a disposable catalog with an original you own. Describe which checks you ran in your pull request.

Keep the reader local and read-only. Add synthetic regression cases for new field mappings. Avoid bundling photos, private paths or executable dependencies.
