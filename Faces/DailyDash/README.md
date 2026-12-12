# DailyDash

A battery-friendly Garmin Connect IQ watch face for round watches (built and tested for the fēnix 9 Pro family), styled after the stock fēnix faces: short dashed gauges along the bezel on either side of 6 o'clock, a weekday strip and a big `hh:mm` time.

| Area | Shows |
| --- | --- |
| Top edge | Watch model (`FĒNIX 9 PRO`, `VENU 4`, …) |
| Weekday strip | `M T W T F S S` from your first day of the week, today in orange with a marker |
| Date | `24 OCT` on its own line under the strip |
| Below the date | Garmin's body battery icon and value (`65`) on the left, the recovery ring with the hours left (`30h`) on the right (centered when a watch has only one of them) |
| Recovery ring | Garmin's recovery icon in a ring that fills once per 24 h of recovery left: green for the first day, yellow for the second, red beyond. Each day is drawn over a full ring in the previous day's color, so 30 h shows a yellow quarter on a green ring (hidden on watches without recovery time) |
| Center | `hh:mm` on one line in Garmin's Bionic Bold: solid white hours and outlined lavender minutes, as large as fits between the side items (follows the 12/24 h setting) |
| 9 o'clock | Garmin's notifications bubble over the number of phone notifications (grey when there are none) |
| 3 o'clock | Sun on the horizon with an up or down arrow over the time of the next sunrise or sunset (hidden on watches without sunrise/sunset complications) |
| Below time | One row: weather icon (sun or moon, partly cloudy, cloudy, rain, snow, sleet, storm, wind, fog), ▲ today's high and ▼ low temperature (°C/°F per watch setting) |
| Steps gauge | Along the bezel from 6 o'clock up to the left, filling toward your goal: red for the first quarter, then orange, yellow and green (full at the goal). The goal (`10K`) sits just past the top end, the exact count beside it |
| Calories gauge | Projected calories along the bezel from 6 o'clock up to the right: green up to 1000 kcal, yellow to 2000, red to 3000 and dark red beyond (full at 4000) |
| Bottom | Garmin's steps icon over the step count on the left, battery icon over the watch's estimated days left at 6 o'clock (`5d`; percent when under a day), and 🔥 over the projected calories for the day (`2418`) on the right |

