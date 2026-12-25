// Dart imports:
import 'dart:io';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

// Project imports:
import '../../../videos/engines/types.dart';
import '../../../videos/player/providers.dart';
import '../../../videos/player/widgets.dart';

const _videoExtensions = {'.mp4', '.webm', '.mkv', '.mov', '.m4v'};

class DownloadedFile {
  const DownloadedFile(this.path);

  final String path;

  String get name => p.basename(path);
  bool get isVideo =>
      _videoExtensions.contains(p.extension(path).toLowerCase());
  bool get exists => File(path).existsSync();
}

void openDownloadedFiles(
  BuildContext context,
  List<DownloadedFile> files,
  int initialIndex,
) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          DownloadedFileViewer(files: files, initialIndex: initialIndex),
    ),
  );
}

class DownloadedFileViewer extends ConsumerStatefulWidget {
  const DownloadedFileViewer({
    required this.files,
    required this.initialIndex,
    super.key,
  });

  final List<DownloadedFile> files;
  final int initialIndex;

  @override
  ConsumerState<DownloadedFileViewer> createState() =>
      _DownloadedFileViewerState();
}

class _DownloadedFileViewerState extends ConsumerState<DownloadedFileViewer> {
  late final _controller = PageController(initialPage: widget.initialIndex);
  late var _page = widget.initialIndex;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.files[_page];

    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.black54,
        foregroundColor: Colors.white,
        title: Text(
          current.name,
          style: const TextStyle(fontSize: 14),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          // Kept in place when the file is missing, so the title doesn't move.
          IconButton(
            icon: const Icon(Symbols.share),
            onPressed: current.exists
                ? () => SharePlus.instance.share(
                    ShareParams(files: [XFile(current.path)]),
                  )
                : null,
          ),
        ],
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.files.length,
        onPageChanged: (page) => setState(() => _page = page),
        itemBuilder: (context, index) => switch (widget.files[index]) {
          final f when !f.exists => const _MissingFile(),
          final f when f.isVideo => BooruVideo(
            key: ValueKey(f.path),
            url: Uri.file(f.path).toString(),
            aspectRatio: null,
            sound: ref.watch(globalSoundStateProvider),
            videoPlayerEngine: VideoPlayerEngine.videoPlayerPlugin,
            shouldInitialize: index == _page,
          ),
          final f => InteractiveViewer(
            maxScale: 5,
            child: Center(
              child: Image.file(
                File(f.path),
                errorBuilder: (_, _, _) => const _MissingFile(),
              ),
            ),
          ),
        },
      ),
    );
  }
}

class _MissingFile extends StatelessWidget {
  const _MissingFile();

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        const Icon(Symbols.broken_image, size: 40, color: Colors.white70),
        Text(
          context.t.download.file_missing,
          style: const TextStyle(color: Colors.white70),
        ),
      ],
    ),
  );
}
