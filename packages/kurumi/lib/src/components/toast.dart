import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';
import 'package:oktoast/oktoast.dart';

/// Counts toasts of one kind that arrive while the previous one is still on
/// screen. Only one toast shows at a time, so a burst reads as one toast with
/// a count instead of a pile of toasts covering each other.
class ToastBurst {
  ToastBurst({DateTime Function()? now}) : _now = now ?? clock.now;

  final DateTime Function() _now;
  DateTime? _last;
  DateTime? _until;
  String? _first;
  var _count = 0;

  String label(String message, Duration visibleFor) {
    final now = _now();
    // A clock that went back (a restarted test clock) starts a new burst.
    final inBurst = switch ((_last, _until)) {
      (final last?, final until?) => !now.isBefore(last) && now.isBefore(until),
      _ => false,
    };
    _last = now;
    _until = now.add(visibleFor);
    if (!inBurst) {
      _first = message;
      _count = 1;
      return message;
    }

    _count++;
    if (message != _first) _first = null;
    return switch (_first) {
      null => '$message (+${_count - 1} more)',
      _ => '$message (×$_count)',
    };
  }
}

final infoToastBurst = ToastBurst();
final _errorBurst = ToastBurst();

const _kDefaultInfoDuration = Duration(seconds: 2);

void kurumiShowSuccessToast(
  BuildContext context,
  String message, {
  Duration? duration,
  Color? backgroundColor,
  TextStyle? textStyle,
}) => showToast(
  infoToastBurst.label(message, duration ?? _kDefaultInfoDuration),
  dismissOtherToast: true,
  position: ToastPosition.bottom,
  margin: const EdgeInsets.all(100),
  textPadding: const EdgeInsets.all(8),
  backgroundColor: backgroundColor,
  textStyle: textStyle,
  duration: duration,
);

void kurumiShowErrorToast(
  BuildContext context,
  String message, {
  Duration? duration,
}) => showToast(
  _errorBurst.label(message, duration ?? const Duration(seconds: 4)),
  dismissOtherToast: true,
  position: ToastPosition.bottom,
  margin: const EdgeInsets.symmetric(
    horizontal: 20,
    vertical: 60,
  ),
  textPadding: const EdgeInsets.symmetric(
    horizontal: 8,
    vertical: 4,
  ),
  duration: duration ?? const Duration(seconds: 4),
  backgroundColor: Theme.of(context).colorScheme.error,
  textStyle: TextStyle(
    color: Theme.of(context).colorScheme.onError,
    fontSize: 14,
    fontWeight: FontWeight.w500,
  ),
);

void kurumiShowSimpleSnackBar({
  required BuildContext context,
  required Widget content,
  Duration? duration,
  SnackBarBehavior? behavior,
  SnackBarAction? action,
}) {
  final snackBarBehavior = behavior ?? SnackBarBehavior.floating;
  final snackbar = SnackBar(
    action: action,
    persist: false,
    behavior: snackBarBehavior,
    duration: duration ?? const Duration(seconds: 4),
    elevation: 6,
    width: _calculateSnackBarWidth(context, snackBarBehavior),
    content: content,
  );
  ScaffoldMessenger.of(context).showSnackBar(snackbar);
}

double? _calculateSnackBarWidth(
  BuildContext context,
  SnackBarBehavior behavior,
) {
  if (behavior == SnackBarBehavior.fixed) return null;
  final width = MediaQuery.maybeWidthOf(context) ?? 400;

  return width > 400 ? 400 : width;
}
