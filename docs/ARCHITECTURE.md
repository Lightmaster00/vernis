# How Vernis is built

Vernis is one Swift package (`Package.swift`): an executable target in `Sources/Vernis`
and its tests in `Tests/VernisTests`. `build.sh` turns the executable into a signed
`Vernis.app` with `Resources/Info.plist`.

## Source files

| File | Lines | Role |
|------|------:|------|
| `App.swift` | 28 | Entry point. |
| `Document.swift` | 45 | The `.vernis` document: the canvas as JSON, images embedded. |
| `Editor.swift` | 596 | Canvas editing: selection, move, resize, rotate, undo. |
| `Inspector.swift` | 253 | Layer and canvas inspector. |
| `Localization+Updates.swift` | 22 | Strings of the update prompts. |
| `Localization.swift` | 137 | Interface strings in English, French, Spanish, German and Japanese, picked from the system language. |
| `Model.swift` | 294 | Canvas and layers (text, shape, image), colours and palettes. |
| `Prefs.swift` | 18 | Settings. |
| `Rendering.swift` | 172 | Draws the canvas for display and export (PNG, JPEG). |
| `Templates.swift` | 125 | Templates and canvas sizes. |
| `Updater.swift` | 313 | In-app updates: reads the latest GitHub release, downloads the `.zip`, checks that the new app satisfies the running app's code-signing requirement, then swaps it in and relaunches. |
| `Util.swift` | 61 | Helpers. |
| `Vision.swift` | 39 | Background removal with Vision. |

## Tests

`swift test` runs `VernisTests.swift`. They cover the logic that runs without the
interface; screens are checked by hand.

## Continuous integration

- `.github/workflows/ci.yml`: on every push and pull request, builds the app and runs the tests on a Mac.
- `.github/workflows/release.yml`: on a push to `main` whose `CFBundleShortVersionString` has no
  release yet, tests, builds, signs and publishes `Vernis.dmg` (downloads) and `Vernis.zip`
  (in-app updates). Without the signing secrets it stops with a notice.

## Updates

`Updater.swift` reads the latest release of this repository, downloads the `.zip`, checks with
`codesign` that the new app satisfies the running app's designated requirement (same certificate),
then replaces the app and relaunches it.
