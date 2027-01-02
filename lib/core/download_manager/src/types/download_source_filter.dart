// Package imports:
import 'package:equatable/equatable.dart';

/// Which sites and profiles the download manager lists. An empty set lets
/// everything through.
class DownloadSourceFilter extends Equatable {
  const DownloadSourceFilter({
    this.sites = const {},
    this.profiles = const {},
  });

  final Set<String> sites;
  final Set<int> profiles;

  bool get isActive => sites.isNotEmpty || profiles.isNotEmpty;

  bool allows({required String? site, required int? profile}) =>
      (sites.isEmpty || sites.contains(site)) &&
      (profiles.isEmpty || profiles.contains(profile));

  DownloadSourceFilter toggleSite(String site) => DownloadSourceFilter(
    sites: _toggle(sites, site),
    profiles: profiles,
  );

  DownloadSourceFilter toggleProfile(int profile) => DownloadSourceFilter(
    sites: sites,
    profiles: _toggle(profiles, profile),
  );

  static Set<T> _toggle<T>(Set<T> set, T value) =>
      set.contains(value) ? ({...set}..remove(value)) : {...set, value};

  @override
  List<Object?> get props => [sites, profiles];
}

/// The host a download's site url names, without "www.".
String? downloadSiteOf(String? siteUrl) =>
    switch (Uri.tryParse(siteUrl ?? '')?.host) {
      null || '' => null,
      final host when host.startsWith('www.') => host.substring(4),
      final host => host,
    };

/// The profile a download belongs to: the one it recorded, or for older
/// downloads the only profile on its site.
int? downloadProfileOf({
  required int? recorded,
  required String? site,
  required List<({int id, String? site})> profiles,
}) => switch (recorded) {
  final id? => id,
  null => switch (profiles.where((p) => p.site == site).toList()) {
    [final only] => only.id,
    _ => null,
  },
};
