"""Generates the project files of every dashboard face from FACES below: manifest (own app
id), jungle, app class, strings, bitmap fonts and launcher icon. Each face's layout lives in
its hand-written source/<Class>View.mc, which this script never touches.

    python Shared/tools/make_faces.py            # all faces
    python Shared/tools/make_faces.py Rosso      # one face
"""
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(__file__))
from make_font import CJK_FIRST, LABEL_CHARS, build  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
FONTS = os.path.join(ROOT, "Shared", "fonts")
TIME_CHARS = "0123456789:"
# Printable ASCII, Latin-1 letters (localized dates) and the box, arrow and cursor glyphs.
TERMINAL_CHARS = (
    "".join(chr(c) for c in range(0x20, 0x7F))
    + "".join(chr(c) for c in range(0xC0, 0x100) if c not in (0xD7, 0xF7))
    + "°─↑↓█"
)


def cjk_in(path):
    """The CJK characters a source file uses, so a face's font always has what its texts need."""
    if not os.path.exists(path):
        return ""
    with open(path, encoding="utf-8") as f:
        return "".join(sorted({c for c in f.read() if ord(c) >= CJK_FIRST}))


# Terminal in Chinese: ASCII, the symbols, and every Chinese character in its view.
TERMINAL_CN_SYMBOLS = "".join(chr(c) for c in range(0x20, 0x7F)) + "°─↑↓█"
TERMINAL_CN_CHARS = TERMINAL_CN_SYMBOLS + cjk_in(
    os.path.join(ROOT, "Faces", "TerminalCN", "source", "TerminalCNView.mc"))

# Pixel sizes are for a 454 x 454 screen (the fēnix 9 Pro 47mm): see SCREENS for the others. A
# font is (size, chars) or (size, chars, options): options override the face's weight and pass
# outline/full_line/cjk to make_font.build (cjk is the pixel size of the face's cjk_ttf
# characters). A face may add `sources` (extra source paths for the jungle), `cjk_ttf` and
# `icon_ttf` (font for the icon).
FACES = [
    dict(cls="BlackSeries", name="Black Series", id="59A0998E638D4A9C8BC541B7BCF2EF12",
         ttf="Michroma-Regular.ttf", weight=None, accent="#E10600", icon="BS",
         fonts=dict(Time=(66, TIME_CHARS), Label=(21, None), Small=(17, None))),
    dict(cls="MotorsportCluster", name="Motorsport Cluster", id="9E901A79CB94411493F1C06180D11517",
         ttf="SairaSemiCondensed-SemiBold.ttf", weight=None, accent="#FF6A00", icon="MC",
         fonts=dict(Big=(200, TIME_CHARS), Time=(104, TIME_CHARS), Label=(26, None), Small=(20, None))),
    dict(cls="VirtualCockpit", name="Virtual Cockpit", id="19A98AABD9594DE8940952755016DB7F",
         ttf="TitilliumWeb-SemiBold.ttf", weight=None, accent="#E5001C", icon="VC",
         fonts=dict(Time=(112, TIME_CHARS), Value=(36, None), Label=(22, None), Small=(16, None))),
    dict(cls="HotHatch", name="Hot Hatch", id="785D6FFCDDD04E3DB1EFAA9C139C2274",
         ttf="BarlowCondensed-SemiBold.ttf", weight=None, accent="#D50000", icon="HH",
         fonts=dict(Time=(170, TIME_CHARS), Label=(28, None), Small=(22, None))),
    dict(cls="FiveDials", name="Five Dials", id="CA912F45047F45989A145F2413B3E4E4",
         ttf="Rajdhani-SemiBold.ttf", weight=None, accent="#FF5A00", icon="5D",
         fonts=dict(Time=(88, TIME_CHARS), Label=(24, None), Small=(18, None))),
    dict(cls="Rosso", name="Rosso", id="A9B9B0A9C0F94C60A0B92259DBADD0B2",
         ttf="Oxanium-VF.ttf", weight=700, accent="#FFD200", icon="R",
         fonts=dict(Time=(52, TIME_CHARS), Label=(24, None), Small=(18, None))),
    dict(cls="Hexa", name="Hexa", id="1633F18C36274E14906872228D4D94C5",
         ttf="Orbitron-VF.ttf", weight=800, accent="#FFB400", icon="HX",
         fonts=dict(Time=(84, TIME_CHARS), Label=(20, None), Small=(16, None))),
    dict(cls="Terminal", name="Terminal", id="E9A650CE13884717A418B18F508AC403",
         ttf="JetBrainsMono-VF.ttf", weight=400, accent="#39FF7A", icon=">_",
         fonts=dict(Time=(104, TIME_CHARS + "_", dict(weight=800)),
                    AodTime=(104, TIME_CHARS, dict(outline=2)),
                    Text=(20, TERMINAL_CHARS, dict(full_line=True)),
                    Small=(15, TERMINAL_CHARS, dict(full_line=True)))),
    dict(cls="TerminalCN", name="Terminal-CN", id="C4884C1AF8284471823652D8E140B91C",
         ttf="JetBrainsMono-VF.ttf", weight=400, accent="#39FF7A", icon="终端",
         icon_ttf="NotoSansSC-VF.ttf", cjk_ttf="NotoSansSC-VF.ttf",
         sources=["../Terminal/source/TerminalView.mc"],
         fonts=dict(Time=(104, TIME_CHARS + "_", dict(weight=800)),
                    AodTime=(104, TIME_CHARS, dict(outline=2)),
                    Text=(20, TERMINAL_CN_CHARS, dict(full_line=True, cjk=22)),
                    Small=(15, TERMINAL_CN_SYMBOLS, dict(full_line=True)))),
]

