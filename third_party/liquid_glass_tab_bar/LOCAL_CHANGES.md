# Local adaptation

Based on `liquid_glass_tab_bar` 0.1.0-dev.10, under the accompanying MIT license.

- Preserve the upstream glass surfaces and item API.
- Export `DropletTrack` so the desktop fallback uses the same interaction.
- Follow horizontal drag position directly; commit selection on release.
- Use a short ease-out slide on tap/release, without overshoot, scaling, pulse,
  velocity stretching, or moving to another tab on pointer down.
- Cancelled gestures settle back to the selected tab without selecting a new one.
- Respect reduced motion when settling the capsule.
