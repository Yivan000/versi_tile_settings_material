import 'package:flutter/material.dart';
import 'package:versi_tile_settings/versi_tile_settings.dart';

import 'narrow.dart';

/// The widget of choice [value]: [SettingTile.choiceBuilder], else [label]
/// as text.
Widget _choiceLabel(
  BuildContext context,
  SettingTile tile,
  String value,
  String label,
) => tile.choiceBuilder?.call(context, value, label) ?? Text(label);

ListTile _header(SettingTile tile, {bool enabled = true, Widget? trailing}) =>
    ListTile(
      title: Text(tile.title),
      subtitle: tile.subtitle == null ? null : Text(tile.subtitle!),
      enabled: enabled,
      trailing: trailing,
    );

/// [SettingTileType.toggle]: a [SwitchListTile].
class ToggleTile extends StatelessWidget with SettingTileWidget<bool> {
  /// Shows [tile] with [value].
  const ToggleTile({
    super.key,
    required this.tile,
    required this.value,
    required this.enabled,
    this.onChanged,
    this.onChanging,
  });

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
    if (!tile.showIndicator) return _header(tile, enabled: enabled);
    return SwitchListTile(
      title: Text(tile.title),
      subtitle: tile.subtitle == null ? null : Text(tile.subtitle!),
      secondary: tile.icon == kEmptyIcon ? null : Icon(tile.icon),
      value: value,
      onChanged: onChanged,
    );
  }
}

/// [SettingTileType.dropdown]: a [DropdownButton] at the end of a list tile.
class DropdownTile extends StatelessWidget with SettingTileWidget<String?> {
  /// Shows [tile] with [value].
  const DropdownTile({
    super.key,
    required this.tile,
    required this.value,
    required this.enabled,
    this.onChanged,
    this.onChanging,
  });

  @override
  final SettingTile tile;
  @override
  final String? value;
  @override
  final bool enabled;
  @override
  final ValueChanged<String?>? onChanged;
  @override
  final ValueChanged<String?>? onChanging;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    final choices = settingChoicesWithValue(tile, value);
    if (!tile.showIndicator) return _header(tile, enabled: enabled);
    DropdownButton<String> dropdown({required bool expanded}) =>
        DropdownButton<String>(
          value: value,
          isExpanded: expanded,
          items: [
            for (final option in choices.entries)
              DropdownMenuItem<String>(
                value: option.key,
                child: _choiceLabel(context, tile, option.key, option.value),
              ),
          ],
          onChanged: onChanged == null
              ? null
              : (v) => v == null ? null : onChanged(v),
        );
    // Narrow screens: the drop-down gets its own full-width line under the title.
    return NarrowBuilder(
      builder: (context, narrow) => narrow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(tile, enabled: enabled),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: dropdown(expanded: true),
                ),
              ],
            )
          : _header(
              tile,
              enabled: enabled,
              trailing: dropdown(expanded: false),
            ),
    );
  }
}

/// [SettingTileType.segmentedChoice]: a [SegmentedButton] under the title.
class SegmentedChoiceTile extends StatelessWidget
    with SettingTileWidget<String?> {
  /// Shows [tile] with [value].
  const SegmentedChoiceTile({
    super.key,
    required this.tile,
    required this.value,
    required this.enabled,
    this.onChanged,
    this.onChanging,
  });

  @override
  final SettingTile tile;
  @override
  final String? value;
  @override
  final bool enabled;
  @override
  final ValueChanged<String?>? onChanged;
  @override
  final ValueChanged<String?>? onChanging;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    final choices = settingChoicesWithValue(tile, value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(tile, enabled: enabled),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          // Scrolls sideways when the segments are wider than the screen.
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<String>(
              segments: [
                for (final option in choices.entries)
                  ButtonSegment(
                    value: option.key,
                    label: _choiceLabel(
                      context,
                      tile,
                      option.key,
                      option.value,
                    ),
                  ),
              ],
              selected: {?value},
              emptySelectionAllowed: value == null,
              onSelectionChanged: onChanged == null
                  ? null
                  : (picked) => onChanged(picked.single),
            ),
          ),
        ),
      ],
    );
  }
}

/// [SettingTileType.choiceChips]: a wrap of [ChoiceChip]s.
class ChoiceChipsTile extends StatelessWidget with SettingTileWidget<String?> {
  /// Shows [tile] with [value].
  const ChoiceChipsTile({
    super.key,
    required this.tile,
    required this.value,
    required this.enabled,
    this.onChanged,
    this.onChanging,
  });

  @override
  final SettingTile tile;
  @override
  final String? value;
  @override
  final bool enabled;
  @override
  final ValueChanged<String?>? onChanged;
  @override
  final ValueChanged<String?>? onChanging;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(tile, enabled: enabled),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in tile.choices.entries)
                ChoiceChip(
                  label: _choiceLabel(context, tile, option.key, option.value),
                  selected: option.key == value,
                  onSelected: onChanged == null
                      ? null
                      : (_) => onChanged(option.key),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// [SettingTileType.multiChoice]: a wrap of [FilterChip]s.
class MultiChoiceTile extends StatelessWidget
    with SettingTileWidget<List<String>> {
  /// Shows [tile] with [value].
  const MultiChoiceTile({
    super.key,
    required this.tile,
    required this.value,
    required this.enabled,
    this.onChanged,
    this.onChanging,
  });

  @override
  final SettingTile tile;
  @override
  final List<String> value;
  @override
  final bool enabled;
  @override
  final ValueChanged<List<String>>? onChanged;
  @override
  final ValueChanged<List<String>>? onChanging;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    final selected = value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(tile, enabled: enabled),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final option in tile.choices.entries)
                FilterChip(
                  label: _choiceLabel(context, tile, option.key, option.value),
                  selected: selected.contains(option.key),
                  onSelected:
                      onChanged == null ||
                          !settingMultiChoiceCanToggle(
                            tile,
                            selected,
                            option.key,
                          )
                      ? null
                      : (on) => onChanged(
                          settingMultiChoiceToggled(
                            tile,
                            selected,
                            option.key,
                            on,
                          ),
                        ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// [SettingTileType.radioList]: one [ListTile] per choice, the selected one
/// checked.
class RadioListTileGroup extends StatelessWidget
    with SettingTileWidget<String?> {
  /// Shows [tile] with [value].
  const RadioListTileGroup({
    super.key,
    required this.tile,
    required this.value,
    required this.enabled,
    this.onChanged,
    this.onChanging,
  });

  @override
  final SettingTile tile;
  @override
  final String? value;
  @override
  final bool enabled;
  @override
  final ValueChanged<String?>? onChanged;
  @override
  final ValueChanged<String?>? onChanging;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (tile.hasOwnTitle) _header(tile, enabled: enabled),
        for (final option in tile.choices.entries)
          ListTile(
            title: _choiceLabel(context, tile, option.key, option.value),
            subtitle: tile.choiceSubtitles[option.key] == null
                ? null
                : Text(tile.choiceSubtitles[option.key]!),
            selected: option.key == value,
            trailing: option.key == value ? const Icon(Icons.check) : null,
            enabled: enabled,
            onTap: option.key == value || onChanged == null
                ? null
                : () => onChanged(option.key),
          ),
      ],
    );
  }
}