# The round AMOLED watches the faces are made for, by screen size in pixels. The layouts scale
# with the screen but bitmap fonts don't, so the base `resources` hold the fonts for the 454 px
# design and every other size gets its own scaled set in resources-round-<n>x<n>, which Connect
# IQ uses for exactly the watches of that size. MIP and rectangular watches aren't covered.
DESIGN_SIZE = 454
SCREENS = {
    454: ["approachs7047mm", "d2mach2", "descentmk351mm", "epix2pro51mm", "fenix847mm",
          "fenix8pro47mm", "fenix947mm", "fenix9pro47mm", "fr57047mm", "fr965", "fr970",
          "venu3", "venu445mm"],
    466: ["fenix9pro51mm"],
    416: ["d2airx10", "d2mach1", "epix2", "epix2pro47mm", "fenix843mm", "fenix943mm",
          "fenix9pro43mm", "fenixe", "fr265", "instinct3amoled50mm", "venu2", "venu2plus"],
    390: ["approachs50", "approachs7042mm", "d2air", "descentg2", "descentmk343mm",
          "epix2pro42mm", "fr165", "fr165m", "fr57042mm", "instinct3amoled45mm",
          "instinctcrossoveramoled", "marq2", "marq2aviator", "venu", "venu3s", "venu441mm",
          "venud", "vivoactive5", "vivoactive6"],
    360: ["fr265s", "venu2s"],
}
PRODUCTS = sorted(p for ids in SCREENS.values() for p in ids)


def languages():
    with open(os.path.join(ROOT, "Faces", "DailyDash", "manifest.xml"), encoding="utf-8") as f:
        return re.findall(r"<iq:language>\w+</iq:language>", f.read())


def write(path, content):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(content)


def icon(face, path):
    size = 70
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse((1, 1, size - 2, size - 2), fill=(0, 0, 0, 255))
    d.arc((4, 4, size - 5, size - 5), 135, 405, fill=face["accent"], width=5)
    font = ImageFont.truetype(os.path.join(FONTS, face.get("icon_ttf", face["ttf"])),
                              26 if len(face["icon"]) > 1 else 34)
    if face["weight"]:
        try:
            font.set_variation_by_axes([face["weight"]])
        except OSError:
            pass
    d.text((size / 2, size / 2 + 1), face["icon"], font=font, fill="white", anchor="mm")
    img.save(path)


