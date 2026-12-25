// Package imports:
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../../http/client/providers.dart';
import '../../../config/types.dart';
import '../providers/internal_providers.dart';
import '../types/booru_engine_detector.dart';

sealed class _DetectState {
  const _DetectState();
}

class _Detecting extends _DetectState {
  const _Detecting();
}

class _Detected extends _DetectState {
  const _Detected(this.detection);
  final EngineDetection detection;
}

class _NotDetected extends _DetectState {
  const _NotDetected();
}

/// Probes the site when the page opens and preselects the engine it finds.
class EngineAutoDetect extends ConsumerStatefulWidget {
  const EngineAutoDetect({required this.config, super.key});

  final BooruConfig config;

  @override
  ConsumerState<EngineAutoDetect> createState() => _EngineAutoDetectState();
}

class _EngineAutoDetectState extends ConsumerState<EngineAutoDetect> {
  _DetectState _state = const _Detecting();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _detect());
  }

  Future<void> _detect() async {
    setState(() => _state = const _Detecting());
    final dio = ref.read(defaultDioProvider(widget.config.auth));

    Future<String?> fetch(String path) async {
      try {
        final response = await dio.get<String>(
          path,
          options: Options(
            responseType: ResponseType.plain,
            receiveTimeout: const Duration(seconds: 10),
            sendTimeout: const Duration(seconds: 10),
            validateStatus: (status) => status != null && status < 400,
          ),
        );
        return response.data;
      } catch (_) {
        return null;
      }
    }

    final detection = await detectBooruEngine(fetch);
    if (!mounted) return;

    setState(
      () => _state = switch (detection) {
        final d? => _Detected(d),
        null => const _NotDetected(),
      },
    );
    if (detection != null) {
      ref.read(booruEngineProvider.notifier).state = detection.type;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);
    final (icon, color, text) = switch (_state) {
      _Detecting() => (
        null,
        theme.colorScheme.onSurfaceVariant,
        context.t.booru.engine_detect.detecting,
      ),
      _Detected(:final detection) => (
        Symbols.check_circle,
        Colors.green,
        context.t.booru.engine_detect.detected(
          engine: detection.type.displayName,
        ),
      ),
      _NotDetected() => (
        Symbols.help,
        theme.colorScheme.error,
        context.t.booru.engine_detect.not_detected,
      ),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
      child: SizedBox(
        height: 48,
        child: Row(
          spacing: 10,
          children: [
            SizedBox.square(
              dimension: 22,
              child: switch (icon) {
                final i? => Icon(i, color: color, fill: 1),
                null => const CircularProgressIndicator(strokeWidth: 2.5),
              },
            ),
            Expanded(
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(color: color),
              ),
            ),
            TextButton.icon(
              onPressed: _state is _Detecting ? null : _detect,
              icon: const Icon(Symbols.radar),
              label: Text(context.t.booru.engine_detect.detect),
            ),
          ],
        ),
      ),
    );
  }
}
