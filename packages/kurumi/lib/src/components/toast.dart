import 'package:material_ui/material_ui.dart';
import 'package:oktoast/oktoast.dart';

/// Counts toasts of one kind that arrive while the previous one is still on
/// screen. Only one toast shows at a time, so a burst reads as one toast with
/// a count instead of a pile of toasts covering each other.
class ToastBurst {
  String? _first;
  var _count = 0;

  String label(String message, {required bool previousShowing}) {
    if (!previousShowing) {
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

final _infoBurst = ToastBurst();
final _errorBurst = ToastBurst();
_ShownToast? _infoToast;
_ShownToast? _errorToast;

/// A toast enters the overlay on the next frame, so until then it counts as
/// on screen. After that, the overlay says whether it still is; it also stops
/// being mounted when the whole overlay goes away.
class _ShownToast {
  _ShownToast(this.future) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _inserting = false);
  }

  final ToastFuture future;
  var _inserting = true;

  bool get showing => !future.dismissed && (_inserting || future.mounted);
}

bool _showing(_ShownToast? toast) => toast?.showing ?? false;

/// While an error is on screen, info toasts are skipped so they can't
/// replace it before it is read.
bool isErrorToastShowing() => _showing(_errorToast);

/// Shows an info toast in place of the one on screen, counting bursts.
/// [display] receives the label to show and returns the toast it showed.
void showInfoToastOnce(
  String message,
  ToastFuture Function(String label) display,
) {
  if (isErrorToastShowing()) return;
  _infoToast = _ShownToast(
    display(_infoBurst.label(message, previousShowing: _showing(_infoToast))),
  );
}

void kurumiShowSuccessToast(
  BuildContext context,
  String message, {
  Duration? duration,
  Color? backgroundColor,
  TextStyle? textStyle,
}) => showInfoToastOnce(
  message,
  (label) => showToast(
    label,
    dismissOtherToast: true,
    position: ToastPosition.bottom,
    margin: const EdgeInsets.all(100),
    textPadding: const EdgeInsets.all(8),
    backgroundColor: backgroundColor,
    textStyle: textStyle,
    duration: duration,
  ),
);

void kurumiShowErrorToast(
  BuildContext context,
  String message, {
  Duration? duration,
}) => _errorToast = _ShownToast(
  showToast(
    _errorBurst.label(message, previousShowing: isErrorToastShowing()),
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