def scaled(value, scale):
    """A pixel size times the screen scale, at least 1 px while it's not 0."""
    return max(1, round(value * scale)) if value else 0


def font_set(face, folder, scale):
    """Writes the face's bitmap fonts and fonts.xml into `folder`, every size times `scale`."""
    entries = []
    for fid, spec in face["fonts"].items():
        px, chars = spec[0], spec[1]
        opts = spec[2] if len(spec) > 2 else {}
        name = fid.lower()
        cjk = (os.path.join(FONTS, face["cjk_ttf"]), scaled(opts["cjk"], scale)) if "cjk" in opts else None
        build(os.path.join(FONTS, face["ttf"]), scaled(px, scale), os.path.join(folder, name),
              chars or LABEL_CHARS, tabular=True, weight=opts.get("weight", face["weight"]),
              outline=scaled(opts.get("outline", 0), scale), full_line=opts.get("full_line", False),
              cjk=cjk)
        entries.append(f'    <font id="{fid}" filename="{name}.fnt" antialias="true" />')
    write(os.path.join(folder, "fonts.xml"), "<fonts>\n" + "\n".join(entries) + "\n</fonts>\n")


def generate(face):
    cls = face["cls"]
    base = os.path.join(ROOT, "Faces", cls)
    res = os.path.join(base, "resources")
    products = "\n".join('            <iq:product id="%s"/>' % p for p in PRODUCTS)
    langs = "\n".join("            " + l for l in languages())
    write(os.path.join(base, "manifest.xml"), f"""<?xml version="1.0"?>
<iq:manifest version="3" xmlns:iq="http://www.garmin.com/xml/connectiq">
    <iq:application id="{face['id']}" type="watchface" name="@Strings.AppName"
        entry="{cls}App" launcherIcon="@Drawables.LauncherIcon" minApiLevel="3.2.0">
        <iq:products>
{products}
        </iq:products>
        <iq:permissions>
            <iq:uses-permission id="UserProfile"/>
            <iq:uses-permission id="ComplicationSubscriber"/>
            <iq:uses-permission id="SensorHistory"/>
        </iq:permissions>
        <iq:languages>
{langs}
        </iq:languages>
        <iq:barrels/>
    </iq:application>
</iq:manifest>
""")
    sources = "".join(";" + s for s in face.get("sources", []))
    write(os.path.join(base, "monkey.jungle"), f"""project.manifest = manifest.xml
base.sourcePath = source;../../Shared/source{sources}
base.excludeAnnotations = demo
""")
    write(os.path.join(base, "source", cls + "App.mc"), f"""import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class {cls}App extends Application.AppBase {{

    function initialize() {{
        AppBase.initialize();
    }}

    function getInitialView() as [Views] or [Views, InputDelegates] {{
        var view = new {cls}View();
        return [view, new DashDelegate(view)];
    }}
}}
""")
    write(os.path.join(res, "strings", "strings.xml"), f"""<strings>
    <string id="AppName">{face['name']}</string>
</strings>
""")
    write(os.path.join(res, "drawables", "drawables.xml"), """<drawables>
    <bitmap id="LauncherIcon" filename="launcher_icon.png" />
</drawables>
""")
    icon(face, os.path.join(res, "drawables", "launcher_icon.png"))

    font_set(face, os.path.join(res, "fonts"), 1.0)
    for size in SCREENS:
        if size != DESIGN_SIZE:
            font_set(face, os.path.join(base, f"resources-round-{size}x{size}", "fonts"), size / DESIGN_SIZE)
    print("generated", cls)


if __name__ == "__main__":
    wanted = set(sys.argv[1:])
    for face in FACES:
        if not wanted or face["cls"] in wanted:
            generate(face)
