# Studiphe: button material and interaction sources

Read against the Telegram screenshots supplied on 2026-12-03.

## Sources read

- [Telegram GlassBackgroundComponent.swift](https://github.com/TelegramMessenger/Telegram-iOS/blob/master/submodules/TelegramUI/Components/GlassBackgroundComponent/Sources/GlassBackgroundComponent.swift): glass material, tint and interactive/native treatment.
- [Telegram TouchEffect.swift](https://github.com/TelegramMessenger/Telegram-iOS/blob/master/submodules/TelegramUI/Components/GlassBackgroundComponent/Sources/TouchEffect.swift): simultaneous touch observation, pressed size growth, lift-on/lift-off springs and stretch vector.
- [Flutter GlassButton](https://github.com/sdegenaar/liquid_glass_widgets/blob/main/lib/widgets/interactive/glass_button.dart): press growth, pointer tracking through drag, focus/semantics and renderer selection.
- [Flutter LiquidStretch](https://github.com/sdegenaar/liquid_glass_widgets/blob/main/lib/src/engine/stretch.dart): anchored deformation, resistance and release springs.
- [Flutter AdaptiveGlass](https://github.com/sdegenaar/liquid_glass_widgets/blob/main/lib/widgets/shared/adaptive_glass.dart): renderer fallback across Impeller and Skia.

## Chosen implementation

Use the public APIs of the already pinned `liquid_glass_widgets 1.25.0` package; do not introduce another glass package or copy UIKit code into Flutter.

- Action buttons use `GlassButton.custom` and its own `AnchorStretchSettings`. The source gesture/physics implementation replaces our hand-built drag matrix.
- Static surfaces use one `AdaptiveGlass` material. Remove the hand-painted double rim and matrix-filter lens strips.
- Keep action colors. A blue action remains blue, with readable foreground content.
- Text navigation, unfilled icons, content panels and course/topic cards stay plain. They do not gain a glass border.
- Existing Material buttons retain their own tap/long-press, focus and accessibility; the surrounding library button supplies the optical interaction without a second semantic action.
- No custom `ClipRRect` around a deforming button. Allow the shutter to expand beyond its resting bounds.
- Checkbox/switch behavior and styles remain unchanged.

The Swift source is a design/interaction reference. Rendering uses Flutter, not Telegram's UIKit implementation. Static analysis does not establish visual parity on a device; app/device testing has not been requested.
