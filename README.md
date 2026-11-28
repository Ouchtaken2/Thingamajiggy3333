# Frickbear's 3 — Four Layers Down 2.1.5 (iOS IPA wrapper)

An unofficial iOS wrapper for the **4LD / 2.1.5** web build of
**Five Nights at Frickbear's 3**. The full game is downloaded at build time and
bundled inside the app, so it works offline at launch, inside a native shell
with:

- a real fullscreen canvas and audio unlocked by a native tap
- an on-screen gamepad overlay plus optional tap-to-mouse mode
- automatic pause/resume when the app backgrounds
- configurable game speed, FPS/RAM HUD and a 1×/2×/3× zoom button for minigames
- control profiles, overlay scaling and Fredsweeper touch-scheme settings
- a small bundled `PortAssets/` index of recovered GML/sprites/audio for the native rewrite
- no Safari UI, no ads

The GitHub Actions workflow fetches the complete `Game/` bundle from the
publicly hosted web port (`https://cdn.gachaplay.online/games/frickbears-3`)
before building. The finished IPA contains the runtime, archives, textures and
audio — no internet is needed on the iPhone.

> **Offline at launch.** All game files are bundled into the app and served
> locally through `fb3://`. Internet is only needed when building the IPA in
> the cloud. The build step also strips a host/referrer redirect script that
> the CDN page would otherwise use to replace the game with a
> `playfrickbears.com` link. Saves live in the app's own WebKit storage, not in
> the IPA — deleting the app deletes your saves.

> Personal, non-commercial use only. See [CREDITS.md](CREDITS.md).

### Version status

