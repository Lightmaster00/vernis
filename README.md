# Vernis

**Design and edit in one place.**
Social posts and stories, App Store screenshots and icons, photo retouching with layers —
and background removal that runs on your Mac. For macOS 14+.
A native app (Swift, SwiftUI, Core Image, Vision), **free and open source** (MIT). No account, no credits.

**[Download Vernis](https://github.com/Lightmaster00/vernis/releases/latest/download/Vernis.dmg)** · [All releases](https://github.com/Lightmaster00/vernis/releases)

![Icon](Branding/icon-256.png)

## Features

- **Templates and sizes**: App Store screenshot, quote, event story, app icon, video thumbnail; blank canvases
  for posts, stories, iPhone and Mac App Store, icons, banners, or any size.
- **Layers**: text (system, rounded, serif, mono; weight, size, color, alignment), shapes (rectangle, ellipse,
  capsule; color or gradient, border), images. Move, resize (keeps proportions for images; ⇧ to change),
  rotate, opacity, rounded corners, shadow, hide, lock, reorder, duplicate.
- **Photo adjustments**: exposure, contrast, saturation, warmth, blur — non-destructive.
- **Remove background**: Apple's on-device Vision model cuts out the subject. Nothing is uploaded.
- **Palettes**: recolor a whole design in one click.
- **Screenshots**: drop a screenshot on a template's phone screen and it takes its place.
- **Export** PNG or JPEG at full size, or copy as an image (⇧⌘C). Designs are saved as `.vernis` documents
  (with autosave, versions and recent files, like any Mac document).

| Shortcut | Action |
|----------|--------|
| ⇧⌘T / ⇧⌘I | Add text / image |
| ⌫ | Delete the selected layer |
| arrows (⇧ for 10) | Nudge |
| ⌘V | Paste an image |
| ⌘+ / ⌘− / ⌘0 | Zoom |
| ⇧⌘E | Export as PNG |

The interface follows the system language (English, French, Spanish, German, Japanese).

## Development

```bash
./build.sh install   # build, install /Applications/Vernis.app and relaunch
./build.sh test      # automated tests
./build.sh dmg       # build/Vernis.dmg
./build.sh setup-signing   # once: lets GitHub sign and publish releases by itself
```

## License

MIT
