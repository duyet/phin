# Phin

A small, quiet iPhone and iPad game about making Vietnamese phin coffee. Fill the
phin, pour the water, put the lid on, and watch it drip.

- English and Vietnamese, with a switch in Settings
- 12 real Vietnamese-style drinks that open one after another
- Café mode with up to three stars, or a relaxed mode with no scores
- Tap in time with the drops to play a tune, and earn a gold seal for a perfect cup
- Regulars with their own tastes and stories, and a cup of the day with no streak to lose
- Make your own drink from ten ingredients
- A clean view that hides every button, for recording
- No ads, no accounts, no tracking, no network calls, no third-party SDKs

All art is drawn in code and all sounds are made by a script in this repository.
The art looks like a printed engraving: one ink on flat colour, with tone made only
from the swell of a line or the spacing of dots. The type is Old Standard TT, under
the SIL Open Font License (`App/Resources/Fonts/OFL.txt`).

## Build

You need Xcode 26 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
brew install xcodegen
xcodegen generate
open Phin.xcodeproj
```

Test the game rules without a simulator:

```sh
swift test --package-path Packages/PhinCore
```

## Layout

| Path | What it is |
|---|---|
| `Packages/PhinCore` | Rules: recipes, brewing steps, score, progress. No Apple UI frameworks. |
| `App/Sources/Art` | Drawing code. `Engraver.swift` makes lines and dots, `Etchings.swift` holds every object, `StageArt.swift` puts them together for each step. `ArtStore.swift` engraves the still parts once and keeps them as images; `Pen.swift` is a small canvas-style pen over `GraphicsContext` for what moves. |
| `App/Sources/Game` | `Stage.swift` moves things on the table; `GameModel.swift` ties it to the views. |
| `App/Sources/UI` | SwiftUI screens. |
| `App/Sources/Audio` | Sound and haptics. |
| `App/UITests` | One order by touch, and the App Store pictures. |
| `tools/preview` | Draws the Swift art and plays a cup on Linux, without a Mac. |
| `tools/make_sounds.py` | Makes every sound file. |
| `store` | App Store text. |
| `tools/app_store.py` | Prepares and submits a version in App Store Connect, from the App Store workflow. |
| `site` | The website, [phin.duyet.net](https://phin.duyet.net), with the privacy, terms and support pages. |
| `docs` | The plan to go live and release checklist. |

### Look at the art without a Mac

```sh
cd tools/preview && npm ci
node stage.mjs trung      # plays a cup, saves pictures to tools/preview/out
node menu.mjs             # draws the finished drinks, the jars and the marks
node icon.mjs             # draws the app icon
node site.mjs             # draws the pictures of the website
```

The preview reads the real Swift files, but it only understands the plain style
used in `App/Sources/Art` and `Stage.swift`: explicit types, explicit `self`,
closures on one line with typed arguments, and no trailing closures. Keep that style when you change those files.

### See how fast it is

A debug build writes its times to the log, under `net.duyet.phin`, and CI prints them: one
line for each drawing of a cup (`drawing pour now: ...`), and one for each set of engravings
(`engraving 35 pictures ...`). `Meter.swift` explains the numbers. Runs differ too much to
compare, so the launch argument `-compareDrawing` times two ways to draw in one run: with
`-autoplay` it makes four cups in which they take turns. `MainThreadWatch.swift` looks at the
main thread and names what held it at launch and in any gap of more than a second.

## Continuous integration

Every push to `main` and every pull request builds the app, tests the rules, plays
an order on an iPhone and an iPad simulator, and uploads the pictures as the
`screenshots` artifact. No secrets are used.

Releases go to TestFlight from `release.yml`. See
[docs/release-checklist.md](docs/release-checklist.md).

## Support

Please open an [issue](https://github.com/duyet/phin/issues).
