import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:versi_tile_settings/versi_tile_settings.dart';

import 'layout.dart';
import 'tiles/actions.dart';
import 'tiles/choices.dart';
import 'tiles/display.dart';
import 'tiles/fields.dart';
import 'tiles/sliders.dart';
import 'tiles/visuals.dart';

/// The Material 3 settings framework: draws [SettingsActivity] screens with
/// Material 3 widgets.
///
/// * Layout: a split view (`flutter_split_view`): the category list beside
///   the selected page on wide windows, one pane at a time with a back
///   button on narrow ones. Pages are centred within
///   [SettingsActivity.maxPageWidth], with the scrollbar at the pane's right
///   edge and the category's floating action as an extended FAB.
/// * Tiles: `SwitchListTile`, `Slider` (click the value to type one; Enter
///   applies, Escape cancels), outlined `TextField`s, `DropdownButton`,
///   `SegmentedButton`, chips, Material buttons with confirm dialogs,
///   `fl_chart` line charts that zoom and pan, and `flutter_math_fork`
///   formulas.
///
/// It is desktop-first: the defaults come from [onPlatform], so on Windows,
/// macOS and Linux the tiles are compact, the scrollbar is always visible
/// and hints talk about clicking and the mouse wheel; on Android and iOS the
/// tiles keep the standard touch density and hints talk about tapping and
/// pinching.
///
/// To change how one tile type looks, set its [SettingTileType.builder] to
/// the constructor of your own [SettingTileWidget] after selecting the
/// framework, or override [setTileBuilders].
///
/// Needs a [MaterialApp] (or `Theme`, `Material`, `Navigator` and
/// `Overlay`) above the [SettingsActivity].
///
/// ```dart
/// SettingsUi.framework = MaterialSettingsUi(); // platform defaults
/// SettingsUi.framework = MaterialSettingsUi(density: VisualDensity.standard, alwaysShowScrollbar: false);
/// ```
class MaterialSettingsUi extends SettingsUi {
  /// Creates the Material 3 framework; null arguments use the platform's
  /// defaults (see the class documentation).
  MaterialSettingsUi({
    VisualDensity? density,
    bool? alwaysShowScrollbar,
    bool? pointerHints,
  }) : density =
           density ??
           onPlatform(
             all: VisualDensity.standard,
             windows: VisualDensity.compact,
             macos: VisualDensity.compact,
             linux: VisualDensity.compact,
           ),
       alwaysShowScrollbar = alwaysShowScrollbar ?? isDesktopPlatform,
       pointerHints =
           pointerHints ??
           onPlatform(
             all: false,
             web: true,
             windows: true,
             macos: true,
             linux: true,
           );

  /// Density of the list tiles, buttons and fields on the settings screens.
  /// Default: compact on desktop, standard elsewhere.
  final VisualDensity density;

  /// Whether page scrollbars stay visible (desktop) or only show while
  /// scrolling (touch). Default: true on desktop.
  final bool alwaysShowScrollbar;

  /// Whether hints are written for a mouse ("Click to type a value",
  /// "Scroll to zoom") rather than touch ("Tap", "Pinch"). Default: true on
  /// desktop and the web.
  final bool pointerHints;

  /// The selected framework when it is a [MaterialSettingsUi], else one
  /// with the platform defaults.
  static MaterialSettingsUi get current {
    final ui = SettingsUi.maybeFramework;
    return ui is MaterialSettingsUi ? ui : MaterialSettingsUi();
  }

  @override
  Widget buildLayout(
    BuildContext context, {
    required List<SettingCategory> categories,
    required ValueListenable<int> selectedIndex,
    required void Function(int index) select,
    required Widget Function(int index) page,
    required double categoryListWidth,
  }) => MaterialSettingsLayout(
    ui: this,
    categories: categories,
    selectedIndex: selectedIndex,
    select: select,
    page: page,
    categoryListWidth: categoryListWidth,
  );

  @override
  Widget buildPage(
    BuildContext context, {
    required SettingCategory category,
    SettingCategory? parent,
    required List<SettingTileView> tiles,
    required double maxWidth,
    Future<void> Function()? reset,
  }) => MaterialSettingsPage(
    ui: this,
    category: category,
    parent: parent,
    tiles: tiles,
    maxWidth: maxWidth,
    reset: reset,
  );

  @override
  void setTileBuilders() {
    SettingTileType.heading.builder = HeadingTile.new;
    SettingTileType.subcategory.builder = SubcategoryTile.new;
    SettingTileType.description.builder = DescriptionTile.new;
    SettingTileType.message.builder = MessageTile.new;
    SettingTileType.keyValue.builder = KeyValueTile.new;
    SettingTileType.table.builder = TableTile.new;
    SettingTileType.code.builder = CodeTile.new;
    SettingTileType.legend.builder = LegendTile.new;
    SettingTileType.formula.builder = FormulaTile.new;
    SettingTileType.toggle.builder = ToggleTile.new;
    SettingTileType.text.builder = TextFieldTile.new;
    SettingTileType.numberField.builder =
        NumberFieldTile<double>.new as SettingTileBuilder<double?>?;
    SettingTileType.integerField.builder =
        NumberFieldTile<int>.new as SettingTileBuilder<int?>?;
    SettingTileType.dropdown.builder = DropdownTile.new;
    SettingTileType.segmentedChoice.builder = SegmentedChoiceTile.new;
    SettingTileType.choiceChips.builder = ChoiceChipsTile.new;
    SettingTileType.multiChoice.builder = MultiChoiceTile.new;
    SettingTileType.textChips.builder = TextChipsTile.new;
    SettingTileType.radioList.builder = RadioListTileGroup.new;
    SettingTileType.integerSlider.builder = SliderTile.new;
    SettingTileType.decimalSlider.builder = SliderTile.new;
    SettingTileType.percentageSlider.builder = SliderTile.new;
    SettingTileType.timeRange.builder = TimeRangeTile.new;
    SettingTileType.buttons.builder = ButtonsTile.new;
    SettingTileType.image.builder = ImageTile.new;
    SettingTileType.imageGallery.builder = ImageGalleryTile.new;
    SettingTileType.canvas.builder = CanvasTile.new;
    SettingTileType.lineChart.builder = LineChartTile.new;
  }
}
