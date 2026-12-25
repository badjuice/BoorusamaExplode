// Package imports:
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

enum ChangeType {
  added,
  changed,
  removed,
  fixed,
  improved,
  other;

  factory ChangeType.parse(String value) => switch (value.toLowerCase()) {
    'added' => added,
    'changed' => changed,
    'removed' => removed,
    'fixed' => fixed,
    'improved' => improved,
    _ => other,
  };

  String get label => switch (this) {
    added => 'Added',
    changed => 'Changed',
    removed => 'Removed',
    fixed => 'Fixed',
    improved => 'Improved',
    other => 'Note',
  };

  IconData get icon => switch (this) {
    added => Symbols.add_circle,
    changed => Symbols.swap_horiz,
    removed => Symbols.remove_circle,
    fixed => Symbols.build_circle,
    improved => Symbols.trending_up,
    other => Symbols.info,
  };

  Color color(Brightness brightness) {
    final dark = brightness == Brightness.dark;

    return switch (this) {
      added => dark ? const Color(0xFF7DDC8A) : const Color(0xFF1E7B34),
      changed => dark ? const Color(0xFF7CB8FF) : const Color(0xFF1C5FB8),
      removed => dark ? const Color(0xFFFF8A80) : const Color(0xFFB3261E),
      fixed => dark ? const Color(0xFFFFB86B) : const Color(0xFFA14F00),
      improved => dark ? const Color(0xFFC9A2FF) : const Color(0xFF6B3FB5),
      other => dark ? const Color(0xFFB0B0B8) : const Color(0xFF5F5F68),
    };
  }
}

class ChangeEntry {
  const ChangeEntry(this.type, this.text);

  /// Reads `- Type: text`. Lines without a known type keep their text.
  factory ChangeEntry.parse(String line) {
    final body = line.replaceFirst(RegExp(r'^\s*[-*]\s*'), '');
    final match = RegExp(r'^(\w+):\s+(.*)$').firstMatch(body);

    return switch (match) {
      final m? when ChangeType.parse(m.group(1)!) != ChangeType.other =>
        ChangeEntry(ChangeType.parse(m.group(1)!), m.group(2)!),
      _ => ChangeEntry(ChangeType.other, body),
    };
  }

  final ChangeType type;
  final String text;
}

class ChangelogRelease {
  const ChangelogRelease({
    required this.version,
    required this.date,
    required this.entries,
    required this.upstream,
  });

  final String version;

  /// `yyyy-mm-dd`, `unreleased`, or null when the release has no date.
  final String? date;
  final List<ChangeEntry> entries;
  final bool upstream;
}

/// Matches `# 0.3.0 (2026-12-25)` and `# 0.3.0`.
final _releaseHeader = RegExp(r'^#\s+(\S+)(?:\s+\(([^)]*)\))?\s*$');

/// Version written in a release header line.
String? changelogHeaderVersion(String line) =>
    _releaseHeader.firstMatch(line.trim())?.group(1);

/// Parses CHANGELOG.md. Releases after the `## ` section heading belong to
/// the original app.
List<ChangelogRelease> parseChangelog(String text) {
  final releases = <ChangelogRelease>[];
  var upstream = false;
  String? version;
  String? date;
  var entries = <ChangeEntry>[];

  void flush() {
    if (version case final v?) {
      releases.add(
        ChangelogRelease(
          version: v,
          date: date,
          entries: entries,
          upstream: upstream,
        ),
      );
    }
    version = null;
    date = null;
    entries = [];
  }

  for (final line in text.split('\n')) {
    if (line.startsWith('## ')) {
      flush();
      upstream = true;
    } else if (_releaseHeader.firstMatch(line.trim()) case final m?) {
      flush();
      version = m.group(1);
      date = m.group(2);
    } else if (version != null && RegExp(r'^\s*[-*]\s').hasMatch(line)) {
      entries.add(ChangeEntry.parse(line));
    }
  }
  flush();

  return releases;
}

class ChangeTypeBadge extends StatelessWidget {
  const ChangeTypeBadge({required this.type, super.key});

  final ChangeType type;

  @override
  Widget build(BuildContext context) {
    final color = type.color(Kurumi.themeOf(context).brightness);

    return Container(
      width: 92,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color.withValues(alpha: 0.7)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(type.icon, size: 14, color: color, fill: 1),
          Text(
            type.label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class ChangeEntryTile extends StatelessWidget {
  const ChangeEntryTile({required this.entry, super.key});

  final ChangeEntry entry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          ChangeTypeBadge(type: entry.type),
          Expanded(
            child: Text(
              entry.text,
              style: Kurumi.themeOf(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class ChangeEntryList extends StatelessWidget {
  const ChangeEntryList({required this.entries, super.key});

  final List<ChangeEntry> entries;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in entries) ChangeEntryTile(entry: entry),
      ],
    );
  }
}
