import 'package:flutter/material.dart';
import 'package:flutter_split_view/flutter_split_view.dart';

import 'package:versi_tile_settings/versi_tile_settings.dart';

import 'narrow.dart';
import 'actions.dart';

const _padding = EdgeInsets.symmetric(horizontal: 16, vertical: 6);

/// [SettingTileType.heading]: a small-capitals section label, or a tappable
/// [ListTile] with [SettingTile.onTap].
class HeadingTile extends StatelessWidget with SettingTileWidget<void> {
  /// Shows [tile] with [value].
  const HeadingTile({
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
  final void value;
  @override
  final bool enabled;
  @override
  final ValueChanged<void>? onChanged;
  @override
  final ValueChanged<void>? onChanging;

  @override
  Widget build(BuildContext context) {
    if (tile.onTap != null) {
      return ListTile(
        title: Text(tile.title),
        subtitle: tile.subtitle == null ? null : Text(tile.subtitle!),
        onTap: () => tile.onTap!(context),
      );
    }
    return Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      alignment: Alignment.bottomLeft,
      child: Text(
        tile.title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

/// [SettingTileType.subcategory]: a [ListTile] with a chevron that pushes the
/// subcategory's page onto the page pane (its page has a back row).
class SubcategoryTile extends StatelessWidget with SettingTileWidget<void> {
  /// Shows [tile] with [value].
  const SubcategoryTile({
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
  final void value;
  @override
  final bool enabled;
  @override
  final ValueChanged<void>? onChanged;
  @override
  final ValueChanged<void>? onChanging;

  void _open(BuildContext context) {
    final category = tile.category!;
    SplitView.of(context)
        .push(SettingsList.of(context).page(category), title: category.title);
    category.onTap();
  }

  @override
  Widget build(BuildContext context) => ListTile(
    enabled: enabled,
    leading: tile.icon == kEmptyIcon ? null : Icon(tile.icon),
    title: Text(tile.title),
    subtitle: tile.subtitle == null ? null : Text(tile.subtitle!),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => _open(context),
  );
}

/// [SettingTileType.description]: a bold lead and a muted paragraph.
class DescriptionTile extends StatelessWidget with SettingTileWidget<void> {
  /// Shows [tile] with [value].
  const DescriptionTile({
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
  final void value;
  @override
  final bool enabled;
  @override
  final ValueChanged<void>? onChanged;
  @override
  final ValueChanged<void>? onChanging;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (tile.title.isNotEmpty)
            Text(tile.title, style: theme.textTheme.titleSmall),
          if (tile.subtitle != null)
            Text(
              tile.subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: switch (tile.severity) {
                  SettingSeverity.info => theme.colorScheme.onSurfaceVariant,
                  SettingSeverity.success => theme.colorScheme.primary,
                  SettingSeverity.warning => theme.colorScheme.tertiary,
                  SettingSeverity.error => theme.colorScheme.error,
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// [SettingTileType.message]: a severity-coloured banner with actions.
class MessageTile extends StatelessWidget with SettingTileWidget<void> {
  /// Shows [tile] with [value].
  const MessageTile({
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
  final void value;
  @override
  final bool enabled;
  @override
  final ValueChanged<void>? onChanged;
  @override
  final ValueChanged<void>? onChanging;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (background, foreground, icon) = switch (tile.severity) {
      SettingSeverity.error => (
        colors.errorContainer,
        colors.onErrorContainer,
        Icons.error_outline,
      ),
      SettingSeverity.warning => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
        Icons.warning_amber,
      ),
      SettingSeverity.success => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
        Icons.check_circle_outline,
      ),
      SettingSeverity.info => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
        Icons.info_outline,
      ),
    };
    return NarrowBuilder(
      builder: (context, narrow) =>
          _build(context, narrow, background, foreground, icon),
    );
  }

  Widget _build(
    BuildContext context,
    bool narrow,
    Color background,
    Color foreground,
    IconData icon,
  ) {
    final banner = Padding(
      padding: _padding,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(tile.icon == kEmptyIcon ? icon : tile.icon, color: foreground),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tile.title, style: TextStyle(color: foreground)),
                  if (tile.subtitle != null)
                    Text(
                      tile.subtitle!,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: foreground),
                    ),
                ],
              ),
            ),
            if (!narrow)
              for (final action in tile.actions)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: SettingActionButton(action: action, enabled: enabled),
                ),
          ],
        ),
      ),
    );
    // Narrow screens: the actions go under the text.
    if (!narrow || tile.actions.isEmpty) return banner;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        banner,
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
          child: Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final action in tile.actions)
                SettingActionButton(action: action, enabled: enabled),
            ],
          ),
        ),
      ],
    );
  }
}

