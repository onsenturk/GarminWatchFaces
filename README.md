# Garmin watch faces

Ten free watch faces for Garmin Connect IQ watches: seven styled after sports-car instrument clusters, a shell-session face in English and in Chinese, and a battery-friendly everyday face.

If you like them, a tip is appreciated:

<a href="https://buymeacoffee.com/senturk"><img src="https://img.buymeacoffee.com/button-api/?text=Buy%20me%20a%20coffee&emoji=%E2%98%95&slug=senturk&button_colour=FFDD00&font_colour=000000&font_family=Cookie&outline_colour=000000&coffee_colour=ffffff" alt="Buy me a coffee" height="50"></a>

<table>
  <tr>
    <td align="center"><img src="Store/BlackSeries/screenshot.png" width="170" alt="Black Series"><br><b>Black Series</b></td>
    <td align="center"><img src="Store/MotorsportCluster/screenshot.png" width="170" alt="Motorsport Cluster"><br><b>Motorsport Cluster</b></td>
    <td align="center"><img src="Store/VirtualCockpit/screenshot.png" width="170" alt="Virtual Cockpit"><br><b>Virtual Cockpit</b></td>
    <td align="center"><img src="Store/HotHatch/screenshot.png" width="170" alt="Hot Hatch"><br><b>Hot Hatch</b></td>
    <td align="center"><img src="Store/FiveDials/screenshot.png" width="170" alt="Five Dials"><br><b>Five Dials</b></td>
  </tr>
  <tr>
    <td align="center"><img src="Store/Rosso/screenshot.png" width="170" alt="Rosso"><br><b>Rosso</b></td>
    <td align="center"><img src="Store/Hexa/screenshot.png" width="170" alt="Hexa"><br><b>Hexa</b></td>
    <td align="center"><img src="Store/Terminal/screenshot.png" width="170" alt="GarminCLI"><br><b>GarminCLI</b></td>
    <td align="center"><img src="Store/TerminalCN/screenshot.png" width="170" alt="GarminCLI-CN"><br><b>GarminCLI-CN</b></td>
    <td align="center"><img src="Store/DailyDash/screenshot.png" width="170" alt="DailyDash"><br><b>DailyDash</b></td>
  </tr>
</table>

| Folder | Store name | Style |
| --- | --- | --- |
| `BlackSeries` | Black Series | Analog performance tachometer, silver on black |
| `MotorsportCluster` | Motorsport Cluster | Digital cluster with shift lights |
| `VirtualCockpit` | Virtual Cockpit | Two round digital dials |
| `HotHatch` | Hot Hatch | Red and black with a segment tach bar |
| `FiveDials` | Five Dials | Five round instruments |
| `Rosso` | Rosso | Yellow tachometer |
| `Hexa` | Hexa | Angular segments and hexagons |
| `Terminal` | GarminCLI | Shell session, green on black |
| `TerminalCN` | GarminCLI-CN | The same shell session in Simplified Chinese |
| `DailyDash` | DailyDash | Battery-friendly everyday face in the style of the stock fēnix faces |

The first nine are generated from one shared core (`Shared/`) and run on 47 round AMOLED watch models: fēnix, epix, Forerunner, Venu, vívoactive, Instinct, MARQ, Descent, Approach and D2. `DailyDash` is hand-written and covers 98 products, MIP watches included. The face details, the device list and the font pipeline are in [Faces/README.md](Faces/README.md) and [Faces/DailyDash/README.md](Faces/DailyDash/README.md).

## Get them

Search for the store name in the Connect IQ app on your phone, or build a face yourself and copy it to the watch (see [Install on your watch](Faces/README.md#install-on-your-watch)).

## Build from source

You need:

- the [Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/) with the device files downloaded in the SDK Manager (the build reads the SDK path from `%APPDATA%\Garmin\ConnectIQ\current-sdk.cfg`),
- Windows PowerShell,
- Python 3 with Pillow (`pip install pillow`), only to regenerate the faces,
- a developer key at `keys\developer_key.der`. The key is private and not part of this repository; create your own with the Connect IQ command **Monkey C: Generate a Developer Key** in VS Code, or with OpenSSL:

```powershell
openssl genrsa -out developer_key.pem 4096
openssl pkcs8 -topk8 -inform PEM -outform DER -in developer_key.pem -out developer_key.der -nocrypt
```

Then, from the `Faces` folder:

```powershell
python ..\Shared\tools\make_faces.py                 # regenerate the nine dashboard faces
.\build.ps1 -Face Rosso -Task build                  # release build for one watch (fēnix 9 Pro 47mm by default)
.\build.ps1 -Face Rosso -Task package                # store package for every supported watch: Rosso\bin\Rosso.iq
```

Keep a private backup of the key: Connect IQ Store updates must be signed with the same key as the first upload.

## Repository layout

| Folder | Contents |
| --- | --- |
| `Faces/` | One Connect IQ project per face, plus `build.ps1` |
| `Shared/` | Shared source, the generator (`tools/`) and the open-licensed fonts (`fonts/`) |
| `Store/` | Store listing assets per face: `description.txt`, `icon.png` (500 × 500) and `screenshot.png` (454 × 454) |
| `Mockups/` | HTML and PNG mock-ups of the terminal face from the design phase |

## License

The source code is released under the [MIT License](LICENSE). The fonts in `Shared/fonts` (Michroma, Saira Semi Condensed, Titillium Web, Barlow Condensed, Rajdhani, Oxanium, Orbitron, JetBrains Mono and Noto Sans SC, all from [Google Fonts](https://github.com/google/fonts)) are under the SIL Open Font License 1.1; each license text sits next to its font.

## Trademarks

Not affiliated with or endorsed by Garmin. Garmin, Connect IQ, fēnix, epix, Forerunner, Venu, vívoactive, Instinct, MARQ, Descent, Approach and D2 are trademarks of Garmin Ltd. or its subsidiaries.
