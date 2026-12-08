import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import 'package:versi_tile_settings/versi_tile_settings.dart';

import '../material_settings_ui.dart';
import '../zoomable_chart.dart';

const _padding = EdgeInsets.symmetric(horizontal: 16, vertical: 8);

Widget _titled(BuildContext context, SettingTile tile, Widget child) {
  final theme = Theme.of(context);
  final hasTitle = tile.hasOwnTitle;
  return Padding(
    padding: _padding,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasTitle) Text(tile.title, style: theme.textTheme.titleSmall),
        if (tile.subtitle != null)
          Text(
            tile.subtitle!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        if (hasTitle || tile.subtitle != null) const SizedBox(height: 6),
        child,
      ],
    ),
  );
}

/// [SettingTileType.image]: the image (or its placeholder on black) with
/// rounded corners and the tile's painter on top.
class ImageTile extends StatelessWidget
    with SettingTileWidget<SettingImageBytes?> {
  /// Shows [tile] with [value].
  const ImageTile({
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
  final SettingImageBytes? value;
  @override
  final bool enabled;
  @override
  final ValueChanged<SettingImageBytes?>? onChanged;
  @override
  final ValueChanged<SettingImageBytes?>? onChanging;

  @override
  Widget build(BuildContext context) {
    final bytes = value;
    final painter = tile.painter?.call(context);
    return _titled(
      context,
      tile,
      AspectRatio(
        aspectRatio: tile.aspectRatio,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (bytes != null)
                // The box has the image's aspect ratio, so fill maps pixels linearly.
                Image.memory(bytes, fit: BoxFit.fill, gaplessPlayback: true)
              else
                ColoredBox(
                  color: Colors.black,
                  child: Center(
                    child: Text(
                      tile.placeholder,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                ),
              if (painter != null) CustomPaint(painter: painter),
            ],
          ),
        ),
      ),
    );
  }
}

/// [SettingTileType.imageGallery]: the images in a row, stacked below
/// [SettingTile.minGalleryWidth].
class ImageGalleryTile extends StatelessWidget
    with SettingTileWidget<List<SettingImageBytes?>> {
  /// Shows [tile] with [value].
  const ImageGalleryTile({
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
  final List<SettingImageBytes?> value;
  @override
  final bool enabled;
  @override
  final ValueChanged<List<SettingImageBytes?>>? onChanged;
  @override
  final ValueChanged<List<SettingImageBytes?>>? onChanging;

  @override
  Widget build(BuildContext context) {
    final bytes = value;
    final theme = Theme.of(context);
    final views = [
      for (var i = 0; i < tile.images.length; i++)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tile.images[i].title, style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            AspectRatio(
              aspectRatio: tile.images[i].aspectRatio,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (i < bytes.length && bytes[i] != null)
                      Image.memory(
                        bytes[i]!,
                        fit: BoxFit.fill,
                        gaplessPlayback: true,
                      )
                    else
                      ColoredBox(
                        color: Colors.black,
                        child: Center(
                          child: Text(
                            tile.images[i].placeholder,
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                      ),
                    if (tile.images[i].painter case final painter?)
                      CustomPaint(painter: painter(context)),
                  ],
                ),
              ),
            ),
          ],
        ),
    ];
    return _titled(
      context,
      tile,
      LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < tile.minGalleryWidth) {
            return Column(
              children: [
                for (var i = 0; i < views.length; i++) ...[
                  if (i > 0) const SizedBox(height: 12),
                  views[i],
                ],
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < views.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: views[i]),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// [SettingTileType.canvas]: the tile's painter in an outlined box.
class CanvasTile extends StatelessWidget with SettingTileWidget<void> {
  /// Shows [tile] with [value].
  const CanvasTile({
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
    return _titled(
      context,
      tile,
      Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        padding: const EdgeInsets.all(8),
        child: AspectRatio(
          aspectRatio: tile.aspectRatio,
          child: CustomPaint(
            painter: tile.painter?.call(context),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

/// [SettingTileType.lineChart]: an fl_chart [LineChart] in a
/// [ZoomableChart].
class LineChartTile extends StatelessWidget with SettingTileWidget<void> {
  /// Shows [tile]; the zoom hint is worded for a mouse when
  /// [MaterialSettingsUi.pointerHints] is set.
  const LineChartTile({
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
    final chart = tile.chart;
    if (chart == null) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;
    final palette = [
      colors.primary,
      colors.outline,
      colors.tertiary,
      colors.secondary,
    ];

    SideTitles ticks(String Function(double) text, {double reserved = 40}) =>
        SideTitles(
          showTitles: true,
          reservedSize: reserved,
          getTitlesWidget: (value, meta) => SideTitleWidget(
            meta: meta,
            child: Text(text(value), style: const TextStyle(fontSize: 10)),
          ),
        );

    return _titled(
      context,
      tile,
      ZoomableChart(
        height: chart.height,
        pointerHints: MaterialSettingsUi.current.pointerHints,
        bounds: chart.bounds,
        chart: (view) => LineChart(
          LineChartData(
            minX: view.left,
            maxX: view.right,
            minY: view.top,
            maxY: view.bottom,
            clipData: const FlClipData.all(),
            lineBarsData: [
              for (var i = 0; i < chart.series.length; i++)
                LineChartBarData(
                  spots: [
                    for (final p in chart.series[i].points) FlSpot(p.dx, p.dy),
                  ],
                  color: chart.series[i].color ?? palette[i % palette.length],
                  barWidth: chart.series[i].width,
                  dashArray: chart.series[i].dashArray,
                  dotData: const FlDotData(show: false),
                ),
            ],
            extraLinesData: ExtraLinesData(
              horizontalLines: [
                for (final m in chart.markers)
                  if (m.y >= view.top && m.y <= view.bottom)
                    HorizontalLine(
                      y: m.y,
                      color: m.color ?? colors.tertiary,
                      strokeWidth: 1,
                      dashArray: [4, 4],
                      label: HorizontalLineLabel(
                        show: true,
                        alignment: Alignment.topRight,
                        style: TextStyle(
                          fontSize: 10,
                          color: m.color ?? colors.tertiary,
                        ),
                        labelResolver: (_) => m.label,
                      ),
                    ),
              ],
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              leftTitles: AxisTitles(
                axisNameWidget: Text(
                  chart.yTitle,
                  style: const TextStyle(fontSize: 11),
                ),
                axisNameSize: 18,
                sideTitles: ticks(
                  chart.yTickLabel == null
                      ? (v) => v.toStringAsFixed(tickDecimals(view.height))
                      : (v) => chart.yTickLabel!(v, view),
                ),
              ),
              bottomTitles: AxisTitles(
                axisNameWidget: Text(
                  chart.xTitle,
                  style: const TextStyle(fontSize: 11),
                ),
                axisNameSize: 18,
                sideTitles: ticks(
                  (v) => v.toStringAsFixed(tickDecimals(view.width)),
                  reserved: 24,
                ),
              ),
            ),
            gridData: const FlGridData(drawVerticalLine: false),
            borderData: FlBorderData(show: false),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipColor: (_) => colors.inverseSurface,
                getTooltipItems: (spots) => [
                  for (final s in spots)
                    LineTooltipItem(
                      chart.tooltip?.call(s.barIndex, Offset(s.x, s.y)) ??
                          '${chart.series[s.barIndex].label}\n${s.x.toStringAsFixed(1)}, ${s.y.toStringAsFixed(1)}',
                      TextStyle(color: colors.onInverseSurface, fontSize: 11),
                    ),
                ],
              ),
            ),
          ),
          duration: Duration.zero,
        ),
      ),
    );
  }
}

/// [SettingTileType.formula]: LaTeX formulas (flutter_math_fork) on a tinted
/// panel, each scrolling sideways when too wide.
class FormulaTile extends StatelessWidget with SettingTileWidget<List<String>> {
  /// Shows [tile] with [value].
  const FormulaTile({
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
    final formulas = value;
    final theme = Theme.of(context);
    return Padding(
      padding: _padding,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(
            alpha: 0.5,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final f in formulas)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Math.tex(
                    f,
                    textStyle: TextStyle(
                      fontSize: 15,
                      color: theme.colorScheme.onSurface,
                    ),
                    onErrorFallback: (e) => Text(
                      e.message,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
