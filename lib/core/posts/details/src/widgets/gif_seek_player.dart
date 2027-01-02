// Dart imports:
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

// Flutter imports:
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

// Package imports:
import 'package:cache_manager/cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:visibility_detector/visibility_detector.dart';

// Project imports:
import '../../../../images/providers.dart';
import '../../../../settings/providers.dart';
import '../types/gif_frames.dart';

/// Plays a GIF from its own decoded frames so it can be paused and scrubbed.
/// [child] (the normal animated image) shows until the frames are ready, and
/// stays when the GIF is too large to hold in memory.
class GifSeekPlayer extends ConsumerStatefulWidget {
  const GifSeekPlayer({
    required this.url,
    required this.child,
    super.key,
    this.localPath,
    this.imageCacheManager,
    this.fit = BoxFit.contain,
  });

  final String url;
  final String? localPath;
  final ImageCacheManager? imageCacheManager;
  final BoxFit fit;
  final Widget child;

  @override
  ConsumerState<GifSeekPlayer> createState() => _GifSeekPlayerState();
}

class _GifSeekPlayerState extends ConsumerState<GifSeekPlayer>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  final _position = ValueNotifier(Duration.zero);
  List<ui.Image>? _frames;
  List<Duration> _starts = const [];
  var _total = Duration.zero;
  var _base = Duration.zero;
  var _playing = true;
  var _visible = false;
  var _loading = false;
  var _disposed = false;
  Timer? _retry;
  Timer? _release;
  var _attempts = 0;

  /// How long a hidden GIF keeps its decoded frames, which can take up to
  /// 96 MB, before giving them back. It decodes again from the local copy
  /// when shown, so the site isn't asked again.
  static const _kReleaseAfter = Duration(seconds: 15);

  void _onVisibility(VisibilityInfo info) {
    final visible = info.visibleFraction > 0.5;
    if (visible == _visible) return;
    _visible = visible;
    if (visible) {
      _release?.cancel();
      if (_frames == null) _load();
      _syncTicker();
    } else {
      _ticker.stop();
      _release?.cancel();
      _release = Timer(_kReleaseAfter, _releaseFrames);
    }
  }

  void _releaseFrames() {
    final frames = _frames;
    if (_visible || frames == null || _disposed) return;
    setState(() => _frames = null);
    for (final f in frames) {
      f.dispose();
    }
  }

  Future<Uint8List?> _bytes() async {
    if (widget.localPath case final path?) {
      final file = File(path);
      if (file.existsSync()) return file.readAsBytes();
    }
    final manager =
        widget.imageCacheManager ?? ref.read(defaultImageCacheManagerProvider);
    if (manager == null) return null;
    return manager.getCachedFileBytes(manager.generateCacheKey(widget.url));
  }

  Future<void> _load() async {
    if (_loading || _frames != null) return;
    _loading = true;
    try {
      final bytes = await _bytes();
      if (_disposed) return;
      // The viewer is still downloading it; look again shortly.
      if (bytes == null) {
        if (_attempts++ < 60) {
          _retry = Timer(const Duration(seconds: 1), () {
            _loading = false;
            if (_visible) _load();
          });
        }
        return;
      }

      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      final probe = await descriptor.instantiateCodec();
      final width = gifFrameWidth(
        width: descriptor.width,
        height: descriptor.height,
        frameCount: probe.frameCount,
        maxWidth: _maxWidth(),
      );
      probe.dispose();
      if (width == null || _disposed) {
        descriptor.dispose();
        buffer.dispose();
        return;
      }

      final codec = await descriptor.instantiateCodec(targetWidth: width);
      final frames = <ui.Image>[];
      final starts = <Duration>[];
      var at = Duration.zero;
      for (var i = 0; i < codec.frameCount; i++) {
        final frame = await codec.getNextFrame();
        if (_disposed) {
          frame.image.dispose();
          break;
        }
        frames.add(frame.image);
        starts.add(at);
        at += gifFrameDuration(frame.duration);
      }
      codec.dispose();
      descriptor.dispose();
      buffer.dispose();

      if (_disposed) {
        for (final f in frames) {
          f.dispose();
        }
        return;
      }
      setState(() {
        _frames = frames;
        _starts = starts;
        _total = at;
      });
      _syncTicker();
    } catch (_) {
      // Not decodable here; the normal image keeps playing.
    } finally {
      if (_retry == null || !_retry!.isActive) _loading = false;
    }
  }

  int? _maxWidth() {
    if (!mounted) return null;
    final size = MediaQuery.sizeOf(context);
    return (size.shortestSide * MediaQuery.devicePixelRatioOf(context)).round();
  }

  void _syncTicker() {
    final run = _playing && _visible && _frames != null && _total > .zero;
    if (run && !_ticker.isActive) {
      _base = _position.value;
      _ticker.start();
    } else if (!run && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    final us = (_base + elapsed).inMicroseconds % _total.inMicroseconds;
    _position.value = Duration(microseconds: us);
  }

  void _togglePlay() {
    setState(() => _playing = !_playing);
    _syncTicker();
  }

  void _seek(double fraction) {
    _ticker.stop();
    _position.value = _total * fraction.clamp(0, 1);
  }

  @override
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    _release?.cancel();
    _ticker.dispose();
    _position.dispose();
    for (final f in _frames ?? const <ui.Image>[]) {
      f.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final frames = _frames;
    final colors = ref.watch(
      imageViewerSettingsProvider.select((s) => s.seekBarColors),
    );

    return VisibilityDetector(
      key: ValueKey('gif-seek-${widget.url}'),
      onVisibilityChanged: _onVisibility,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          widget.child,
          if (frames != null) ...[
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black,
                child: ValueListenableBuilder(
                  valueListenable: _position,
                  builder: (_, position, _) => RawImage(
                    image: frames[gifFrameAt(_starts, position)],
                    fit: widget.fit,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _GifControls(
                position: _position,
                total: _total,
                playing: _playing,
                played: colors.played,
                loaded: colors.loaded,
                onTogglePlay: _togglePlay,
                onSeek: _seek,
                onSeekEnd: _syncTicker,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GifControls extends StatelessWidget {
  const _GifControls({
    required this.position,
    required this.total,
    required this.playing,
    required this.played,
    required this.loaded,
    required this.onTogglePlay,
    required this.onSeek,
    required this.onSeekEnd,
  });

  final ValueListenable<Duration> position;
  final Duration total;
  final bool playing;
  final Color played;
  final Color loaded;
  final VoidCallback onTogglePlay;
  final ValueChanged<double> onSeek;
  final VoidCallback onSeekEnd;

  String _format(Duration d) {
    final s = d.inMilliseconds / 1000;
    return '${s.toStringAsFixed(1)}s';
  }

  @override
  Widget build(BuildContext context) {
    final totalUs = total.inMicroseconds;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Colors.black.withValues(alpha: 0.6), Colors.transparent],
        ),
      ),
      child: SizedBox(
        height: 40,
        child: Row(
          children: [
            IconButton(
              visualDensity: VisualDensity.compact,
              color: Colors.white,
              tooltip: playing
                  ? context.t.post.detail.gif_pause
                  : context.t.post.detail.gif_play,
              icon: Icon(
                playing ? Symbols.pause : Symbols.play_arrow,
                fill: 1,
              ),
              onPressed: onTogglePlay,
            ),
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: position,
                builder: (context, p, _) => SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    activeTrackColor: played,
                    inactiveTrackColor: loaded.withValues(alpha: 0.6),
                    thumbColor: played,
                    overlayShape: SliderComponentShape.noOverlay,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 6,
                    ),
                  ),
                  child: Slider(
                    value: totalUs > 0
                        ? (p.inMicroseconds / totalUs).clamp(0.0, 1.0)
                        : 0,
                    onChanged: onSeek,
                    onChangeEnd: (_) => onSeekEnd(),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 92,
              child: ValueListenableBuilder(
                valueListenable: position,
                builder: (_, p, _) => Text(
                  '${_format(p)} / ${_format(total)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontFeatures: [ui.FontFeature.tabularFigures()],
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
