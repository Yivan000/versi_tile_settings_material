/// Material UI framework for `versi_tile_settings`.
///
/// Select it once in `main()`:
///
/// ```dart
/// import 'package:versi_tile_settings_material3/versi_tile_settings_material3.dart';
///
/// void main() {
///   SettingsUi.framework = MaterialSettingsUi(); // UI framework of the settings screens
///   runApp(const MyApp());
/// }
/// ```
///
/// This library re-exports `package:versi_tile_settings/versi_tile_settings.dart`, so
/// one import gives the whole API.
library;

export 'package:versi_tile_settings/versi_tile_settings.dart';

export 'src/layout.dart' show MaterialSettingsLayout, MaterialSettingsPage;
export 'src/material_settings_ui.dart';
export 'src/tiles/actions.dart'
    show SettingActionButton, SettingFloatingAction, showSettingConfirmation;
export 'src/tiles/display.dart' show SettingLegendKey;
export 'src/zoomable_chart.dart';
