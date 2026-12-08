import 'package:flutter/material.dart';
import 'package:versi_tile_settings/versi_tile_settings.dart';

/// Shows [confirmation] as a Material [AlertDialog]; true when the user
/// pressed [SettingConfirmation.confirmLabel].
Future<bool?> showSettingConfirmation(
  BuildContext context,
  SettingConfirmation confirmation,
) => showDialog<bool>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(confirmation.title),
    content: Text(confirmation.message),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: Text(confirmation.cancelLabel),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, true),
        child: Text(confirmation.confirmLabel),
      ),
    ],
  ),
);

Future<void> _run(BuildContext context, SettingAction action) =>
    runSettingAction(
      action,
      (confirmation) => showSettingConfirmation(context, confirmation),
    );

Widget? _icon(SettingAction action) {
  if (action.busy) {
    return const SizedBox.square(
      dimension: 16,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
  }
  return action.icon == null ? null : Icon(action.icon);
}

/// A [SettingAction] as a Material 3 button of its [SettingAction.style]
/// (filled, tonal, outlined, text or destructive), asking first when it has
/// a [SettingAction.confirm].
class SettingActionButton extends StatelessWidget {
  /// Shows [action]; [enabled] false disables it.
  const SettingActionButton({
    super.key,
    required this.action,
    this.enabled = true,
  });

  /// The button description.
  final SettingAction action;

  /// False disables the button even when it has an [SettingAction.onPressed].
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final onPressed = (enabled && action.onPressed != null)
        ? () => _run(context, action)
        : null;
    final icon = _icon(action);
    final label = Text(action.label);
    final colors = Theme.of(context).colorScheme;
    final Widget button = switch (action.style) {
      SettingActionStyle.filled =>
        icon == null
            ? FilledButton(onPressed: onPressed, child: label)
            : FilledButton.icon(onPressed: onPressed, icon: icon, label: label),
      SettingActionStyle.tonal =>
        icon == null
            ? FilledButton.tonal(onPressed: onPressed, child: label)
            : FilledButton.tonalIcon(
                onPressed: onPressed,
                icon: icon,
                label: label,
              ),
      SettingActionStyle.outlined =>
        icon == null
            ? OutlinedButton(onPressed: onPressed, child: label)
            : OutlinedButton.icon(
                onPressed: onPressed,
                icon: icon,
                label: label,
              ),
      SettingActionStyle.text =>
        icon == null
            ? TextButton(onPressed: onPressed, child: label)
            : TextButton.icon(onPressed: onPressed, icon: icon, label: label),
      SettingActionStyle.destructive => TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: colors.error),
        onPressed: onPressed,
        icon: icon ?? const Icon(Icons.warning_amber),
        label: label,
      ),
    };
    return action.tooltip == null
        ? button
        : Tooltip(message: action.tooltip!, child: button);
  }
}

/// [SettingTileType.buttons]: the tile's actions in a wrapping row.
class ButtonsTile extends StatelessWidget with SettingTileWidget<void> {
  /// Shows [tile] with [value].
  const ButtonsTile({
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        children: [
          for (final action in tile.actions)
            SettingActionButton(action: action, enabled: enabled),
        ],
      ),
    );
  }
}

/// A category's [SettingCategory.floatingAction] as an extended FAB (greyed
/// out while its [SettingAction.onPressed] is null).
class SettingFloatingAction extends StatelessWidget {
  /// Shows [action].
  const SettingFloatingAction({super.key, required this.action});

  /// The button description.
  final SettingAction action;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final enabled = action.onPressed != null;
    return FloatingActionButton.extended(
      onPressed: enabled ? () => _run(context, action) : null,
      backgroundColor: enabled ? null : colors.surfaceContainerHighest,
      foregroundColor: enabled ? null : colors.onSurfaceVariant,
      icon: _icon(action),
      label: Text(action.label),
      tooltip: action.tooltip,
    );
  }
}
