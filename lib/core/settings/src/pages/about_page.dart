// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../../foundation/info/app_info.dart';
import '../../../../foundation/info/package_info.dart';
import '../../../../foundation/url_launcher.dart';

const _forkAuthor = 'badjuice';
const _forkAuthorUrl = 'https://github.com/badjuice';
const _upstreamUrl = 'https://github.com/khoadng/Boorusama';

class AboutPage extends ConsumerWidget {
  const AboutPage({
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packageInfo = ref.watch(packageInfoProvider);
    final appInfo = ref.watch(appInfoProvider);
    final theme = Kurumi.themeOf(context);
    final launcher = ref.watch(externalUrlLauncherProvider);
    final repoUrl = appInfo.githubUrl;

    void open(String url) => launchExternalUrlString(url, launcher: launcher);

    Widget link({
      required IconData icon,
      required String title,
      required String url,
      String? subtitle,
    }) => ListTile(
      contentPadding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(title),
      subtitle: Text(
        subtitle ?? url.replaceFirst('https://', ''),
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: Icon(
        Symbols.open_in_new,
        size: 18,
        color: theme.colorScheme.onSurfaceVariant,
      ),
      onTap: () => open(url),
    );

    return AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                spacing: 16,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      'assets/icon/icon-512x512.png',
                      width: 56,
                      height: 56,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appInfo.appName,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'v${packageInfo.version}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              link(
                icon: Symbols.person,
                title: context.t.settings.about.made_by(author: _forkAuthor),
                subtitle: context.t.settings.about.made_by_subtitle,
                url: _forkAuthorUrl,
              ),
              link(
                icon: Symbols.code,
                title: context.t.settings.about.source_code,
                url: repoUrl,
              ),
              link(
                icon: Symbols.bug_report,
                title: context.t.settings.about.report_problem,
                url: '$repoUrl/issues',
              ),
              const Divider(height: 24),
              link(
                icon: Symbols.fork_right,
                title: context.t.settings.about.based_on,
                subtitle: context.t.settings.about.based_on_subtitle(
                  author: appInfo.author,
                ),
                url: _upstreamUrl,
              ),
              const SizedBox(height: 8),
              Text(
                '\u{a9} ${appInfo.copyrightYearRange.start}-'
                '${appInfo.copyrightYearRange.end} ${appInfo.author}. '
                'Fork changes \u{a9} ${appInfo.copyrightYearRange.end} '
                '$_forkAuthor.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => showLicensePage(
            context: context,
            applicationName: appInfo.appName,
            applicationVersion: packageInfo.version,
          ),
          child: Text(context.t.settings.about.licenses),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.t.settings.about.close),
        ),
      ],
    );
  }
}
