# versi_tile_settings_material

The Material 3 UI framework for `versi_tile_settings`. It draws
`SettingsActivity` screens with Material widgets.

```dart
import 'package:versi_tile_settings_material/versi_tile_settings_material.dart'; // also exports versi_tile_settings

void main() {
  SettingsUi.framework = MaterialSettingsUi(); // UI framework of the settings screens
  runApp(const MyApp());
}
```

Put each `SettingsActivity` below a `MaterialApp` (for example as a
`Scaffold` body).

## What it looks like

* **Layout**: a split view (`flutter_split_view`): the category list beside
  the selected page on wide windows; one pane at a time with a back button on
  narrow ones.
* **Pages**: centred within `SettingsActivity.maxPageWidth`, scrollbar at the
  pane's right edge (own `ScrollController`), category description at the
  top, the category's `floatingAction` as an extended FAB.
* **Subcategories**: a `ListTile` row with the category's icon and a
  chevron; its page is pushed onto the page pane, with a back row ("Back to
  <parent>") that returns to the parent page.
* **Tiles**: `SwitchListTile`; `Slider` with a click-to-type value (Enter
  applies, Escape cancels); outlined `TextField`s (apply button, validator,
  `revision`); `DropdownButton`, `SegmentedButton`, `ChoiceChip`,
  `FilterChip`, check lists; integer fields (digits only); text fields that
  add removable `InputChip`s; time ranges as two `HH:MM` fields with a
  24-hour `showTimePicker`; filled / tonal / outlined / text / destructive
  buttons with confirm dialogs; severity banners; tables; legends; images and
  galleries; canvases; `fl_chart` line charts in a `ZoomableChart`;
  `flutter_math_fork` formulas.
* **Custom choices**: a tile's `choiceBuilder` widget replaces the label
  text in drop-down items, radio list rows, segments and chips.
* **Resets**: a `restart_alt` icon button after a tile with `showReset`
  (tooltip "At default" and disabled there); a red "Reset to defaults" text
  button at the end of a page whose category has `showReset`, with a
  confirmation dialog.

## Desktop first

Defaults come from `onPlatform`:

| | Windows, macOS, Linux | Android, iOS | Web |
|---|---|---|---|
| `density` | `VisualDensity.compact` | `VisualDensity.standard` | standard |
| `alwaysShowScrollbar` | true | false | false |
| `pointerHints` ("Click…", "Scroll to zoom") | true | false ("Tap…", "Pinch…") | true |

Override any of them:

```dart
SettingsUi.framework = MaterialSettingsUi(density: VisualDensity.comfortable, alwaysShowScrollbar: true);
```

## Also exported

* `ZoomableChart`: wraps any `fl_chart` chart with independent x/y zoom
  (mouse wheel with Shift / Ctrl, pinch, drag to pan, toolbar buttons).
* `SettingActionButton`, `SettingFloatingAction`, `showSettingConfirmation`:
  a `SettingAction` as a Material button / FAB / dialog, for use outside a
  settings page.
* `SettingLegendKey`: one legend mark and label.
* `MaterialSettingsLayout`, `MaterialSettingsPage`: the layout widgets.

`MaterialSettingsUi.setTileBuilders` sets the builder of every
`SettingTileType` to one of its tile widgets (`ToggleTile.new`,
`SliderTile.new`, ...). To change one tile type, write a widget that mixes in
`SettingTileWidget` and set it after selecting the framework:

```dart
class CheckboxToggle extends StatelessWidget with SettingTileWidget<bool> {
  const CheckboxToggle({super.key, required this.tile, required this.value, required this.enabled,
      this.onChanged, this.onChanging});

  @override
  final SettingTile tile;
  @override
  final bool value;
  @override
  final bool enabled;
  @override
  final ValueChanged<bool>? onChanged;
  @override
  final ValueChanged<bool>? onChanging;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return CheckboxListTile(title: Text(tile.title), value: value,
        onChanged: onChanged == null ? null : (v) => onChanged(v ?? false));
  }
}

SettingsUi.framework = MaterialSettingsUi();
SettingTileType.toggle.builder = CheckboxToggle.new;
```
