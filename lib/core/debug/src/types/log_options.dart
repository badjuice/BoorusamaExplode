// Package imports:
import 'package:equatable/equatable.dart';

const kLogStorageLimitOptionsMb = [0, 1, 5, 10, 25];

class LogOptions extends Equatable {
  const LogOptions({
    required this.redactSensitiveDetails,
    this.storageLimitMb = defaultStorageLimitMb,
  });

  static const defaultStorageLimitMb = 5;
  static const defaults = LogOptions(redactSensitiveDetails: false);

  final bool redactSensitiveDetails;

  /// Disk space for logs kept between sessions; 0 keeps none.
  final int storageLimitMb;

  int get storageLimitBytes => storageLimitMb * 1024 * 1024;

  LogOptions copyWith({bool? redactSensitiveDetails, int? storageLimitMb}) =>
      LogOptions(
        redactSensitiveDetails:
            redactSensitiveDetails ?? this.redactSensitiveDetails,
        storageLimitMb: storageLimitMb ?? this.storageLimitMb,
      );

  @override
  List<Object?> get props => [redactSensitiveDetails, storageLimitMb];
}
