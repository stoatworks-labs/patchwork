# patchwork

A faulty LED wall for Resolume Arena/Avenue, as one FFGL effect: `SW Patchwork`
(`PW01`). The clip is cut into cabinets on a daisy chain; every stage of that chain
— the processor's map, the cable, the receiving cards, the calibration tables, the
scan-driven modules, the LEDs, the supplies — can be made to fail. C++/GLSL, CMake
MODULE → a universal `.bundle` (macOS) + Windows `.dll`. MIT. Bundle id
`com.stoatworks.ffgl.patchwork`.

Read `AGENTS.md` before touching the cable (`Wall.{h,cpp}` and `kCommon`), the
repeat (`kRouteFragment`), the zebra (`kPanelFragment`), the stats pass or the
parameter table (`Controls.cpp`).

## Commands (CMake)
- Configure: `cmake -B build -DCMAKE_BUILD_TYPE=Release`
- Fast dev build: add `-DCMAKE_OSX_ARCHITECTURES=arm64`
- Build: `cmake --build build`
- Install to Resolume: `cmake --install build` (into `~/Documents/Resolume Arena/Extra Effects`)
- Render the harness's card: `./build/pwtest --out /tmp/wall.png --size 1920x1080`
- A frame of a real clip: `ffmpeg -ss 2 -i clip.mov -frames:v 1 -s 1920x1080 -f rawvideo -pix_fmt rgba /tmp/c.rgba && ./build/pwtest --clip /tmp/c.rgba --size 1920x1080 --out /tmp/w.png`
- List parameters: `./build/pwtest --list`
- Set anything by name: `./build/pwtest --set "Repeat Tiles=3" --set "Lost Signal=Test Pattern"`
  (an option by its element's name or index; anything that is neither is refused, exit 2)
- The card panning 3 px a frame (delays, lag and the hold need motion): add `--moving`
- A clip through the effect: `ffmpeg -i in.mov -vf fps=60 -f rawvideo -pix_fmt rgba -s WxH - | ./build/pwtest --pipe --size WxH --script cues.txt | ffmpeg -f rawvideo -pix_fmt rgba -s WxH -r 60 -i - out.mp4`
  (Resolume's demo clips are 30 fps; the harness clocks every frame at 1/60 s.)
- The card as video: `./build/pwtest --film 600 --moving --script cues.txt | ffmpeg …`
  A cue line is `frame  Parameter Name  value` (`#` starts a comment), in the units
  of `--set`. Held before the first key and after the last; a standard control is
  LINEAR between keys (so give a change a hold key the frame before), and an
  option or integer STEPS. An unknown name or a value that is not a number exits 2
  before any frame; a partial frame at EOF ends the stream with exit 0; a reader
  that hangs up ends `--pipe`/`--film` with exit 1 (SIGPIPE is ignored).

## Verify
- Everything: `tools/verify.sh` (reserved words, no unbounded trig in the
  GLSL, glslc, fresh universal build, lipo/plist/codesign/oxbow probe+selftest, every
  check at 1280x720 and 320x180, the same on Apple's software renderer at 320x180
  (not `--ring` or `--clock`), the stateful checks again in Resolume's clock, six
  settings drawn once vs three times byte for byte, the offline set, the `--pipe`
  contract, the negative controls, the mutants, the sweep, the Arena presets, the
  bench; ~8 min before v0.1.1 added its steps)
- **The wall**: `--identity`, `--tiles`, `--batches`, `--zebra`, `--leds`.
- **The cable**: `--chain` (a cut arriving one hop per frame; breaks), `--repeat`,
  `--hold`; no GL: `--chain-law`, `--motion-law`.
- **The supply and the heat**: `--psu`, `--heat`.
- **The machinery**: `--resize`, `--state` (a default and a dirty host through
  InitGL, 5 draws with a resize and DeInitGL: every item handed back, by name, the
  ring still allocated, the picture the default host's); no GL: `--cues`, `--names`.
- **The host's habits (v0.1.1)**: `--ring` (Hop Delay and Lag Tiles through 0 and
  back keep the ring; idle past 120 frames it is released), `--clock` (Resolume's ms
  and a seconds host, unit left to the vote, one and three draws an instant: the
  repeat's phase each instant's own time to 1e-6 tiles and the heat the one-pole's
  to 1e-4, through the switch), `--construct` (the FIRST
  constructor in the process under 1 ms and no log folder; InitGL makes it, through
  a path with a quote. Run it on its own: verify.sh gives every check its own
  process).
- `--repeat N` (any mode) draws every frame N times at one host time, the wall
  clock a millisecond on per draw; `--ms` sends SetTime in milliseconds from
  499,217,000 and leaves the unit to the vote. verify.sh runs chain, repeat, hold,
  heat, psu, resize and ring with `--ms --repeat 3`, and compares six `--film 40
  --moving` settings drawn `--repeat 1` vs `--repeat 3`, byte for byte. **A bare
  `--repeat` (no number after it) is still the Repeat Tiles check.**
- One check per run: with several check flags only the last one runs.
- One raster only: add `--size WxH`. The software renderer:
  `PWTEST_RENDERER=software ./build/pwtest --zebra --size 320x180`.
- **The checks can fail**: `--negative` (15 wrong models), `tools/mutate.sh`
  (7 one-character mutants of the GLSL and Wall.cpp).
- What CI runs: `--offline` and `tools/glslc.sh`.
- No dead controls: `python3 tools/sweep.py` (48 parameters); `--bare` lists the 12
  that only act with another control set.
- Cost: `--bench` (720p/1080p/4K, GPU time by GL_TIME_ELAPSED).
- The Arena presets are current: verify.sh's "Arena presets" step runs the kit's
  `arena_presets.py build . --check` (kit path overridable with `ARENA_PRESETS_KIT`;
  skipped loudly without the backend checkout).

## Arena presets
- SW Patchwork (`presets/arena/Video Effects/SW Patchwork/`) has six, all Arena-only
  (there is no Preset control): Rental Wall, Perfect Wall, Frozen Break, Cut Ripple
  and Late Cards, Scrolling Repeat, Hot and Tripping. Ledger `PW01`
  (`arena_presets_embed(patchwork_core … PW01)`).
- **`presets/arena.json` is hand-written.** Edit it, then
  `python3 ~/Projects/infrastructure/stoatworks-backend/resolume-presets/arena_presets.py build <worktree>`
  for `presets/arena/**.xml`, compiled in by `cmake/ArenaPresets.cmake`. Commit both:
  the build only embeds the XML. Choices are by option NAME, looked up in
  `presets/arena-schema.json`.
- `keep`: LED Pitch, Tile W, Tile H, Modules X, Modules Y, Scan, Route, Start Corner,
  Tiles Per Port, Fault Seed, Mix, Opacity. Every preset sets all 37 other controls,
  so an enabler is always set with what it enables. The About block is never carried.
- `presets/arena-schema.json` is `arena_presets.py harvest <worktree>` against a
  running Arena; redo it when a control changes. `check` and `shots` need Arena
  restarted on the new build. Frozen Break and Cut Ripple and Late Cards look like
  the defaults on a still: `shots` can't show them.
- `source/ArenaPresets.{h,cpp}` and `cmake/ArenaPresets.cmake` are vendored by the
  kit's `sync.sh`; edit the master. The constructor calls `installBundled`, which
  writes only inside Arena/Avenue, once per process, and never deletes: keep preset
  names stable once shipped.

## Notes
- **Everything at LED resolution is stored top row first**; only the wall pass (in)
  and the display pass (out) flip. `pwtest`'s `Panel()` reads LEDs top-down;
  `Output()` is GL's bottom-up.
- **The GLSL and `Wall.cpp` both define the cable**; `--chain` measures the GPU's
  order out of the picture and `--chain-law` the C++'s properties. Change both.
- **The repeat is a map offset, turned back with the destination's direction**:
  never mirrored. See AGENTS.md before "simplifying" it.
- **The shader gets the repeat offset reduced twice** (full chain, last chain).
- **Probabilities are integer thresholds** (`ThresholdU32`): a PCG hash below
  p × 2³² fires, never a float compare. No `fract(sin())`.
- **Nothing absolute crosses into GLSL**: time is a slot base and a fraction from
  `wall::SlotOf`, the repeat an integrated phase reduced in double.
- Every host parameter is 0..1 except the integers (LED Pitch, Tile W/H, Modules X/Y,
  Tiles Per Port, Batches, Repeat Tiles, Lag Frames, Fault Seed). An option reads
  back 0..1 whatever its count: map by element index.
- Negative-control hooks are the `Hooks` uniform (`shaders::Hook`), zero in every
  shipped frame; the CPU's are `SetHeatEulerForTest`, `SetResizeKeepsStateForTest`.
  `SetWallForTest` is a test seam, not a hook: it stands in for the wall clock the
  unit vote measures against, so `--clock` and `--ms` can pace it with the frames.
- **Repeat draws:** Resolume draws every instant 2+ times at one SetTime. `tick()`
  (it replaced `nowSeconds()`) takes a step under `kRepeatSeconds` (0.0005; raw units
  until the unit is voted) as the same instant: it returns the last time and dt and
  moves nothing, for up to `kMaxRepeats` (8) in a row; more is a stopped clock.
  **A repeat must leave the ring and every ping-pong where it found them**: redraw
  from the same past (`holdRead`/`stateRead`), rewrite the same ring layer.
- **The frame the unit is settled on steps by the wall's own delta**, never across
  the two clocks (on Resolume's ~5e8 ms clock that was always the 0.25 s bound).
- **The ring outlives both delays by 120 frames** (`kRingGraceFrames`), then is
  released; never reallocated idle. Freeing it at 0 made a delay swept through 0
  reallocate up to 256 MB and restart its ripple.
- **Clear GL errors the host left pending before testing an allocation**
  (`ensureRing` does): a leftover one read as the ring failing and turned the delays
  off. Not fixed: a REAL ring or LED-buffer allocation failure retries and logs every
  frame.
- **`HostGLState` (`GLState.h`)** wraps InitGL, ProcessOpenGL and DeInitGL: the host's
  state saved on entry and restored on every return (viewport, clear colour, colour
  mask, blend/depth/cull/scissor and the blend function and equation, program, VAO,
  array and unpack buffers, draw/read FBO, unpack alignment, active unit, 2D and
  2D-array textures on units 0-2). `--state` dirties all of it first.
- **Never call `diag::init` from the constructor**: InitGL calls it, and the folder is
  made by mkdir(2), never a shell. The constructor's one disk access is the preset
  installer inside Arena/Avenue, whose logger calls `diag::init` itself.
- No sin/cos/atan in the GLSL (verify.sh greps). Reserved words (`packed`, `smooth`,
  `noise1..4` …) must not be identifiers. No `M_PI`, no `far`/`near`.
- `patchwork_core` is an OBJECT library: the registration is a file-scope
  constructor nothing references.
- `StoatworksAbout.h` and `ATTRIBUTIONS.md` are GENERATED by stoatworks-backend's
  `sync-about.py` / `sync-attributions.py`: edit the backend's tables, never these.
- The user guide is `docs/USER-GUIDE.md`; `docs/USER-GUIDE.pdf` and the site's copy are
  `stoatworks-website/scripts/build_guides.py patchwork`'s output, never edited by hand.

## Browser demo
- `demo/` is the page at https://patchwork-demo.stoatworks-labs.com (Cloudflare
  Worker `patchwork-demo`, a ROUTE on a proxied AAAA 100:: record -- the zone's
  custom domains are full; deleting the record takes the page dark with a green
  deploy). `deploy.yml` redeploys it on a push to main; by hand:
  `cf-run npx wrangler deploy`.
- `demo/shaders.js` is GENERATED, pieces and `ASSEMBLY` order both: after changing
  `source/Shaders.cpp` (or `Assemble()`, the Pass enum or InitGL's vertex line) run
  `python3 demo/tools/check_shaders.py --write`; verify.sh fails on drift.
- The CPU half in `demo/plugin.js` (Controls.cpp's table and conversions,
  `MakeLayout`, `RepeatMotion`, `SlotOf`, the ring and its grace, the ping-pongs, the
  repeat rule for a paused redraw, the heat alpha, the frame counter) is a hand port
  nobody checks but a reader: change it with the C++. A new control goes in its
  `TABLE`, in ParamId order.
- `demo/vendor/` is the shared kit: never edit it, re-vendor with
  `stoatworks-backend/resolume-demo/sync.sh`.

## Not done yet
- **In Resolume on macOS, only driven through REST**: v0.1.1 loaded in Arena 7.29, all
  six presets listed and recalled exactly (`arena_presets.py check`) and drawn as stills
  (`shots`), never checked moving. On Windows: the fleet's Arena gate, 9 of 9 for v0.1.0
  on Arena 7.27.1 (llvmpipe); the expectation is `plugin-bench/arena/expect/patchwork.json`,
  drafted by `pwtest --expect` (54 entries: Arena's Opacity and the 53 the plugin
  declares). v0.1.1 on Windows: Arena 7.27.1 on win-lab (Mesa llvmpipe) loaded it with every control as declared and listed and recalled all 6 presets exactly; the gate passed 9 checks and failed none.
- No OpenFX port, no Preset control (the six presets are Arena-only).
- Public at `github.com/stoatworks-labs/patchwork`, released v0.1.0 on 2026-10-06,
  registered on the website; v0.1.1 next (the Arena presets and the host fixes).

## Diagnostics

`source/Diag.{h,cpp}` — log file only, no crash handler (this runs inside Resolume).
The folder is made (mkdir(2), never a shell) and the build line written by
`diag::init()`, which InitGL calls; inside Resolume the preset installer's logger,
run from the first constructor, may call it first. A line logged before `init()` is
dropped. `PATCHWORK_LOG_DIR` overrides the folder (`--construct` uses it).

    ~/Library/Logs/patchwork/patchwork.YYYY-MM-DD.log
    %LOCALAPPDATA%\patchwork\logs\patchwork.YYYY-MM-DD.log
