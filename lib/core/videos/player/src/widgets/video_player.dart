// Dart imports:
import 'dart:async';

// Flutter imports:
import 'package:flutter/foundation.dart';

// Package imports:
import 'package:cache_manager/cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../../foundation/filesystem.dart';
import '../../../../../foundation/loggers.dart';
import '../../../../../foundation/platform.dart';
import '../../../../configs/config/providers.dart';
import '../../../../images/booru_image.dart';
import '../../../cache/providers.dart';
import '../../../engines/providers.dart';
import '../../../engines/types.dart';
import '../providers/audio_interruption_provider.dart';
import '../types/video_audio_focus_mode.dart';
import '../types/video_player_state.dart';
import 'video_player_error_container.dart';

typedef PlayerDisposer = Future<void> Function(BooruPlayer player);

Future<void> defaultPlayerDisposer(BooruPlayer player) async {
  try {
    await player.setVolume(0);
    await player.pause();
    player.dispose();
  } catch (e) {
    // Ignore errors during disposal
  }
}

class BooruVideo extends ConsumerStatefulWidget {
  const BooruVideo({
    required this.url,
    required this.aspectRatio,
    super.key,
    this.cacheManager,
    this.onCurrentPositionChanged,
    this.onVideoPlayerCreated,
    this.onVideoPlayerDisposed,
    this.sound = true,
    this.speed = 1.0,
    this.thumbnailUrl,
    this.onOpenSettings,
    this.headers,
    this.heroTag,
    this.userAgent,
    this.videoPlayerEngine,
    this.logger,
    this.cacheDelay,
    this.fileSize,
    this.shouldInitialize = true,
    this.audioFocusMode = VideoAudioFocusMode.defaultValue,
    this.resumeBufferSeconds = 0,
    this.playRequested,
    @visibleForTesting this.playerDisposer,
  });

  final String url;
  final double? aspectRatio;
  final VideoCacheManager? cacheManager;
  final PositionCallback? onCurrentPositionChanged;
  final VideoPlayerCreatedCallback? onVideoPlayerCreated;
  final VideoPlayerDisposedCallback? onVideoPlayerDisposed;
  final bool sound;
  final double speed;
  final String? thumbnailUrl;
  final int? fileSize;
  final VoidCallback? onOpenSettings;
  final Map<String, String>? headers;
  final String? heroTag;
  final String? userAgent;
  final VideoPlayerEngine? videoPlayerEngine;
  final Logger? logger;
  final CacheDelayCallback? cacheDelay;
  final bool shouldInitialize;
  final VideoAudioFocusMode audioFocusMode;

  /// Seconds that must load ahead before a stalled video plays again; 0
  /// leaves resuming to the player.
  final int resumeBufferSeconds;

  /// Whether the user wants the video playing. A stalled video held for
  /// [resumeBufferSeconds] doesn't resume once this turns false.
  final ValueListenable<bool>? playRequested;
  final PlayerDisposer? playerDisposer;

  @override
  ConsumerState<BooruVideo> createState() => _BooruVideoState();
}

class _BooruVideoState extends ConsumerState<BooruVideo> {
  BooruPlayer? _player;
  String? _error;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<bool>? _bufferingSubscription;
  var _isBuffering = false;
  var _isDisposing = false;
  var _isPreparingSource = false;
  Timer? _cacheDelayTimer;
  String? _cachingUrl;
  var _servedByProxy = false;
  Timer? _holdTimer;

  VideoPlayerEngine get _resolvedEngine => VideoPlayerState.resolveVideoEngine(
    engine: widget.videoPlayerEngine,
    url: widget.url,
    isAndroid: ref.read(appPlatformProvider).isAndroid,
  );

  VideoPlayerState get _currentState => VideoPlayerState.fromPlayerState(
    player: _player,
    error: _error,
    thumbnailUrl: widget.thumbnailUrl,
    isBuffering: _isBuffering,
    aspectRatio: widget.aspectRatio,
  );

  bool get _muteWhileInterrupted =>
      widget.audioFocusMode == VideoAudioFocusMode.muteWhileInterrupted;