Touch and hold any item to open its Garmin details (see [Touch and hold](#touch-and-hold)).

Curved text needs vector fonts (`drawRadialText`, API 4.2.1+). On the 47 supported watches without it (fēnix 6, Forerunner 245/255/945, Venu 2, vívoactive 4/5, …) the same layout uses straight text, the steps and calories become an icon row under the weather with the battery below it, and the model name is left out because it doesn't fit above the strip. On small screens with large system fonts, the date and the line below it move down to clear the weekday strip, and that line takes a smaller font where it would run into the gauges.

## Battery design

- Redraws once a minute; no seconds, no `onPartialUpdate`.
- No background service and no web requests: temperatures and the weather condition come from Garmin's built-in weather that the phone already syncs.
- Sensor, battery and weather reads are cached (activity and body battery once a minute, weather and sunrise/sunset every 15 min, profile hourly, date strings daily); temperatures are converted to °C/°F each minute, so a units change shows right away.
- While the screen is on, the watch redraws every second although nothing changes within a minute. On AMOLED watches with API 4+ the full face is rendered once a minute (or on wake) into an offscreen image in the graphics pool, and the per-second redraws just copy it. In the simulator's profiler that cut per-frame rendering from ≈43 ms to ≈12 ms. Older AMOLED watches (no graphics pool) and MIP screens (palette images can't take anti-aliased text) draw directly.
- Black background (AMOLED pixels that are black draw no power); the full face lights about 14 % of the pixels.
- AMOLED always-on mode shows only a dim time and date, moved a few pixels every minute (≈2.5–2.9 % luminance; Garmin's limit is 10 %). Nothing is drawn while the display is off.
- Memory: about 28 kB of the 124 kB limit on the fēnix 9 Pro (release build; peak about 20 kB higher at startup while the model-name table loads); 33 kB of 92 kB on a Forerunner 245 or 55. No allocations per redraw.
- Icons (body battery, recovery, weather, battery, steps, notifications, sunrise/sunset) are drawn as vectors in the style of Garmin's own, so they need no bitmap memory and scale to every screen.

## Body battery, weather and sunrise

- Body battery is the watch's own value where it publishes it as a complication (API 4.2+, fēnix 9 Pro included), otherwise the newest sample from the watch's sensor history (API 3.3+, which needs the `SensorHistory` permission). Watches with neither (D2 Air, fēnix 5 Plus, Forerunner 645, vívoactive 3) leave body battery out.
- The weather icon maps Garmin's 54 weather conditions to nine icons (`FaceData.weatherKind`). Clear and partly cloudy skies show the moon between sunset and sunrise, which come from the watch's sunrise/sunset complications (no location permission needed); watches without them use 20:00 to 6:00. The same sunrise and sunset times give the next one at 3 o'clock: sunset during the day, sunrise after sunset (today's time, which is close enough for tomorrow's).

## Projected calories

Connect IQ only exposes *calories burned so far today*, so the face projects the rest of the day the way Garmin does:

```text
projected = burned so far + resting kcal/day × (minutes left today / 1440)
resting kcal/day = 12.2 × weight(kg) + 7.628 × height(cm) − 6.116 × age + (5.2 male | −197.6 female)
```

The resting formula is the community-derived match for Garmin's own resting calories (within a few kcal), using your Garmin user profile. If the profile is incomplete, the face shows calories burned so far.

"Burned so far" already includes today's resting calories, so it is never taken as less than their share up to now. On a watch that changes nothing; in the simulator, which reports 0 kcal burned, it makes the face show a full day of resting calories instead of only the evening's share.

## Touch and hold

On touch watches with API 4.2+ (fēnix 9 Pro included), touching and holding an item opens its Garmin glance through `Complications.exitTo`, the way Garmin's own faces open their complications (`DailyDashDelegate.mc`):

| Hold | Opens |
| --- | --- |
| Steps gauge, step goal, steps icon and count | Steps |
| Fire icon / calories, calories gauge | Calories |
| Battery icon and days at 6 o'clock | Battery |
| Body battery under the date | Body Battery |
| Recovery ring and hours | Recovery time |
| Weather icon, high/low temperatures | Weather |
| Date, weekday strip | Calendar (next events) |
| Notifications bubble and count at 9 o'clock | Notifications |
| Sunrise/sunset at 3 o'clock | Sunrise or Sunset |

The time and the model name have no Garmin details, so holds there (and anywhere else) are left to the watch, e.g. its watch face menu. Holds only count while the full face is showing, not in always-on. The text rows' areas are measured when they're drawn; the gauges and curved labels use bands along the bezel (`DailyDashView.areaAt`). If a watch lacks one of these glances, the hold falls back to the watch's default. The manifest requests the `ComplicationSubscriber` permission for this; the simulator confirms each launch with a "<name> launched" screen.

## Model name

Watch faces can only read the hardware part number, so `resources/jsonData/device_names.json` maps every supported part number to a short model name. After adding products to `manifest.xml`, regenerate it:

```powershell
.\tools\Update-DeviceNames.ps1
```

Garmin's app review guidelines warn against using brand names without permission, so reviewers may ask for the model name to be removed before publishing.

## Languages

Weekday initials and month names come from the watch's language, and the icons need no translation, so the face has no text of its own to translate.

The fire icon is `resources/drawables/fire.png`, a square image the resource compiler scales to 6 % of each watch's screen (`drawables.xml`). Watch fonts have no color emoji, so it is a bitmap rather than a 🔥 character.

## Build and run

Requires Connect IQ SDK 9.3+ (fēnix 9 uses API 6.0), Java 17 and the developer key in `..\..\keys\developer_key.der`.

```powershell
.\build.ps1                                # debug build + run on fēnix 9 Pro 47mm in the simulator
.\build.ps1 -Task build                    # release build for your watch: bin\DailyDash-fenix9pro47mm.prg
.\build.ps1 -Task build -Device fr965      # same for another model (product ids in manifest.xml)
.\build.ps1 -Task test                      # unit tests (source/*Test.mc) in the simulator
.\build.ps1 -Task package                  # store package: bin\DailyDash.iq (98 round devices)
```

In VS Code (Monkey C extension), the workspace settings already point at the key and this jungle file.

## Install on your watch

Build a release for your model (`.\build.ps1 -Task build -Device fenix9pro47mm`), connect the watch over USB and copy `bin\DailyDash-fenix9pro47mm.prg` to `GARMIN\APPS`. Unplug the watch to install it, then pick DailyDash in the watch-face menu.

Updates install the same way: the watch replaces the installed version because the app id in `manifest.xml` matches. Once a file is installed the watch removes it from `GARMIN\APPS`, so an empty folder there is normal.

## Publish to the Connect IQ Store

1. Sign in at <https://developer.garmin.com/connect-iq/> with your Garmin account and accept the developer agreement.
2. Install the `.prg` on your own watch first (above) and live with it for a day.
3. Run `.\build.ps1 -Task package` to build `bin\DailyDash.iq`.
4. Upload it at <https://apps.garmin.com/developer/upload>: pick the Watch Faces category and add a version (e.g. `1.0.0`), description and screenshots (simulator: File > Save Screen Capture). Check that the name "DailyDash" isn't taken.
5. Garmin reviews submissions, normally within 72 hours, and emails the result. Until then you can preview and install it from your developer account. To stage a private test version first, upload it as a beta app, which needs a separate app id in `manifest.xml`.

For updates, upload a new `.iq` with a higher version. Keep a private backup of `keys\developer_key.der`: store updates must be signed with the same key, and it must never be committed (it is in `.gitignore`).
