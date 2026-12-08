import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:versi_tile_settings/versi_tile_settings.dart';

import 'narrow.dart';

import '../material_settings_ui.dart';

/// Integer, decimal and percentage sliders. The thumb follows the drag
/// locally; [SettingTile.onChanging] hears every step and the value is
/// committed once on release. Clicking (tapping) the value shown beside the
/// slider lets you type an exact value; Enter applies it (clamped to the
/// range and snapped to the step), Escape or leaving the field cancels.
///
/// Without a subtitle the slider is one compact row ("title  slider  value");
/// with one, the title and value sit above the slider.
class SliderTile extends StatefulWidget with SettingTileWidget<double> {
  /// Shows [tile]; the hint is worded for a mouse when
  /// [MaterialSettingsUi.pointerHints] is set.
  const SliderTile({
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
  final double value;
  @override
  final bool enabled;
  @override
  final ValueChanged<double>? onChanged;
  @override
  final ValueChanged<double>? onChanging;

  @override
  State<SliderTile> createState() => _SliderTileState();
}

class _SliderTileState extends State<SliderTile> {
  double? _dragging;
  bool _editing = false;
  final _text = TextEditingController();
  final _focus = FocusNode();

  SettingTile get tile => widget.tile;
  SettingSliderLogic get logic => SettingSliderLogic(tile);

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus && _editing) setState(() => _editing = false);
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startEditing(double value) {
    _text.text = logic.editText(value);
    _text.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _text.text.length,
    );
    setState(() => _editing = true);
    _focus.requestFocus();
  }

  void _submit(String text) {
    final position = logic.parseTyped(text);
    setState(() => _editing = false);
    final onChanged = widget.onChanged;
    if (position == null || onChanged == null) return;
    // Like a drag: onChanging hears the value, then it is committed.
    widget.onChanging?.call(position);
    onChanged(position);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;
    final value = logic.clamp(_dragging ?? widget.value);
    final label = logic.label(value);
    final theme = Theme.of(context);
    final slider = Slider(
      value: value,
      min: logic.min,
      max: logic.max,
      divisions: logic.divisions,
      label: label,
      onChanged: enabled
          ? (v) {
              setState(() => _dragging = v);
              widget.onChanging?.call(v);
            }
          : null,
      onChangeEnd: enabled
          ? (v) {
              setState(() => _dragging = null);
              widget.onChanged!(v);
            }
          : null,
    );
    final valueStyle = theme.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w600,
      color: enabled ? theme.colorScheme.primary : theme.disabledColor,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final Widget valueText = _editing && enabled
        ? SizedBox(
            width: 96,
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.escape): () =>
                    setState(() => _editing = false),
              },
              child: TextField(
                controller: _text,
                focusNode: _focus,
                autofocus: true,
                textAlign: TextAlign.end,
                style: valueStyle,
                keyboardType: TextInputType.numberWithOptions(
                  decimal: !logic.isInteger,
                  signed: logic.signed,
                ),
                textInputAction: TextInputAction.done,
                onSubmitted: _submit,
                decoration: InputDecoration(
                  isDense: true,
                  suffixText: logic.editSuffix,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 6,
                  ),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
          )
        : Tooltip(
            message: enabled
                ? (MaterialSettingsUi.current.pointerHints
                      ? 'Click to type a value'
                      : 'Tap to type a value')
                : '',
            child: InkWell(
              borderRadius: BorderRadius.circular(4),
              mouseCursor: enabled ? SystemMouseCursors.click : null,
              onTap: enabled ? () => _startEditing(value) : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  label,
                  style: enabled
                      ? valueStyle?.copyWith(
                          decoration: TextDecoration.underline,
                          decorationStyle: TextDecorationStyle.dotted,
                          decorationColor: theme.colorScheme.primary,
                        )
                      : valueStyle,
                ),
              ),
            ),
          );
    if (!tile.showIndicator) {
      return ListTile(
        title: Text(tile.title),
        subtitle: tile.subtitle == null ? null : Text(tile.subtitle!),
      );
    }
    // Compact row (no subtitle): "title  [slider]  value", e.g. one per solenoid.
    // On narrow screens the title and value sit above the slider.
    if (tile.subtitle == null) {
      final title = Text(
        tile.title,
        // The same style as a ListTile title (toggles, drop-downs, ...).
        style: (theme.listTileTheme.titleTextStyle ?? theme.textTheme.bodyLarge)
            ?.copyWith(color: enabled ? null : theme.disabledColor),
      );
      return NarrowBuilder(
        builder: (context, narrow) => narrow
            ? Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(child: title),
                        valueText,
                      ],
                    ),
                    slider,
                  ],
                ),
              )
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    SizedBox(width: 150, child: title),
                    Expanded(child: slider),
                    SizedBox(
                      width: 100,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: valueText,
                      ),
                    ),
                  ],
                ),
              ),
      );
    }
    return Column(
      children: [
        ListTile(
          title: Text(tile.title),
          subtitle: Text(tile.subtitle!),
          trailing: valueText,
          enabled: enabled,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: slider,
        ),
      ],
    );
  }
}
