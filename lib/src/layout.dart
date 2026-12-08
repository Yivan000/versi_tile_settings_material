import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter_split_view/flutter_split_view.dart';
import 'package:versi_tile_settings/versi_tile_settings.dart';

import 'material_settings_ui.dart';
import 'tiles/actions.dart';

/// The Material 3 screen layout ([MaterialSettingsUi.buildLayout]): a
/// `SplitView` with the category list as its first pane and the selected
/// category's page as its second (one pane at a time on narrow screens).
class MaterialSettingsLayout extends StatelessWidget {
  /// Lays out [categories] with [ui]'s density (see [SettingsUi.buildLayout]).
  const MaterialSettingsLayout({
    super.key,
    required this.ui,
    required this.categories,
    required this.selectedIndex,
    required this.select,
    required this.page,
    required this.categoryListWidth,
  });

  /// The framework (for its density).
  final MaterialSettingsUi ui;

  /// Every category in list order, including hidden ones.
  final List<SettingCategory> categories;

  /// Index into [categories] of the selected category.
  final ValueListenable<int> selectedIndex;

  /// Selects category `index` (updates [selectedIndex], runs its onTap).
  final void Function(int index) select;

  /// The page of category `index`.
  final Widget Function(int index) page;

  /// Width of the category list beside the page on wide screens.
  final double categoryListWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SplitView.material(
      childWidth: categoryListWidth,
      placeholder: page(selectedIndex.value),
      child: Theme(
        data: theme.copyWith(visualDensity: ui.density),
        child: ValueListenableBuilder<int>(
          valueListenable: selectedIndex,
          builder: (context2, selected, _) {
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
                    style: split.isSecondaryVisible
                        ? ListTileStyle.drawer
                        : ListTileStyle.list,
                    dense: split.isSecondaryVisible,
                    selectedTileColor: theme.primaryColor.withValues(
                      alpha: .12,
                    ),
                    title: Text(category.title),
                    leading: Icon(category.icon),
                    selected: selected == index,
                    onTap: () {
                      select(index);
                      split.setSecondary(page(index));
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
/// edge; the tiles are centred within [maxWidth] by side padding. A back row
/// returns to the parent page on a subcategory's page, and to the category
/// list on narrow screens. The category's floating action is an extended FAB.
class MaterialSettingsPage extends StatefulWidget {
  /// Lays out [category]'s [tiles] with [ui]'s density and scrollbar
  /// behaviour (see [SettingsUi.buildPage]).
  const MaterialSettingsPage({
    super.key,
    required this.ui,
    required this.category,
    this.parent,
    required this.tiles,
    required this.maxWidth,
    this.reset,
  });

  /// The framework (density, scrollbar).
  final MaterialSettingsUi ui;

  /// The category (title, description, floating action).
  final SettingCategory category;

  /// The category this subcategory's page was opened from, or null for a
  /// top-level category.
  final SettingCategory? parent;

  /// The visible tiles in page order, already built.
  final List<SettingTileView> tiles;

  /// Maximum width of the tiles.
  final double maxWidth;

  /// Resets the whole category, or null without [SettingCategory.showReset].
  final Future<void> Function()? reset;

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

  /// [view], with a reset button after it for [SettingTile.showReset].
  Widget _tile(SettingTileView view) {
    final tile = view.tile;
    if (!tile.showReset || !tile.canReset) return view;
    final atDefault = tile.isAtDefault;
    return Row(
      children: [
        Expanded(child: view),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: IconButton(
            icon: const Icon(Icons.restart_alt),
            tooltip: atDefault ? 'At default' : 'Reset to default',
            onPressed: view.enabled && !atDefault ? tile.reset : null,
          ),
        ),
      ],
    );
  }

  Future<void> _resetCategory() async {
    final confirmed = await showSettingConfirmation(
      context,
      SettingConfirmation(
        title: 'Reset ${widget.category.title}?',
        message: widget.category.subcategories.isEmpty
            ? 'Every setting on this page goes back to its default.'
            : 'Every setting on this page and its sub-pages goes back to its default.',
        confirmLabel: 'Reset',
      ),
    );
    if (confirmed == true) await widget.reset!();
  }

  @override
  Widget build(BuildContext context) {
    final category = widget.category;
    final theme = Theme.of(context);
    final narrow = !SplitView.of(context).isSecondaryVisible;
    final parent = widget.parent;
    final action = category.floatingAction;

    Widget list(double width) {
      final side = ((width - widget.maxWidth) / 2).clamp(0.0, double.infinity);
      return Scrollbar(
        controller: _scroll,
        thumbVisibility: widget.ui.alwaysShowScrollbar,
        child: ListView(
          controller: _scroll,
          primary: false,
          padding: EdgeInsets.fromLTRB(side, 0, side, action == null ? 16 : 96),
          children: [
            if (narrow || parent != null)
              ListTile(
                dense: true,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  tooltip: parent == null
                      ? MaterialLocalizations.of(context).backButtonTooltip
                      : 'Back to ${parent.title}',
                  onPressed: () => SplitView.of(context).pop(),
                ),
                title: Text(category.title),
              ),
            if (category.description != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(
                  category.description!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            for (final view in widget.tiles) _tile(view),
            if (widget.reset != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 16, 8, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Reset to defaults'),
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                    ),
                    onPressed: _resetCategory,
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
        body: LayoutBuilder(
          builder: (context, constraints) => list(constraints.maxWidth),
        ),
        floatingActionButton: action == null
            ? null
            : SettingFloatingAction(action: action),
      ),
    );
  }
}
