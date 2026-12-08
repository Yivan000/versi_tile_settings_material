import 'package:flutter/material.dart';
import 'package:flutter_split_view/flutter_split_view.dart';
import 'package:versi_tile_settings/versi_tile_settings.dart';

import 'material_settings_ui.dart';
import 'tiles/actions.dart';

/// The Material 3 screen layout ([MaterialSettingsUi.buildLayout]): a
/// `SplitView` with the category list as its first pane and the selected
/// category's page as its second (one pane at a time on narrow screens).
class MaterialSettingsLayout extends StatelessWidget {
  /// Lays out [details] with [ui]'s density.
  const MaterialSettingsLayout({super.key, required this.ui, required this.details});

  /// The framework (for its density).
  final MaterialSettingsUi ui;

  /// The categories and pages to show.
  final SettingsLayoutDetails details;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SplitView.material(
      childWidth: details.categoryListWidth,
      placeholder: details.buildPage(details.selectedIndex.value),
      child: Theme(
        data: theme.copyWith(visualDensity: ui.density),
        child: ValueListenableBuilder<int>(
          valueListenable: details.selectedIndex,
          builder: (context2, selectedIndex, _) {
            final categories = details.categories;
            // Its own Material: on narrow screens the list sits on a coloured
            // page, which would hide the rows' selection colour and ripples.
            return Material(
              type: MaterialType.transparency,
              child: ListView.builder(
              itemCount: categories.length,
              itemBuilder: (context3, index) {
                final category = categories[index];
                if (!category.isVisible) return const SizedBox.shrink();
                final split = SplitView.of(context3);
                return ListTile(
                  key: ValueKey(category.id),
                  style: split.isSecondaryVisible ? ListTileStyle.drawer : ListTileStyle.list,
                  dense: split.isSecondaryVisible,
                  selectedTileColor: theme.primaryColor.withValues(alpha: .12),
                  title: Text(category.title),
                  leading: Icon(category.icon),
                  selected: selectedIndex == index,
                  onTap: () {
                    details.select(index);
                    split.setSecondary(details.buildPage(index));
                  },
                );
              },
              ),
            );
          },
        ),
      ),
    );
  }
}

/// One category's page in Material 3 ([MaterialSettingsUi.buildPage]).
///
/// The list spans the whole pane, so its scrollbar sits at the pane's right
/// edge; the tiles are centred within [SettingsPageDetails.maxWidth] by side
/// padding. On narrow screens a back row returns to the category list. The
/// category's floating action is an extended FAB.
class MaterialSettingsPage extends StatefulWidget {
  /// Lays out [details] with [ui]'s density and scrollbar behaviour.
  const MaterialSettingsPage({super.key, required this.ui, required this.details});

  /// The framework (density, scrollbar).
  final MaterialSettingsUi ui;

  /// The category and its built tiles.
  final SettingsPageDetails details;

  @override
  State<MaterialSettingsPage> createState() => _MaterialSettingsPageState();
}

class _MaterialSettingsPageState extends State<MaterialSettingsPage> {
  // The Scrollbar and the ListView share this controller. Without it the
  // Scrollbar falls back to the PrimaryScrollController, which is not
  // attached to this list ("The Scrollbar's ScrollController has no
  // ScrollPosition attached").
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// [entry]'s widget, with a reset button after it for
  /// [SettingTile.showReset].
  Widget _tile(SettingsPageTile entry) {
    final tile = entry.tile;
    if (!tile.showReset || !tile.canReset) return entry.child;
    final atDefault = tile.isAtDefault;
    return Row(
      children: [
        Expanded(child: entry.child),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: IconButton(
            icon: const Icon(Icons.restart_alt),
            tooltip: atDefault ? 'At default' : 'Reset to default',
            onPressed: entry.enabled && !atDefault ? tile.reset : null,
          ),
        ),
      ],
    );
  }

  Future<void> _resetCategory(SettingsPageDetails details) async {
    final confirmed = await showSettingConfirmation(
      context,
      SettingConfirmation(
        title: 'Reset ${details.category.title}?',
        message: 'Every setting on this page goes back to its default.',
        confirmLabel: 'Reset',
      ),
    );
    if (confirmed == true) await details.reset!();
  }

  @override
  Widget build(BuildContext context) {
    final details = widget.details;
    final category = details.category;
    final theme = Theme.of(context);
    final narrow = !SplitView.of(context).isSecondaryVisible;
    final action = category.floatingAction;

    Widget list(double width) {
      final side = ((width - details.maxWidth) / 2).clamp(0.0, double.infinity);
      return Scrollbar(
        controller: _scroll,
        thumbVisibility: widget.ui.alwaysShowScrollbar,
        child: ListView(
          controller: _scroll,
          primary: false,
          padding: EdgeInsets.fromLTRB(side, 0, side, action == null ? 16 : 96),
          children: [
            if (narrow)
              ListTile(
                dense: true,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: () => SplitView.of(context).pop(),
                ),
                title: Text(category.title),
              ),
            if (category.description != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(
                  category.description!,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            for (final entry in details.tiles) _tile(entry),
            if (details.reset != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 16, 8, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Reset to defaults'),
                    style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
                    onPressed: () => _resetCategory(details),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return Theme(
      data: theme.copyWith(visualDensity: widget.ui.density),
      child: Scaffold(
        body: LayoutBuilder(builder: (context, constraints) => list(constraints.maxWidth)),
        floatingActionButton: action == null ? null : SettingFloatingAction(action: action),
      ),
    );
  }
}
