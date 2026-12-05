# patchwork

> **AI-assisted project.** This codebase was created with [Claude](https://claude.com/claude-code)
> (Anthropic), directed and reviewed by a human author. In Resolume on macOS it's only been
> driven through Arena's REST API: v0.1.1 loads in Arena 7.29, and its six presets are listed,
> recalled exactly and drawn there as stills on a test picture, never watched moving. On
> Windows, a build of v0.1.0 loads, registers and renders in Resolume Arena 7.27.1 with all 53
> of its controls as declared, on software rendering; v0.1.1 on Windows: Arena 7.27.1 on win-lab (Mesa llvmpipe) loaded it with every control as declared and listed and recalled all 6 presets exactly; the gate passed 9 checks and failed none.
> Everything else is measured by an offline harness that drives the real plugin class in a
> headless GL context, along with fifteen negative controls and seven one-character mutants to
> show the checks can fail. The full rundown is under [Status](#status).

A faulty LED wall for [Resolume](https://resolume.com) Arena and Avenue, as an FFGL effect. It
builds the wall the way real ones are built, a few hundred cabinets on a daisy-chained cable, and
then lets any stage of that chain fail: cabinets a shade off from each other, zebra-striped
modules, everything after a cable break gone dark, the same three tiles repeated down the snake.
The wall from the bottom of the rental pile, basically.

The [project page](https://stoatworks-labs.com/software/patchwork/) has the downloads, the [user guide](https://stoatworks-labs.com/software/patchwork/guide/) and the video.

![A kaleidoscope clip on a failing LED wall: cabinets a shade off in brightness and colour, dark seams, zebra-striped modules, dead cabinets, three bright tiles from the centre repeated along the cable's snake, and the bottom rows downstream of a cable break showing the receiving cards' red test pattern](docs/hero.png)

<sub>One frame, rendered by `pwtest`, the offline harness, rather than captured from
Resolume. It's Resolume's bundled `IntoTheGlow_02` on the defaults (60 x 60 LED cabinets at
two pixels an LED), with three cabinets from the middle of the cable repeated along the
next 14, more zebra, colour spread and seams, and the cable broken near its end (Lost
Signal: Test Pattern).</sub>

<!-- downloads:start -->

## Download

**[v0.1.1](https://github.com/stoatworks-labs/patchwork/releases/tag/v0.1.1)** — prebuilt for macOS and Windows. Pick your platform:

<details>
<summary><b>macOS</b> — Universal (Apple Silicon + Intel)</summary>

| Build | Download | Size |
| --- | --- | --- |
| Universal (Apple Silicon + Intel) · .dmg disk image | [`patchwork-0.1.1-macos-universal.dmg`](https://github.com/stoatworks-labs/patchwork/releases/download/v0.1.1/patchwork-0.1.1-macos-universal.dmg) | 280 KB |
| Universal (Apple Silicon + Intel) · .zip archive | [`patchwork-macos-universal.zip`](https://github.com/stoatworks-labs/patchwork/releases/latest/download/patchwork-macos-universal.zip) | 229 KB |

</details>

<details>
<summary><b>Windows</b> — x64</summary>

| Build | Download | Size |
| --- | --- | --- |
| x64 · .exe installer | [`patchwork-0.1.1-windows-x86_64-setup.exe`](https://github.com/stoatworks-labs/patchwork/releases/download/v0.1.1/patchwork-0.1.1-windows-x86_64-setup.exe) | 274 KB |
| x64 · .zip archive | [`patchwork-windows-x86_64.zip`](https://github.com/stoatworks-labs/patchwork/releases/latest/download/patchwork-windows-x86_64.zip) | 145 KB |

</details>

All builds, checksums and release notes: [github.com/stoatworks-labs/patchwork/releases](https://github.com/stoatworks-labs/patchwork/releases).

macOS builds are signed and notarised and open normally. The Windows builds are unsigned, so SmartScreen warns once.

<!-- downloads:end -->

## The one idea

An LED wall is a few hundred small displays on a daisy chain, doing their best to look like one.

A processor cuts the picture into cabinet-sized rectangles and sends them down a
cable that snakes from cabinet to cabinet. Each cabinet's receiving card picks out its
rectangle by its place on the chain, applies its own calibration table, and drives
its modules one scan line at a time through an address decoder and a row of
shift-register driver chips.

**Every failure an operator sees is one stage of that chain lying.** The plugin builds
the chain and lets any stage of it fail:

| stage | the lie | what you see |
| --- | --- | --- |
| processor map | the map repeats every N cabinets | N tiles' content repeated along the cable — and moving along it |
| cable | broken after cabinet b | every cabinet downstream black, frozen, a test pattern or garbage |
| cable | crossed; a cabinet hung upside down | two tiles swapped; a tile turned 180° |
| receiving card | buffers late | tiles lag; a cut in the clip ripples down the chain |
| receiving card | loses its signal | its own fallback: black, the last frame, a test pattern, garbage |
| calibration | tables from another batch | the patchwork: cabinets and modules a shade off |
| mechanics | gaps between cabinets | dark (or bright) seams |
| supply | over current | bright cabinets dim, or trip and blink |
| LEDs | hot | red droops first, so a long-held bright cabinet drifts cyan |
| address decoder | one line stuck | **zebra stripes** |
| row driver | one address dead | pinstripes every S rows |
| column driver | data chain broken at a chip | one colour gone from a 16-column boundary on |
| shift clock | a missed clock | a module's content slipped sideways |
| LED | dead; stuck | black dots; one colour stuck full on |

## What falls out

None of this is drawn on. Each one is a stage of the chain misbehaving with the picture it's given:

- **The patchwork.** `Batches` K draws K calibration tables and deals them out to the
  cabinets, and each module adds its own on top. A full-white clip shows it worst, which
  is why every gain is at most 1: nothing gets to clip the evidence away.
- **The repeat, along a virtual line.** The line is the cable. `Repeat Tiles` N
  takes N cabinets' content from `Repeat From` along the chain and repeats it over
  `Repeat Reach` of the rest. `Repeat Motion` moves it: **Step** a whole cabinet at a
  time, **Scroll** an LED at a time, **Ping-Pong**, **Random**. Because the line is a
  snake, alternate rows run opposite ways and the content turns the corner at the end
  of every row. It's a mapping fault, so a card always shows a rectangle of the source
  the right way round, never mirrored.
- **Breaks follow the cable.** A break loses everything downstream of it, which on a
  snake is a ragged-edged block from the middle of a row onwards. `Tiles Per Port`
  splits the wall into several chains, each with its own luck, and `Intermittent` makes
  a bad connector flicker in and out.
- **A cut ripples.** `Hop Delay` buffers a fraction of a frame per hop, so a hard
  cut in the clip sweeps down the snake; `Lag Tiles` makes a few cards late at random.
- **Zebra stripes move light rather than lose it.** A stuck address line leaves half
  the rows unselected and selects the other half twice, so the lit rows show the sum
  of two rows' data and the module's mean stays the same. `Zebra Width` picks the line
  (stripes of 1–16 rows); a 1/1 static-drive module has no address lines, so it can't
  zebra; `Floating` flickers.
- **The supply listens to the content.** `PSU Limit` caps each cabinet's mean drive.
  `Dim` sags a bright cabinet down to the cap, and `Hiccup` trips it off for 0.27 s and
  lets it blink back, so a white flash knocks out the bright cabinets and only those.
- **Heat is slow and red.** With `Heat` up, each cabinet's temperature follows its own
  drive with time constant `Heat Time`. Red loses light about three times faster than
  green and six times faster than blue, so a bright logo held for a minute leaves a
  cyan ghost of its cabinets after it's gone.

`Fill 1` with every fault, spread and process at zero gives you back the clip, byte for byte.

[![Patchwork — a faulty LED wall, for Resolume](docs/video-thumb.png)](https://www.youtube.com/watch?v=UCtfAbSm1sI)

*[Watch it](https://www.youtube.com/watch?v=UCtfAbSm1sI) (62 seconds): the defaults' patchwork,
three batches of cabinets, three cabinets repeated along the cable and scrolling the opposite
way on every other row of the snake, then stepping and jumping, a cut rippling down the chain, a
broken cable whose downstream cards hold, show their test pattern and then garbage, zebra stripes
stuck and floating, supplies tripping on flashes, and the module and LED faults close up. It's
all the plugin's own output. An FFGL plugin doesn't have a window to film, so the footage comes
from this repo's offline harness (`pwtest --pipe`, driven by a cue sheet) rather than a screen,
and the clips are Resolume's bundled demo media.*

## Controls

| Group | |
| --- | --- |
| **Wall** | LED Pitch (1–16 pixels per LED), Fill (the lit fraction of each LED), Tile W, Tile H (LEDs per cabinet), Modules X, Modules Y (per cabinet), Scan (1/1 … 1/32). |
| **Chain** | Route (Row Snake, Column Snake, Rows, Columns), Start Corner, Tiles Per Port (0 = one chain). |
| **Calibration** | Tile Spread, Module Spread, Colour Spread, Batches (0 = every cabinet its own), Seams, Heat, Heat Time (1–600 s). |
| **Repeat** | Repeat Tiles (0 = off), Repeat From, Repeat Reach, Repeat Motion (Hold, Step, Scroll, Ping-Pong, Random), Repeat Speed (±8 cabinets/s). |
| **Mapping** | Swapped Tiles, Flipped Tiles, Hop Delay (0–2 frames per hop), Lag Tiles, Lag Frames. |
| **Signal** | Chain Break, Intermittent, Dropouts, Dropout Time (0.05–5 s), Lost Signal (Black, Hold, Test Pattern, Garbage). |
| **Power** | Dead Tiles, Flicker Tiles, Flicker Rate (0.5–30 Hz), PSU Limit, PSU Mode (Dim, Hiccup). |
| **Modules** | Dead Modules, Zebra, Zebra Width (Random, 1–16 rows), Zebra Mode (Stuck, Floating), Dead Rows, Colour Loss, Shifted. |
| **LEDs** | Dead LEDs, Stuck LEDs. |
| **Output** | Fault Seed, Mix. |

The rates are probabilities per cabinet, module, chain or LED. A seed fails the same
cabinets every time. Only Dropouts, Flicker, Intermittent and Floating zebra are
processes in time, and the heat and the hiccup have memory. The defaults are a rental
wall after a hard season: every cabinet a bit off, a couple dead, a few modules
striped, pinstriped, missing a colour or slipped, and the odd cabinet dropping out. The
repeat is off by default, because it's something you'd choose rather than a fault you'd leave in.

## Presets in Resolume's preset menu

From v0.1.1, Resolume's own preset menu (the dropdown at the top of the effect's
panel) has six presets for SW Patchwork. Patchwork has no Preset control, so all six
are Arena-only:

- **Rental Wall**: the defaults. Every cabinet a bit off, a couple dead, a few modules
  striped, pinstriped, missing a colour or slipped, and the odd cabinet dropping out.
- **Perfect Wall**: no spreads, no seams and no faults: the clip at the wall's LED
  pitch, as a wall straight out of calibration would show it.
- **Frozen Break**: the defaults with the cable broken (Chain Break 1) and Lost Signal
  on Hold, so everything downstream of the break freezes on the last frame it got. On
  a still picture it looks like the defaults; it only shows on moving footage.
- **Cut Ripple and Late Cards**: Hop Delay 1 frame a hop (0.5 on the slider), Lag
  Tiles 0.25 and Lag Frames 12, so a cut ripples down the cable and a quarter of the
  cards run up to 12 frames late.
- **Scrolling Repeat**: Repeat Tiles 3 from 0.45 along the cable, scrolling at one
  cabinet a second.
- **Hot and Tripping**: Heat at full with a Heat Time of 2 s, and PSU Limit 0.26 on
  the slider (a 30% cap) on Hiccup: bright cabinets drift cyan within seconds, and
  trip.

`presets/arena.json` has the exact names and values; the
[user guide](docs/USER-GUIDE.md) says what each control does.

There's nothing to install: the first time Arena or Avenue loads Patchwork, it
writes them into `Documents/Resolume Arena/Presets/Video Effects/SW Patchwork/`
(Avenue's own folders in Avenue) before Resolume reads that folder. Loaded anywhere
but Resolume, it writes nothing. No preset touches the cabinet or the cabling (LED
Pitch, Tile W, Tile H, Modules X, Modules Y, Scan, Route, Start Corner, Tiles Per
Port), Fault Seed, Mix or Arena's Opacity. Each sets every other control, so a
control always comes with the one that enables it (Lost Signal with Chain Break,
PSU Mode with PSU Limit, Lag Frames with Lag Tiles). Patchwork only
replaces a preset it wrote and you haven't changed: edit one and yours stays,
delete one and it stays gone. Delete the `SW Patchwork` folder to get them all
back, or set `STOATWORKS_ARENA_PRESETS=off` to stop it writing anything.

## Status

**v0.1.1, and still early days.** v0.1.0 came out on 6 October 2026. v0.1.1 adds
the presets above, and:

- Every view shows the same wall, at the right speed. Resolume draws each moment
  more than once (its preview, its output, its thumbnails), and each extra draw
  used to step the effect's clock, so Hop Delay, Lag Tiles, Garbage, Floating zebra,
  the heat and Hiccup ran two to three times too fast, and the preview and the
  output could differ. A repeated draw now moves nothing.
- No jump a few frames in. When Patchwork moves from its own steady clock onto
  Resolume's, it used to step a quarter of a second into the heat and the repeat's
  motion at that moment.
- Sweeping Hop Delay or Lag Tiles through 0 (from an LFO, audio or a cue) no longer
  drops the ripple and stalls a frame. The ring of past frames is kept for 120
  frames after both reach 0; before, each pass through 0 reallocated up to 256 MB
  and restarted the ripple from empty (at 1080p and LED Pitch 1 that frame took
  5.52 ms against 1.16 ms steady; at 4K 7.95 against 3.88).
- An OpenGL error Resolume left pending no longer turns the delays off. It read as
  the ring failing to allocate, and a 256 MB allocation was retried every frame.
- It gives Resolume's OpenGL state back exactly as it found it, on loading as on
  every frame. Loading used to change three of Resolume's bindings (a vertex
  array, an array buffer and an array texture) and not put them back.
- Creating the effect no longer runs a shell command (2,989 µs, now 21 µs), and the
  log works whatever your home folder's name contains (a quote used to stop it).
  The log folder is made when the effect first sets up its graphics. Inside
  Resolume, the first one created also writes the presets above, and logs it.

**macOS, v0.1.1 in Resolume Arena 7.29**: Resolume has only driven it through its
REST API. It loads, and every one of the six presets is listed under SW Patchwork
and recalls exactly the values `presets/arena.json` asks for, read back through the
API. Each was drawn there as a still on a test picture; none was watched moving, so
the faults that live in time (and the fixes above) are proven by the harness, not
in Resolume.

### Measured offline, on macOS

`tools/verify.sh` passes on this Mac (Apple Silicon, macOS 26) against a fresh
universal Release build. It runs every check at **two rasters**, 1280×720 and 320×180,
and again on **Apple's software renderer** at 320×180. From v0.1.1 it also runs the
checks with state across frames again as Resolume clocks a plugin: SetTime in
milliseconds from a clock 499,217,000 ms old, the unit left to the plugin's vote,
every instant drawn three times. Here's what it shows:

| check | result |
| --- | --- |
| `--identity` | no faults: worst \|out − clip\| **0.000486**, under one half-float ULP (0.000489), **0 of 3,686,400 bytes** differ at 720p; at LED Pitch 2 and 3 every pixel is its LED's box mean to **0.000488** (pitch 3 divides neither raster, so the edge LEDs' partial boxes are covered) |
| `--tiles` | Tile Spread and Module Spread are constant inside every cabinet and module (**0 changes**) and change across **100%** of boundaries (12,880 and 34,960 pairs at 720p), with modules at uneven `floor( m T / M )` boundaries |
| `--batches` | Batches 1, 3, 5 give exactly **1, 3, 5** cabinet colours over 60 cabinets; Batches 0 gives **60** |
| `--zebra` | every stuck bit (stripes of 1, 2, 4, 8 rows, at 1/16 and 1/4 scan): dark rows black and lit rows the sum of a row and its partner to **0.000586**, the module mean kept to **0.000195**; a bit past the scan ratio clamps; 1/1 shows no stripes |
| `--chain` | for all 4 routes × 4 corners × 1 or 4 chains, a cut reaches chain position *i* on frame cut + *i* exactly (**0 of 20** cabinets off); a snake's measured order has **0** non-adjacent steps; a break loses a suffix of every chain (**0** live cabinets downstream of a lost one, 3 seeds) |
| `--repeat` | Hold, Step, Scroll (both signs), Ping-Pong and Random, on row and column snakes and rasters from every corner, with uneven chains: **0 bytes wrong** against the map-offset model; on a row snake scrolling at 1 cabinet/s, row 0 moves **+13** LEDs and row 1 **−13** in 6 frames |
| `--hold` | over 90 frames each a different level, **1,730** lost cabinet-frames (runs up to 30 frames), **0** showing anything but the last frame the card received — which cabinets are lost is measured from a twin rig under Black, not re-derived |
| `--heat` | heating on white: \|H − (1 − e^(−t/τ))\| **1.0e-7** over 241 frames; cooling from H 0.8647: **1.2e-7**; red, green, blue droop 1 : 0.3 : 0.15 to a half-float ULP |
| `--psu` | Dim at 0.5: every cabinet over it lands on 0.5 to **0.000195**, those under it untouched; Hiccup on at frames 17, 35, 53, 71 at 60 fps (every **18** = ⌈0.27 × 60⌉ + 1) and every **15** at 50 fps |
| `--leds` | Dead and Stuck at 5%: **0.0500** and **0.0503** of 921,600 LEDs (4σ = 0.0009) |
| `--resize` | 1280×720 for 30 frames then 640×360 for 3, against a fresh 640×360: **0 bytes** differ (a break under Hold, the ring live) |
| `--state` | from a default host and a dirty one (textures on units 0 to 3, array textures on 0 to 2, unit 2 active, its own program, vertex array, array buffer and read framebuffer, blend with its own function and equation, scissor, depth test and culling on, alpha writes off, a GL error left pending), through InitGL, five draws with a new raster at the fourth, and DeInitGL: **0** items left changed, the ring still allocates (32 layers) and the picture is the default host's. v0.1.0's code left 38 changed, InitGL's vertex array, array buffer and array texture among them, had no ring, and drew a different picture |
| `--ring` | from v0.1.1: Hop Delay 1 frame a hop and Lag Tiles 0.3, both at 0 for three frames and back: **0** of the 27 frames after differ from a twin that kept them (v0.1.0: 19), and the three between are a delay-free twin's; with both down, the ring is still held (32 layers) the frame after and released 150 frames later |
| `--clock` | from v0.1.1: Resolume's clock (ms from 499,217,000) and a seconds host, the unit left to the vote, each instant drawn once and three times: the repeat's phase is every instant's own time to **7.4e-11** of a tile, and the heat the one-pole's after 40 instants (v0.1.0: up to 0.235 tiles off, and heat 0.357 against 0.277) |
| `--construct` | from v0.1.1: the process's first constructor takes **21 µs** (bound 1 ms; v0.1.0: 2,989 µs) and doesn't make the log folder, whose path has a quote in it; InitGL makes it and the log is there (v0.1.0: no log) |
| Resolume's clock | from v0.1.1: `--chain`, `--repeat`, `--hold`, `--heat`, `--psu`, `--resize` and `--ring` pass again with `--ms --repeat 3` (v0.1.0's code: `--chain` failed 64 of 70, `--heat` 2 of 4 at 0.0865 off the one-pole, `--psu` 4 of 6 with Hiccup never on) |
| repeat draws | from v0.1.1: six settings (Hop Delay and Lag Tiles; Garbage under a break with Floating zebra; Hiccup and heat; the repeat scrolling; dropouts under Hold; all of it on Resolume's clock), 40 frames drawn once and three times an instant: **byte for byte** the same (v0.1.0: 4 of 6 differed) |
| `--chain-law` | 4,032 layouts: every route a bijection with its inverse, every snake step to a neighbour along its travel direction or round a line end |
| `--motion-law` | the repeat's phase is integrated: a speed change mid-run never jumps it by more than one LED |
| `--negative` | **15** deliberately wrong models, **15** caught |
| mutation | **7** one-character mutants of the shipped GLSL and `Wall.cpp`, **7** caught (the zebra's partner one bit high, the repeat against the cable, a break losing the tiles before it, the heat chasing the wrong channel, the LED box not divided, Dim multiplying, the snake starting backwards) |
| `tools/sweep.py` | all **48** controls measurably change the picture |
| Arena presets | from v0.1.1: the preset XML compiled in is what `presets/arena.json` says (the preset kit's `build . --check`) |
| shaders | all 8 compile through `glslc`, not merely through Apple's driver |
| the bundle | universal (`x86_64 arm64`), exports `plugMain`, ad-hoc signs; `oxbow` reports `SW Patchwork` / `PW01` / `effect` and renders 120 frames through `plugMain` |

Render cost, as GPU time by `GL_TIME_ELAPSED` (the median of 60 frames after a warm-up, on a
GPU that was busy with other work too), at the defaults (LED Pitch 2):
**0.27 ms** at 720p, **0.46 ms** at 1080p and **1.40 ms** at 4K (8% of a 60 fps frame). At LED
Pitch 1 with the repeat, the delay ring and the hold all live, it's **0.43**, **0.92** and **3.63 ms**.
The ring of past frames is RGBA8 at LED resolution, up to 32 frames in 256 MB. It's
allocated while Hop Delay or Lag Tiles is up and, from v0.1.1, kept for 120 frames after
both are back at 0. These are v0.1.0's figures; v0.1.1's bench is the same within noise.
They're macOS figures only.

### Not established

**In Resolume on macOS it's only been driven through Arena's REST API** (above): it
loads, and its presets list, recall and draw as stills. Everything in the table was
compiled, rendered and measured offline against the real plugin class in a headless CGL
context, plus a load in `oxbow`. The v0.1.1 fixes are proven by the harness against the
way Resolume clocks a plugin, not watched in Arena. I haven't tested what the host's
clock does to the processes over a long session, how 48 controls in ten groups read in
Arena's inspector, or how the faults read to someone who runs real walls.

**Windows, in Resolume Arena 7.27.1** (win-lab, Mesa llvmpipe, no GPU, 2026-10-06): a
build of v0.1.0 loads from Extra Effects and registers as `SW Patchwork` / `PW01` /
effect. Arena lists 54 controls, its own Opacity and the 53 the plugin declares, and all
53 match the declaration in name, order, type, range and
default, it renders, and Arena's log stays clean, which is 9 of 9 of the fleet gate's checks.
45 controls moved the picture (48 under a precondition). Heat Time, Hop Delay, Lag Tiles
and Lag Frames were inconclusive, because the gate compares single frames of a still
picture, and a delay or a time constant of a still picture is the same picture;
`tools/sweep.py` proves all four on a moving card. Software rendering says nothing about
a GPU or about speed. v0.1.1 on Windows: Arena 7.27.1 on win-lab (Mesa llvmpipe) loaded it with every control as declared and listed and recalled all 6 presets exactly; the gate passed 9 checks and failed none.
The mechanisms are how real walls fail, but the rates, the test pattern and the garbage
aren't any vendor's. No OpenFX port (not in scope for 0.1.0 or 0.1.1).

The [user guide](docs/USER-GUIDE.md) goes through every control, what it does and why.

## Browser demo

**<https://patchwork-demo.stoatworks-labs.com/>** has every control, with the plugin's own
names, groups and defaults. The seven passes are the plugin's own GLSL, spliced unedited
into `demo/shaders.js` in the order `Assemble()` joins them
(`demo/tools/check_shaders.py`, run by `tools/verify.sh`, fails on a changed character or
a changed order). The CPU half (the controls, the wall's layout, the repeat's motion, the
time slots, the ring of past frames, the hold and the heat) is a JavaScript port in
`demo/plugin.js`, and **nothing checks that but a reader**. I compared it once with
`pwtest --pipe` on the same frames: nine settings of ten agreed byte for byte over 40 frames,
and the tenth in all but 2 pixels of 9.2 million, by one level. v0.1.1's rule for a repeated
draw (a redraw under Pause is the same instant again) and the ring's 120-frame grace are
ported by hand too, and that comparison hasn't been run again since. It runs on the page's
generated clips at the display's frame rate, so Hop Delay counts the browser's frames rather
than a composition's, and the integer controls are dropdowns. It's a demo rather than the
plugin, and the page says what it doesn't reproduce.

## Build

You'll need CMake 3.15+, a C++17 compiler and the FFGL SDK submodule.

```bash
git clone --recursive https://github.com/stoatworks-labs/patchwork
cd patchwork
cmake -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
cmake --install build     # into ~/Documents/Resolume Arena/Extra Effects
```

macOS builds are universal (Apple Silicon + Intel) by default; add
`-DCMAKE_OSX_ARCHITECTURES=arm64` for a quicker dev build. Windows needs GLEW via vcpkg.

## Building and testing

The offline harness renders the real plugin class headlessly, on a synthetic 60 fps
clock:

```bash
./build/pwtest --out /tmp/wall.png --size 1920x1080      # the test card
./build/pwtest --list                                    # every control, kind and default
./build/pwtest --identity --tiles --zebra                # each claim, measured
./build/pwtest --chain --repeat --hold --heat --psu
./build/pwtest --ring                                    # a delay through 0 keeps its past
./build/pwtest --clock                                   # Resolume's clock, the vote and the switch
./build/pwtest --state                                   # the host's GL state comes back
./build/pwtest --construct                               # on its own: the first constructor
./build/pwtest --chain --ms --repeat 3                   # any check as Resolume clocks it
./build/pwtest --negative                                # and the checks can fail
./build/pwtest --bench                                   # 720p through 4K
python3 tools/sweep.py                                   # no control is silently dead
tools/verify.sh                                          # all of it, on a fresh universal build
```

Every check takes `--size`, so run it at 320×180 as well as the raster you care about.
Footage goes through the real shaders with `--pipe`, in the fleet's frame format:

```bash
ffmpeg -i in.mov -vf fps=60 -f rawvideo -pix_fmt rgba -s 1920x1080 - \
  | ./build/pwtest --pipe --size 1920x1080 --script cues.txt \
  | ffmpeg -f rawvideo -pix_fmt rgba -s 1920x1080 -r 60 -i - out.mp4
```

`--repeat N` draws every frame N times at the same host time, as Resolume does, and `--ms`
sends the host's clock in milliseconds and leaves the unit to the plugin's vote; both work
with any mode. A bare `--repeat`, with no number after it, is still the Repeat Tiles check.

The presets in Resolume's menu are written by hand in `presets/arena.json`.
`arena_presets.py build .`, from the fleet's preset kit
(stoatworks-backend/resolume-presets), turns that into the XML under
`presets/arena/`, which is committed and compiled into the plugin, and
`tools/verify.sh` checks it is current.

See [`CLAUDE.md`](CLAUDE.md) for the full command reference and
[`AGENTS.md`](AGENTS.md) for the model and the traps.

<!-- attributions:start -->
This project is built on other people's work — see [ATTRIBUTIONS.md](ATTRIBUTIONS.md).
<!-- attributions:end -->

## Licence

MIT — see [LICENSE](LICENSE).
