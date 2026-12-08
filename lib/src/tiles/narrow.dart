import 'package:flutter/widgets.dart';

/// Tiles narrower than this (phones in portrait, narrow windows) stack their
/// parts vertically instead of side by side.
const double kNarrowTileWidth = 480;

/// Builds [builder] with whether the space it gets is narrower than
/// [kNarrowTileWidth].
class NarrowBuilder extends StatelessWidget {
  /// Calls [builder] with `narrow`.
  const NarrowBuilder({super.key, required this.builder});

  /// Builds the tile for a narrow (true) or wide (false) space.
  final Widget Function(BuildContext context, bool narrow) builder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        builder(context, constraints.maxWidth < kNarrowTileWidth),
  );
}