/// [SettingTileType.keyValue]: "label  value" with an optional status icon.
class KeyValueTile extends StatelessWidget with SettingTileWidget<String?> {
  /// Shows [tile] with [value].
  const KeyValueTile({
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
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
      color: enabled ? null : theme.disabledColor,
    );
    final icon = tile.readIcon?.call() ?? tile.icon;
    final color = tile.readColor != null ? tile.readColor!() : tile.color;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      child: Row(
        children: [
          if (icon != kEmptyIcon) ...[
            Icon(icon, size: 14, color: enabled ? color : theme.disabledColor),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tile.title, style: style),
                if (tile.subtitle != null)
                  Text(
                    tile.subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Long values (paths, URLs) wrap instead of pushing past the edge.
          Flexible(
            child: Text(
              value ?? '–',
              textAlign: TextAlign.end,
              style: style?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// [SettingTileType.table]: rows of small text, the first one bold.
class TableTile extends StatelessWidget with SettingTileWidget<void> {
  /// Shows [tile] with [value].
  const TableTile({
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
  final void value;
  @override
  final bool enabled;
  @override
  final ValueChanged<void>? onChanged;
  @override
  final ValueChanged<void>? onChanging;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall;
    final rows = tile.rows;
    if (rows.isEmpty) return const SizedBox.shrink();
    final columns = rows.map((r) => r.length).reduce((a, b) => a > b ? a : b);
    final flex = tile.columnFlex ?? List.filled(columns, 1);
    return Padding(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (tile.hasOwnTitle)
            Text(tile.title, style: theme.textTheme.titleSmall),
          for (var r = 0; r < rows.length; r++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  for (var c = 0; c < columns; c++)
                    Expanded(
                      flex: c < flex.length ? flex[c] : 1,
                      child: Text(
                        c < rows[r].length ? rows[r][c] : '',
                        textAlign: c == 0 ? TextAlign.start : TextAlign.end,
                        style: (r == 0 && tile.hasHeaderRow)
                            ? small?.copyWith(fontWeight: FontWeight.w600)
                            : small?.copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// [SettingTileType.code]: selectable monospace text that scrolls sideways.
class CodeTile extends StatelessWidget with SettingTileWidget<String> {
  /// Shows [tile] with [value].
  const CodeTile({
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
  final String value;
  @override
  final bool enabled;
  @override
  final ValueChanged<String>? onChanged;
  @override
  final ValueChanged<String>? onChanging;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (tile.hasOwnTitle)
            Text(tile.title, style: theme.textTheme.labelMedium),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SelectableText(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// [SettingTileType.legend]: a wrap of [SettingLegendKey]s.
class LegendTile extends StatelessWidget with SettingTileWidget<void> {
  /// Shows [tile] with [value].
  const LegendTile({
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
  final void value;
  @override
  final bool enabled;
  @override
  final ValueChanged<void>? onChanged;
  @override
  final ValueChanged<void>? onChanging;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: _padding,
      child: Wrap(
        spacing: 16,
        runSpacing: 4,
        children: [
          for (final entry in tile.legend) SettingLegendKey(entry: entry),
        ],
      ),
    );
  }
}

/// One [SettingLegendEntry]: its mark and label.
class SettingLegendKey extends StatelessWidget {
  /// Shows [entry].
  const SettingLegendKey({super.key, required this.entry});

  /// The colour key.
  final SettingLegendEntry entry;

  @override
  Widget build(BuildContext context) {
    final color = entry.color;
    final mark = switch (entry.shape) {
      SettingLegendShape.ring => Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 3),
        ),
      ),
      SettingLegendShape.dot => Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
      SettingLegendShape.line => Container(width: 18, height: 3, color: color),
      SettingLegendShape.dashedLine => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 7, height: 3, color: color),
          const SizedBox(width: 4),
          Container(width: 7, height: 3, color: color),
        ],
      ),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 6),
        Text(entry.label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
