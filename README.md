# Film Dial

See which film simulation you used as you browse Fujifilm X-T photos in Lightroom Classic on macOS. Film Dial reads the camera settings saved at capture, so the information stays useful even after you edit the photo.

### What you see

Open **Library → Metadata → Film Dial** and move between photos with the arrow keys. The first line shows the simulation. Below it are the file name, rating and available camera settings.

| Field | Example |
| --- | --- |
| Film Simulation | Classic Chrome |
| Dynamic Range | DR400 |
| Grain Effect | Weak / Small |
| Color Chrome | Strong |
| Chrome FX Blue | Weak |
| White Balance | Auto |
| WB Shift | R +2  B −4 |

The panel also includes highlight and shadow tone, color, sharpness, high ISO noise reduction and clarity when available. It reads the base simulation, including Acros and monochrome filter variants. It cannot infer a custom recipe name or recreate the camera rendering.

## Install

1. Install [ExifTool](https://exiftool.org/) on macOS. With Homebrew, run `brew install exiftool`. Film Dial checks `/opt/homebrew/bin/exiftool` and `/usr/local/bin/exiftool`.
2. Download the [project ZIP](https://github.com/danexdev/film-dial/archive/refs/heads/main.zip) and extract it. Keep **FilmDial.lrplugin** together in a permanent folder.
3. In Lightroom Classic, choose **File → Plug-in Manager → Add** and select **FilmDial.lrplugin**. If prompted, allow Lightroom to add the plug-in fields to the catalog.
4. Open **Library**, press **E** and choose **Film Dial** from the menu in the **Metadata** panel. Select a photo and pause briefly for the first read.

## Compare your favorites

Select a group of photos in Grid view and choose **Library → Plug-in Extras → Film Dial — Read Selected Photos**. Open **Library Filter → Metadata**, click a column heading and choose **Film Simulation**. Combine it with a star rating filter to see which simulations you use in your favorite shots.

Only photos already read by Film Dial appear under their simulation. The same command refreshes cached values. **Pause or Resume Auto Read** in the same menu toggles automatic reading of the active photo.

## Compatibility

- Designed for Fujifilm X-T JPEG and RAF originals. The initial implementation was verified in Lightroom Classic 14.1.1 on macOS with an X-T50 JPEG. Other bodies and RAF files have been tested with synthetic metadata only. The fields available vary by camera and firmware.
- Connect the drive containing the original for the first read. A Smart Preview alone is insufficient. A JPEG export may have lost the Fujifilm maker notes. Missing data stays blank.
- If Lightroom groups a RAW+JPEG pair into a single entry, Film Dial reads the RAF. Import the JPEG as a separate photo to inspect both.
- White balance shifts use the modern Fujifilm scale. Values that do not fit that scale appear as raw units.

## Privacy

Film Dial runs ExifTool locally in read mode. It caches the results in its own Lightroom catalog fields. It does not change originals, XMP, Develop settings, keywords or ratings. A temporary text file holds only the requested camera tags during a read and is then removed. The plug-in makes no network requests and contains no telemetry.

## Developer checks

With ExifTool installed and the Python package `lupa` available, run `python3 tests/check.py`. The tests build synthetic JPEG and RAF metadata containers in a temporary directory, exercise the Lua parser with the actual ExifTool executable, check file integrity and simulate Lightroom catalog calls. They do not open Lightroom or require your photo library.

Film Dial is an independent project. It is not affiliated with Fujifilm or Adobe.