The official PC release is **2.2** (four new animatronics and skin modding).
The public web port still serves the old **2.1.5** build, so the IPA you can
build today remains honestly labelled 2.1.5 — it is **not** relabelled as 2.2.
A true native 2.2 refresh is being assembled from the recovered 2.2.2
`data.win`; its curated assets are described under
[Native port assets](#native-port-assets). The first native milestone is a
Fredsweeper renderer using those assets. It is available as the
**2.2 DEMO** button on the intro screen and the controls overlay; the rest of
the app is still the complete 2.1.5 web game.

---

## Build & install (no Mac required)

You need: a GitHub account, this folder uploaded as a repo, your Windows PC,
your iPhone on the same Wi-Fi/USB, a free Apple ID, and
[Sideloadly](https://sideloadly.io/) (free).

### 1. Put the files on GitHub

Create a new **public** repository and upload the **contents** of this
`Frickbears3iOS` folder (so `project.yml` is at the repo root). Include the
hidden `.github` folder — that is where the build workflow lives.

Public repos get free macOS GitHub Actions minutes. Private repos also work but
consume your monthly free quota.

### 2. Build the IPA in the cloud

1. Open the repo on GitHub → **Actions** tab.
2. Select **Build Frickbear's 3 4LD iOS IPA** → **Run workflow** → green button.
3. Wait ~5–8 minutes. The workflow downloads the full ~46 MB web build,
   generates the Xcode project with XcodeGen, builds an unsigned `.app` and
   zips it into an `.ipa`.
4. Click the completed run → **Artifacts** → download
   **Frickbears3-4LD-IPA** (a .zip). Extract it to get `Frickbears3iOS.ipa`.
   The IPA is around **35 MB** because the complete game is bundled inside.

### 3. Sign & install on your iPhone with Sideloadly (Windows)

1. Install and open [Sideloadly](https://sideloadly.io/).
2. Connect your iPhone via USB and trust the computer prompt.
3. Enter your **Apple ID + password** (an app-specific password is safest —
   generate one at <https://appleid.apple.com>).
4. Drag `Frickbears3iOS.ipa` into Sideloadly.
5. Optionally set a custom bundle ID so it doesn't clash with other sideloaded
   apps (e.g. `com.yourname.frickbears3`).
6. Click **Start**. It signs with your free personal team and installs.
7. On the iPhone: **Settings → General → VPN & Device Management → your Apple
   ID → Trust**.

Free Apple ID signing lasts **7 days**; just repeat steps 3–6 to refresh. A paid
Apple Developer account lasts a year. Your save data stays as long as you do
not delete the app.

---

## Controls

| On-screen | Sends |
| --- | --- |
| ▲ ▼ ◀ ▶ | Arrow keys (minigame movement) |
| A | Space |
| B | Escape |
| X | E |
| Y | Tab |
| L / R | Q / F |
| II | Pause / resume |
| 2.2 DEMO | Open the native Fredsweeper demo (2.2 assets) |
| ⚙ | Open Settings |
| 🔍 1× | Cycle game zoom: 1× → 2× → 3× → 1× |
| MOUSE: ON | Tap anywhere to send mouse clicks to the game |

- **MOUSE: ON** is what you want in the office for doors, the monitor and
  camera tabs. Turn it off for minigames that use direct touch movement.

## Settings (⚙)

All options are saved on the device instantly — **no rebuild required**.

- **Button Mapping** — tap any action, choose the key it should send. **Reset**
  restores the defaults shown in the table above.
- **Game Speed** — pick from 0.25× to 2.0× (default 1.0×).
  ⚠️ **Experimental:** the engine has no official speed control, so this scales
  the game's internal clock. Set it back to **1.00× (normal)** if anything
  behaves oddly.
- **FPS Counter** / **Memory Counter** — toggle a small HUD at the top of the
  screen showing rendered frames per second and the app's real RAM usage in MB.
- **Minigame Zoom Button** — show/hide the 🔍 button. While zoomed: **tap to
  click**, **drag to pan**. Zoom wins over MOUSE mode until you return to 1×.
- **Control Profiles** — separate Free Roam / Office / Minigame bindings, camera
  mode, button size and opacity. The web shell switches manually; the native
  port will switch automatically by room.
- **Overlay Scale** — global multiplier applied on top of the active profile.
- **Fredsweeper Controls** — `FLAG toggle` (default), `Hold FLAG + tap`,
  `Long-press flag` or `D-pad cursor`.
- **Minigame Board Scale** — 2×–4× board fit target. Golden Fredsweeper still
  benefits from pan/zoom or cursor mode.
- **Haptics** — vibration feedback for controls.
- **Mods** — toggles for future JSON/asset-override mods. No mod loader is
  active in the current web shell yet.
- **Inspect Page** — dump of what the web view is actually rendering.
- **Export Error Log** — opens the captured JS/native log in portrait. Use
  **Copy** to put the whole log on the clipboard, **Save to Files** for the
  `.log` file directly, or **Share** for both. **Landscape / Portrait** flips
  the viewer if you want to rotate it. It can also be found as
  `frickbears3-diagnostic.log` in the app's Documents folder (visible in the
  iOS Files app). Use this if loading hangs.
- **Reset All** (top right) restores every option and all key mappings.

## Native port assets

`PortAssets/` contains a curated, tiny slice of the recovered GameMaker dump,
refreshed from the **2.2.2** package (`../frickbears3-4ld-v2.2.2`):

- `manifest.json` — logical asset index and board constants
- `Code/Reference/` — Fredsweeper/minigame GML **with the iOS touch edits**;
  this is the native port's source of truth and is never overwritten
- `Code/Vanilla-2.2.2/` — pristine 2.2.2 decompilation of the reference entries
  plus Cupcake Clicker, for comparison only (see `Code/README.md`)
- `Fredsweeper/` — tile sprites, font frames, three source `.ogg` SFX and their
  iOS-ready `.caf` conversions
- `CupcakeClicker/` — four recovered cupcake sprite frames
- `MusicManiac/` — background, Music Man and note frames plus `mus_Carnie`
  (OGG source and smaller iOS-ready M4A)
- `Rooms/` — office/minigame room images refreshed from the 2.2.2 export; the
  importer keeps the previous set if a fresh `Export_Rooms` is unavailable

The full ~1 GB dump stays on your PC. To regenerate the source exports with
UndertaleModTool CLI 0.9.2.0 and then refresh this curated slice, run:

```powershell
.\Scripts\export-port-assets.ps1
```

If the exports already exist, just refresh the curated copy:

```powershell
.\Scripts\import-port-assets.ps1
```

The current IPA bundles the full web loader, so it works offline. These assets
are the foundation for the true native 2.2 port; they do not change the shipped
web build's version.

`App/FredsweeperModel.swift`, `CupcakeClickerView.swift`,
`MusicManiacView.swift`, `PixelArtRenderer.swift`, `PortAudioPlayer.swift`,
`PortMusicPlayer.swift` and `FredsweeperViewController.swift` are the first
native slice. They provide CoreGraphics renderers for both Fredsweeper boards,
Cupcake Clicker and Music Maniac, read `manifest.json` at runtime, use the
recovered sprite/font frames, honour the configured touch scheme and board
scale, and port the custom `Code/Reference` Fredsweeper logic (safe first
click, flood fill, flags, chord preview and win/death reset). The demo screen
has a **Fred / Gold / Cake / Music** switcher and is exposed as the **2.2 DEMO**
button; the underlying web game is paused while it is open. Recovered `.ogg`
effects are kept as source files and converted to `.caf` by
`Scripts/import-port-assets.ps1`; `mus_Carnie` is converted to `.m4a`, so
native one-shot sounds and looping music work alongside haptics.

---

## Troubleshooting

- **Stuck at 88% / "Preparing... (7/8)"** — tap **TAP TO START** first if you
  have not, then wait a little. If it still hangs, tap **Export Error Log** on
  the intro screen or **⚙ → Diagnostics → Export Error Log** and send the log.
- **Log shows no request for `runner.js` / `runner.wasm`** — fixed in this
  build. The CDN's host-redirect script also injected `runner.js`; stripping it
  previously removed the runtime. The build script now replaces it with a local
  `<script src="runner.js">`, and the app loads from `fb3://localhost` so even
  an unstripped future variant will take the safe path.
- **First launch takes a long time** — the app reads the bundled 46 MB game
  from the IPA; no internet is needed. Audio may stay muted until the first tap.
- **Black screen after TAP TO START** — the device may be low on RAM.
  Close other apps, restart the phone, and reopen. The runtime needs enough
  memory to hold the reassembled archives.
- **Sideloadly: "provisioning profile missing / could not verify app"** — use a
  real Apple ID, an app-specific password, and a unique bundle ID.
- **Rotation** — the app is landscape-only. Turn the phone sideways before
  tapping **TAP TO START**.

---

## Updating the loader

`Game/index.html` is a copy of the standalone browser loader. After changing
that loader, refresh the bundled copy and commit it:

```powershell
# Windows
.\Scripts\sync-loader.ps1
```

```bash
# macOS / Linux
bash Scripts/sync-loader.sh
```

Then run the GitHub Actions workflow again.

If you have a Mac, you can also skip GitHub Actions entirely:

```bash
cd Frickbears3iOS
brew install xcodegen
xcodegen generate
open Frickbears3iOS.xcodeproj
```

Then in Xcode pick your device/team and **Product → Archive → Distribute App**
(Development) to install directly.