  double get _volume => switch (widget.sound) {
    false => 0,
    true
        when _muteWhileInterrupted && ref.read(videoAudioInterruptedProvider) =>
      0,
    true => 1,
  };

  void _acquireAudioFocusIfNeeded() {
    if (_muteWhileInterrupted && widget.sound) {
      ref.read(videoAudioInterruptedProvider.notifier).acquireFocus();
    }
  }

  void _log(
    void Function(String tag, String message)? logMethod,
    String message,
  ) => logMethod?.call('VideoPlayer', message);

  @override
  void initState() {
    super.initState();
    if (widget.shouldInitialize) {
      _initializePlayer();
    }
  }

  @override
  void didUpdateWidget(BooruVideo oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.url != oldWidget.url ||
        !mapEquals(widget.headers, oldWidget.headers) ||
        widget.videoPlayerEngine != oldWidget.videoPlayerEngine) {
      _log(
        widget.logger?.verbose,
        'Widget updated, reinitializing player. URL: ${widget.url}',
      );

      _cacheDelayTimer?.cancel();
      _cacheDelayTimer = null;
      _cachingUrl = null;

      // A different engine needs a new player; switching the URL would keep
      // playing through the old one.
      if (widget.videoPlayerEngine != oldWidget.videoPlayerEngine) {
        if (_player case final old?) {
          _player = null;
          unawaited(_disposePlayerSafely(old));
        }
      }

      // Reset disposing flag for new initialization
      _isDisposing = false;
      _error = null;

      if (widget.shouldInitialize) {
        _initializePlayer();
      }
    } else if (widget.shouldInitialize != oldWidget.shouldInitialize &&
        widget.shouldInitialize) {
      _initializePlayer();
    } else {
      _log(
        widget.logger?.debug,
        'Widget updated, updating player settings only',
      );
      _updatePlayerSettings();
    }
  }

  void _updatePlayerSettings() {
    if (_player == null) {
      _log(
        widget.logger?.warn,
        'Cannot update player settings: player is null',
      );
      return;
    }

    _log(
      widget.logger?.debug,
      'Updating player settings - Volume: $_volume, Speed: ${widget.speed}',
    );
    if (_player case final player?) {
      player
        ..setVolume(_volume)
        ..setPlaybackSpeed(widget.speed);
    }
    _acquireAudioFocusIfNeeded();
  }

  Future<void> _initializePlayer() async {
    if (!mounted || _isDisposing) return;

    setState(() => _isPreparingSource = true);

    try {
      _log(
        widget.logger?.debug,
        'Initializing $_resolvedEngine player for ${widget.url}',
      );

      final source = await _createVideoSource();

      // If we already have a player, try fast URL switching first
      if (_player != null && !_isDisposing) {
        _log(
          widget.logger?.debug,
          'Using fast URL switching',
        );

        try {
          if (_player case final player?) {
            final previouslyPlaying = player.isPlaying;

            await player.switchUrl(
              source,
              config: VideoConfig(
                headers: widget.headers,
              ),
            );

            if (previouslyPlaying && mounted && !_isDisposing) {
              await player.play();
            }
          } else {
            return;
          }

          _updatePlayerSettings();

          if (mounted && !_isDisposing) {
            _isPreparingSource = false;
            setState(() {});
            if (_player case final player?) {
              widget.onVideoPlayerCreated?.call(player);
            }
          }

          _log(
            widget.logger?.verbose,
            'Fast URL switching successful for: ${widget.url}',
          );
          return;
        } catch (error) {
          _log(
            widget.logger?.warn,
            'Fast URL switching failed for ${widget.url}, falling back to full initialization. Error: $error',
          );
          // Fall through to full initialization
        }
      }

      // First initialization or no existing player, create new one
      final oldPlayer = _player;
      final player = createBooruPlayer(
        engine: _resolvedEngine,
        platform: ref.read(appPlatformProvider),
        fileSystem: ref.read(appFileSystemProvider),
        userAgent: widget.userAgent,
        mixWithOthers: widget.audioFocusMode.playerMixesWithOthers,
      );

      if (!player.isPlatformSupported()) {
        return;
      }

      _log(
        widget.logger?.debug,
        'Initializing new player with URL: ${widget.url}',
      );

      await player.initialize(
        source,
        config: VideoConfig(
          headers: widget.headers,
        ),
      );

      _log(
        widget.logger?.debug,
        'Setting initial player configuration - Volume: $_volume, Speed: ${widget.speed}, Looping: true',
      );
      await player.setVolume(_volume);
      _acquireAudioFocusIfNeeded();
      await player.setPlaybackSpeed(widget.speed);
      await player.setLooping(true);

      _log(
        widget.logger?.debug,
        'Setting up position stream listener',
      );
      _positionSubscription?.cancel().ignore();
      _positionSubscription = player.positionStream.listen((position) {
        if (widget.onCurrentPositionChanged != null) {
          final current = position.inMilliseconds / 1000.0;
          final total = player.duration.inMilliseconds / 1000.0;
          widget.onCurrentPositionChanged!(current, total);
        }
      });

      _log(
        widget.logger?.debug,
        'Setting up buffering stream listener',
      );
      _bufferingSubscription?.cancel().ignore();
      _bufferingSubscription = player.bufferingStream.listen((buffering) {
        if (buffering) _holdUntilBuffered(player);
        if (mounted) {
          setState(() {
            _isBuffering = buffering || _holdTimer != null;
          });
        }
      });

      if (mounted && !_isDisposing) {
        _log(
          widget.logger?.verbose,
          'Player successfully initialized for URL: ${widget.url}',
        );

        _player = player;
        _isPreparingSource = false;
        setState(() {});
        widget.onVideoPlayerCreated?.call(player);

        if (oldPlayer != null) {
          await _disposePlayerSafely(oldPlayer);
        }

        _scheduleDelayedCaching();
      } else {
        // Widget is disposing, clean up the newly created player
        _log(
          widget.logger?.debug,
          'Player initialized but widget is disposing, cleaning up',
        );
        player.dispose();
      }
    } catch (error) {
      _log(
        widget.logger?.error,
        'Failed to initialize player for URL: ${widget.url}. Error: $error',
      );
      if (mounted) {
        setState(() {
          _error = error.toString();
          _isPreparingSource = false;
        });
      }
    }
  }

  /// Pauses a video that stalled mid-play and resumes it once
  /// [BooruVideo.resumeBufferSeconds] have loaded ahead, the file has loaded
  /// to the end, or four times that long has passed (some engines don't
  /// report what they loaded).
  void _holdUntilBuffered(BooruPlayer player) {
    final seconds = widget.resumeBufferSeconds;
    if (seconds <= 0 || _holdTimer != null) return;
    if (!player.hasPlayedOnce || !player.isPlaying) return;

    final target = Duration(seconds: seconds);
    final started = DateTime.now();
    unawaited(player.pause());
    _log(widget.logger?.debug, 'Stalled; waiting for ${seconds}s to load');

    _holdTimer = Timer.periodic(const Duration(milliseconds: 250), (timer) {
      void finish({required bool resume}) {
        timer.cancel();
        _holdTimer = null;
        if (resume && identical(_player, player) && !_isDisposing) {
          unawaited(player.play());
        }
        if (mounted) setState(() => _isBuffering = player.isBuffering);
      }

      // Played or paused by the user, or the player was replaced.
      if (player.isPlaying ||
          widget.playRequested?.value == false ||
          !identical(_player, player) ||
          _isDisposing) {
        finish(resume: false);
        return;
      }

      final ahead = player.bufferedPosition - player.position;
      final loadedToEnd =
          player.duration > Duration.zero &&
          player.bufferedPosition >=
              player.duration - const Duration(milliseconds: 300);
      final waited = DateTime.now().difference(started);

      if (ahead >= target || loadedToEnd || waited >= target * 4) {
        finish(resume: true);
      }
    });
  }

  Future<void> _disposePlayer() async {
    if (_isDisposing) return;
    _isDisposing = true;
    _holdTimer?.cancel();
    _holdTimer = null;

    _log(
      widget.logger?.debug,
      'Disposing player for URL: ${widget.url}',
    );

    _cacheDelayTimer?.cancel();
    _cacheDelayTimer = null;

    // Cancel subscriptions first to stop audio callbacks
    await _positionSubscription?.cancel();
    _positionSubscription = null;
    await _bufferingSubscription?.cancel();
    _bufferingSubscription = null;

    // Immediately mute and stop the player before disposal
    if (_player case final player?) {
      try {
        await player.setVolume(0);
        await player.pause();
      } catch (e) {
        _log(widget.logger?.warn, 'Error stopping player before disposal: $e');
      }

      player.dispose();
    }

    _player = null;
    _error = null;
    _isBuffering = false;
  }

  Future<void> _disposePlayerSafely(BooruPlayer player) async {
    _log(
      widget.logger?.debug,
      'Safely disposing background player',
    );

    final disposer = widget.playerDisposer ?? defaultPlayerDisposer;
    await disposer(player);
  }

  @override
  void dispose() {
    _log(
      widget.logger?.debug,
      'Disposing BooruVideo widget',
    );
    widget.onVideoPlayerDisposed?.call();
    _disposePlayer();
    super.dispose();
  }

  /// Creates a VideoSource, preferring a valid cached file
  Future<VideoSource> _createVideoSource() async {
    _servedByProxy = false;
    if (Uri.tryParse(widget.url) case final uri? when uri.isScheme('file')) {
      return CachedVideoSource(
        filePath: uri.toFilePath(),
        originalUrl: widget.url,
      );
    }
    final cacheManager = widget.cacheManager;
    if (cacheManager == null) {
      return StreamingVideoSource(widget.url);
    }

    final cachedPath = await _getCachedVideoPath(cacheManager, widget.url);
    if (cachedPath != null) {
      ref.read(videoRangeProxyProvider)?.markSaved(widget.url);
      return CachedVideoSource(filePath: cachedPath, originalUrl: widget.url);
    }

    return await _proxiedSource() ?? StreamingVideoSource(widget.url);
  }

  /// Plays through the local proxy, which saves each piece the player reads
  /// so seeking back doesn't download it again.
  Future<VideoSource?> _proxiedSource() async {
    final proxy = ref.read(videoRangeProxyProvider);
    if (proxy == null) return null;

    try {
      final url = await proxy.register(widget.url, widget.headers);
      _servedByProxy = true;
      return StreamingVideoSource(url);
    } catch (e) {
      _log(
        widget.logger?.warn,
        'Playing without the piece cache: $e',
      );
      return null;
    }
  }

  Future<String?> _getCachedVideoPath(
    VideoCacheManager cacheManager,
    String originalUrl, {
    Duration? maxAge = const Duration(days: 7),
  }) async {
    final isCached = await cacheManager.isVideoCached(
      originalUrl,
      maxAge: maxAge,
    );

    return isCached ? cacheManager.getCachedVideoPath(originalUrl) : null;
  }

  void _scheduleDelayedCaching() {
    final cacheManager = widget.cacheManager;
    if (cacheManager == null || _cachingUrl == widget.url) return;
    // The proxy already saves what plays; a second full download would only
    // add requests to the site.
    if (_servedByProxy) return;

    _cacheDelayTimer?.cancel();
    _cachingUrl = widget.url;

    final cacheDelay =
        widget.cacheDelay?.call(widget.url, _currentState) ??
        const Duration(seconds: 3);
    _log(
      widget.logger?.debug,
      'Scheduling delayed caching for ${widget.url} after ${cacheDelay.inSeconds}s of playback',
    );

    _cacheDelayTimer = Timer(cacheDelay, () {
      if (!mounted || _isDisposing || _cachingUrl != widget.url) return;

      // The cache download fetches the whole file separately; running it while
      // the player still streams splits the bandwidth and stalls playback.
      _cacheDelayTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
        if (!mounted || _isDisposing || _cachingUrl != widget.url) {
          timer.cancel();
          return;
        }
        if (!(_player?.isFullyBuffered ?? false)) return;

        timer.cancel();
        _startCaching(cacheManager);
      });
    });
  }

  void _startCaching(VideoCacheManager cacheManager) {
    _log(
      widget.logger?.debug,
      'Starting background cache for ${widget.url}',
    );

    unawaited(
      cacheManager
          .cacheVideo(
            widget.url,
            headers: widget.headers,
            fileSize: widget.fileSize,
          )
          .catchError(
            (e) {
              _log(
                widget.logger?.warn,
                'Background caching failed for ${widget.url}: $e',
              );
              return null;
            },
          ),
    );
  }

  Widget _buildMedia({
    required BooruPlayer? player,
    required String? thumbnailUrl,
    required double aspectRatio,
    bool isBuffering = false,
  }) => AspectRatio(
    aspectRatio: aspectRatio,
    child: KurumiHero(
      tag: widget.heroTag,
      child: Stack(
        children: [
          Positioned.fill(
            child:
                player?.buildPlayerWidget(context) ?? const SizedBox.shrink(),
          ),
          if (thumbnailUrl case final url?)
            Positioned.fill(
              child: ValueListenableBuilder(
                valueListenable:
                    player?.firstFrameRendered ??
                    const AlwaysStoppedAnimation(false),
                builder: (_, rendered, child) => IgnorePointer(
                  child: Opacity(
                    opacity: rendered && !_isPreparingSource ? 0 : 1,
                    child: child,
                  ),
                ),
                child: Consumer(
                  builder: (_, ref, _) => BooruImage(
                    config: ref.watchConfigAuth,
                    borderRadius: BorderRadius.zero,
                    aspectRatio: aspectRatio,
                    imageUrl: url,
                  ),
                ),
              ),
            ),
          if (isBuffering)
            _BufferingOverlay(
              // Once a frame is on screen, keep it instead of jumping back to
              // the preview image.
              thumbnailUrl: (player?.firstFrameRendered.value ?? false)
                  ? null
                  : thumbnailUrl,
              aspectRatio: aspectRatio,
            ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    ref.listen(videoAudioInterruptedProvider, (_, _) {
      if (_muteWhileInterrupted) _updatePlayerSettings();
    });

    return Center(
      child: switch (_currentState) {
        VideoPlayerReady(
          :final player,
          :final thumbnailUrl,
          :final isBuffering,
          :final aspectRatio,
        ) =>
          _buildMedia(
            player: player,
            thumbnailUrl: thumbnailUrl,
            aspectRatio: aspectRatio,
            isBuffering: isBuffering,
          ),
        VideoPlayerUnsupported() => VideoPlayerErrorContainer(
          title: context.t.video_player.engine_not_supported,
          subtitle: context.t.video_player.change_video_player_engine_request,
          onOpenSettings: widget.onOpenSettings,
        ),
        VideoPlayerError(:final error) => VideoPlayerErrorContainer(
          title: error,
          subtitle: context.t.video_player.change_video_player_engine_suggest,
          onOpenSettings: widget.onOpenSettings,
        ),
        VideoPlayerLoadingWithThumbnail(
          :final thumbnailUrl,
          :final aspectRatio,
        ) =>
          _buildMedia(
            player: null,
            thumbnailUrl: thumbnailUrl,
            aspectRatio: aspectRatio,
          ),
        VideoPlayerLoading() => const KurumiHero(
          tag: null,
          child: SizedBox(
            height: 24,
            width: 24,
            child: CircularProgressIndicator(),
          ),
        ),
      },
    );
  }
}

class _BufferingOverlay extends StatelessWidget {
  const _BufferingOverlay({
    required this.thumbnailUrl,
    required this.aspectRatio,
  });

  final String? thumbnailUrl;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Stack(
        children: [
          if (thumbnailUrl case final thumb?)
            Consumer(
              builder: (_, ref, _) => BooruImage(
                config: ref.watchConfigAuth,
                borderRadius: BorderRadius.zero,
                aspectRatio: aspectRatio,
                imageUrl: thumb,
              ),
            ),
          ColoredBox(
            color: Colors.black.withValues(
              alpha: thumbnailUrl != null ? 0.3 : 0.15,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(
                    color: Colors.white,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.t.video_player.buffering,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
