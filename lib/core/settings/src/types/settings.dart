// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:equatable/equatable.dart';
import 'package:foundation/foundation.dart';
import 'package:kurumi/kurumi.dart';

// Project imports:
import '../../../../foundation/applock/types.dart';
import '../../../../foundation/caching/types.dart';
import '../../../analytics/types.dart';
import '../../../backups/auto/types.dart';
import '../../../configs/gesture/types.dart';
import '../../../downloads/downloader/types.dart';
import '../../../downloads/sidecar/types.dart';
import '../../../haptics/types.dart';
import '../../../home/types.dart';
import '../../../images/types.dart';
import '../../../posts/details/types.dart';
import '../../../posts/listing/types.dart';
import '../../../posts/post/types.dart';
import '../../../posts/slideshow/types.dart';
import '../../../search/search/types.dart';
import '../../../themes/configs/types.dart';
import '../../../videos/engines/types.dart';
import '../../../videos/player/types.dart';

const kDefaultMaxConcurrentDownloads = 3;
const kMaxConcurrentDownloadsLimit = 5;

/// Post pages looked up at once while a bulk download prepares file links.
const kDefaultResumeBufferSeconds = 5;
const kResumeBufferOptions = [0, 3, 5, 10, 20, 30];

const kDefaultBulkLookupWorkers = 2;
const kMaxBulkLookupWorkers = 3;

/// Wait after each post page lookup, in milliseconds.
const kDefaultBulkLookupDelayMs = 500;
const kBulkLookupDelayOptionsMs = [0, 500, 1000, 2000, 5000];

class Settings extends Equatable {
  const Settings({
    required this.listing,
    required this.viewer,
    required this.safeMode,
    required this.blacklistedTags,
    required this.themeMode,
    required this.language,
    required this.dataCollectingStatus,
    required this.downloadPath,
    required this.imageQualityInFullView,
    required this.autoFocusSearchBar,
    this.historyTapSearches = true,
    this.downloadedLayout = 'grid',
    required this.currentBooruConfigId,
    required this.booruConfigIdOrders,
    required this.downloadQuality,
    required this.enableIncognitoModeForKeyboard,
    required this.enableDynamicColoring,
    required this.clearImageCacheOnStartup,
    required this.appLockType,
    required this.appLockTimeoutSeconds,
    required this.hideAppPreviewWhenBackgrounded,
    required this.bookmarkFilterType,
    required this.booruConfigSelectorPosition,
    required this.booruConfigSelectorScrollDirection,
    required this.swipeAreaToOpenSidebarPercentage,
    required this.booruConfigLabelVisibility,
    required this.reduceAnimations,
    required this.downloadFileExistedBehavior,
    required this.downloadFolderBySite,
    required this.downloadFolderBySearch,
    required this.downloadFolderByMediaType,
    required this.downloadPathPrompted,
    required this.showErrorDetails,
    required this.maxConcurrentDownloads,
    required this.downloadsNewestFirst,
    required this.maxDownloadsPerSite,
    required this.bulkLookupWorkers,
    required this.bulkLookupDelayMs,
    required this.downloadNotificationsEnabled,
    required this.downloadNetworkPolicy,
    this.downloadSidecarFormat = SidecarFormat.off,
    required this.colors,
    required this.volumeKeyViewerNavigation,
    required this.searchBarScrollBehavior,
    required this.pinResultsBar,
    required this.downloadsPaused,
    this.openLinksInApp = false,
    this.confirmExit = true,
    required this.lookupsPaused,
    required this.disabledBlacklistTags,
    required this.confirmBulkDownloadFolder,
    required this.showFavoriteTagCounts,
    required this.searchBarPosition,
    required this.hapticFeedbackLevel,
    required this.autoBackup,
    required this.videoCacheMaxSize,
  });

  Settings.fromJson(Map<String, dynamic> json)
    : safeMode = json['safeMode'] ?? true,
      listing = ImageListingSettings.fromJson(json),
      viewer = ImageViewerSettings.fromJson(json),
      blacklistedTags = json['hideBlacklist'] ?? '',
      themeMode = KurumiThemeMode.parse(
        json['themeMode'],
      ),
      dataCollectingStatus = DataCollectingStatus.parse(
        json['dataCollectingStatus'],
      ),
      language = json['language'] ?? 'en-US',
      downloadPath = json['downloadPath'],
      imageQualityInFullView = ImageQuality.parse(
        json['imageQualityInFullView'],
      ),
      downloadQuality = DownloadQuality.parse(json['downloadQuality']),
      autoFocusSearchBar = json['autoFocusSearchBar'] ?? true,
      historyTapSearches = json['historyTapSearches'] ?? true,
      downloadedLayout = json['downloadedLayout'] ?? 'grid',
      currentBooruConfigId = json['currentBooruConfigId'],
      booruConfigIdOrders = json['booruConfigIdOrders'] != null
          ? castOrFallback<String>(json['booruConfigIdOrders'], '')
          : '',
      enableIncognitoModeForKeyboard =
          json['enableIncognitoModeForKeyboard'] ?? false,
      enableDynamicColoring = json['enableDynamicColoring'] ?? false,
      clearImageCacheOnStartup = json['clearImageCacheOnStartup'] ?? false,
      appLockType = AppLockType.parse(json['appLockType']),
      appLockTimeoutSeconds = json['appLockTimeoutSeconds'] ?? 30,
      hideAppPreviewWhenBackgrounded =
          json['hideAppPreviewWhenBackgrounded'] ?? false,
      bookmarkFilterType = BookmarkFilterType.parse(json['bookmarkFilterType']),
      booruConfigSelectorPosition = BooruConfigSelectorPosition.parse(
        json['booruConfigSelectorPosition'],
      ),
      booruConfigSelectorScrollDirection = BooruConfigScrollDirection.parse(
        json['booruConfigSelectorScrollDirection'],
      ),
      booruConfigLabelVisibility = BooruConfigLabelVisibility.parse(
        json['booruConfigLabelVisibility'],
      ),
      downloadFileExistedBehavior = DownloadFileExistedBehavior.parse(
        json['downloadFileExistedBehavior'],
      ),
      downloadNotificationsEnabled =
          json['downloadNotificationsEnabled'] as bool? ?? true,
      downloadSidecarFormat = SidecarFormat.parse(
        json['downloadSidecarFormat'],
      ),
      downloadNetworkPolicy = DownloadNetworkPolicy.parse(
        json['downloadNetworkPolicy'],
      ),
      colors = json['colors'] != null
          ? ColorSettings.fromJson(json['colors'])
          : null,
      searchBarScrollBehavior = SearchBarScrollBehavior.parse(
        json['searchBarScrollBehavior'],
      ),
      pinResultsBar = switch (json['pinResultsBar']) {
        final bool value => value,
        _ => true,
      },
      downloadsPaused = switch (json['downloadsPaused']) {
        final bool value => value,
        _ => false,
      },
      openLinksInApp = switch (json['openLinksInApp']) {
        final bool value => value,
        _ => false,
      },
      confirmExit = switch (json['confirmExit']) {
        final bool value => value,
        _ => true,
      },
      lookupsPaused = switch (json['lookupsPaused']) {
        final bool value => value,
        _ => false,
      },
      confirmBulkDownloadFolder = switch (json['confirmBulkDownloadFolder']) {
        final bool value => value,
        _ => true,
      },
      showFavoriteTagCounts = switch (json['showFavoriteTagCounts']) {
        final bool value => value,
        _ => true,
      },
      disabledBlacklistTags = switch (json['disabledBlacklistTags']) {
        final List<dynamic> tags => {
          for (final tag in tags)
            if (tag case final String value) value,
        },
        _ => const {},
      },
      searchBarPosition = SearchBarPosition.parse(
        json['searchBarPosition'],
      ),
      hapticFeedbackLevel = HapticFeedbackLevel.parse(
        json['hapticFeedbackLevel'],
      ),
      volumeKeyViewerNavigation = json['volumeKeyViewerNavigation'] ?? false,
      reduceAnimations = json['reduceAnimations'] ?? false,
      downloadFolderBySite = json['downloadFolderBySite'] ?? true,
      downloadFolderBySearch = json['downloadFolderBySearch'] ?? false,
      downloadFolderByMediaType = json['downloadFolderByMediaType'] ?? false,
      downloadPathPrompted = json['downloadPathPrompted'] ?? false,
      showErrorDetails = json['showErrorDetails'] ?? false,
      maxConcurrentDownloads = switch (json['maxConcurrentDownloads']) {
        // A saved value above the limit becomes the limit.
        final int n when n >= 1 => n.clamp(1, kMaxConcurrentDownloadsLimit),
        _ => kDefaultMaxConcurrentDownloads,
      },
      downloadsNewestFirst = json['downloadsNewestFirst'] ?? false,
      maxDownloadsPerSite = switch (json['maxDownloadsPerSite']) {
        final int n when n >= 1 => n.clamp(1, kMaxConcurrentDownloadsLimit),
        _ => 0,
      },
      bulkLookupWorkers = switch (json['bulkLookupWorkers']) {
        final int n when n >= 1 => n.clamp(1, kMaxBulkLookupWorkers),
        _ => kDefaultBulkLookupWorkers,
      },
      bulkLookupDelayMs = switch (json['bulkLookupDelayMs']) {
        final int n when kBulkLookupDelayOptionsMs.contains(n) => n,
        _ => kDefaultBulkLookupDelayMs,
      },
      swipeAreaToOpenSidebarPercentage =
          json['swipeAreaToOpenSidebarPercentage'] ?? 5,
      autoBackup = AutoBackupSettings.parse(json['autoBackup']),
      videoCacheMaxSize = switch (json['videoCacheMaxSize']) {
        final v? => CacheSize.tryParse(v) ?? CacheSize.oneGigabyte,
        _ => CacheSize.oneGigabyte,
      };

  static const defaultSettings = Settings(
    listing: ImageListingSettings(
      gridSize: GridSize.defaultValue,
      imageListType: ImageListType.defaultValue,
      imageQuality: ImageQuality.defaultValue,
      pageMode: PageMode.defaultValue,
      pageIndicatorPosition: PageIndicatorPosition.defaultValue,
      showScoresInGrid: false,
      showPostListConfigHeader: true,
      mediaBlurCondition: MediaBlurCondition.defaultValue,
      imageGridSpacing: 4,
      imageBorderRadius: 4,
      imageGridPadding: 16,
      imageGridAspectRatio: 0.7,
      postsPerPage: 60,
      animatedPostsDefaultState: AnimatedPostsDefaultState.defaultValue,
    ),
    viewer: ImageViewerSettings(
      swipeMode: PostDetailsSwipeMode.defaultValue,
      postDetailsOverlayInitialState:
          PostDetailsOverlayInitialState.defaultValue,
      slideshowDirection: SlideshowDirection.defaultValue,
      slideshowInterval: 6,
      slideshowTransitionType: SlideshowTransitionType.defaultValue,
      slideshowVideoBehavior: SlideshowVideoBehavior.defaultValue,
      videoAudioDefaultState: VideoAudioDefaultState.defaultValue,
      videoPlayerEngine: VideoPlayerEngine.defaultValue,
      videoAudioFocusMode: VideoAudioFocusMode.defaultValue,
      enableVideoCache: true,
      doubleTapSeekDuration: 5,
    ),
    colors: null,
    safeMode: true,
    blacklistedTags: '',
    themeMode: KurumiThemeMode.defaultValue,
    language: 'en-US',
    dataCollectingStatus: DataCollectingStatus.defaultValue,
    downloadPath: null,
    imageQualityInFullView: ImageQuality.defaultValue,
    autoFocusSearchBar: true,
    currentBooruConfigId: -1,
    booruConfigIdOrders: '',
    downloadQuality: DownloadQuality.defaultValue,
    enableIncognitoModeForKeyboard: false,
    enableDynamicColoring: false,
    clearImageCacheOnStartup: false,
    appLockType: AppLockType.defaultValue,
    appLockTimeoutSeconds: 30,
    hideAppPreviewWhenBackgrounded: false,
    bookmarkFilterType: BookmarkFilterType.defaultValue,
    booruConfigSelectorPosition: BooruConfigSelectorPosition.defaultValue,
    booruConfigSelectorScrollDirection: BooruConfigScrollDirection.defaultValue,
    swipeAreaToOpenSidebarPercentage: 5,
    booruConfigLabelVisibility: BooruConfigLabelVisibility.defaultValue,
    reduceAnimations: false,
    downloadFileExistedBehavior: DownloadFileExistedBehavior.defaultValue,
    downloadFolderBySite: true,
    downloadFolderBySearch: false,
    downloadFolderByMediaType: false,
    downloadPathPrompted: false,
    showErrorDetails: false,
    maxConcurrentDownloads: kDefaultMaxConcurrentDownloads,
    downloadsNewestFirst: false,
    maxDownloadsPerSite: 0,
    bulkLookupWorkers: kDefaultBulkLookupWorkers,
    bulkLookupDelayMs: kDefaultBulkLookupDelayMs,
    downloadNotificationsEnabled: true,
    downloadNetworkPolicy: DownloadNetworkPolicy.defaultValue,
    volumeKeyViewerNavigation: false,
    searchBarScrollBehavior: SearchBarScrollBehavior.defaultValue,
    pinResultsBar: true,
    downloadsPaused: false,
    lookupsPaused: false,
    disabledBlacklistTags: {},
    confirmBulkDownloadFolder: true,
    showFavoriteTagCounts: true,
    searchBarPosition: SearchBarPosition.defaultValue,
    hapticFeedbackLevel: HapticFeedbackLevel.defaultValue,
    autoBackup: AutoBackupSettings.defaultValue,
    videoCacheMaxSize: CacheSize.defaultValue,
  );

  final ImageListingSettings listing;

  final ImageViewerSettings viewer;

  final String blacklistedTags;
  final String language;
  final bool safeMode;
  final KurumiThemeMode themeMode;
  final DataCollectingStatus dataCollectingStatus;

  final String? downloadPath;

  final ImageQuality imageQualityInFullView;

  final bool autoFocusSearchBar;

  /// Tapping a past or saved search runs it at once instead of adding its
  /// tags to the search bar.
  final bool historyTapSearches;

  /// How the Downloaded page lays out files: grid, masonry or list.
  final String downloadedLayout;

  final int currentBooruConfigId;

  final String booruConfigIdOrders;

  final DownloadQuality downloadQuality;

  final bool enableIncognitoModeForKeyboard;

  final bool enableDynamicColoring;

  final bool clearImageCacheOnStartup;

  final AppLockType appLockType;

  final int appLockTimeoutSeconds;

  final bool hideAppPreviewWhenBackgrounded;

  final BookmarkFilterType bookmarkFilterType;

  final BooruConfigSelectorPosition booruConfigSelectorPosition;

  final BooruConfigScrollDirection booruConfigSelectorScrollDirection;

  final int swipeAreaToOpenSidebarPercentage;

  final BooruConfigLabelVisibility booruConfigLabelVisibility;

  final bool reduceAnimations;

  final DownloadFileExistedBehavior downloadFileExistedBehavior;

  /// Subfolders inside the download location, nested in this order:
  /// site / search / media type.
  final bool downloadFolderBySite;
  final bool downloadFolderBySearch;
  final bool downloadFolderByMediaType;

  /// Whether the first download already asked where files should go.
  final bool downloadPathPrompted;

  /// Whether error messages include the raw error and stack trace.
  final bool showErrorDetails;

  /// How many files download at the same time.
  final int maxConcurrentDownloads;

  /// Order of the download manager lists.
  final bool downloadsNewestFirst;

  /// Files from one site downloading at the same time; 0 means only
  /// [maxConcurrentDownloads] applies.
  final int maxDownloadsPerSite;

  /// Post pages looked up at once while preparing a bulk download.
  final int bulkLookupWorkers;

  /// Pause after each of those lookups, in milliseconds.
  final int bulkLookupDelayMs;

  final bool downloadNotificationsEnabled;
  final SidecarFormat downloadSidecarFormat;

  final DownloadNetworkPolicy downloadNetworkPolicy;

  final ColorSettings? colors;

  final bool volumeKeyViewerNavigation;

  final SearchBarScrollBehavior searchBarScrollBehavior;

  /// Whether the bar with the post count stays on screen while scrolling.
  final bool pinResultsBar;

  /// Whether every download was paused from the download manager. Queued
  /// downloads don't start until this is cleared.
  final bool downloadsPaused;

  /// Whether web links open in a browser tab inside the app instead of the
  /// default browser app.
  final bool openLinksInApp;

  /// Whether backing out of the home screen asks before closing the app.
  final bool confirmExit;

  /// Whether looking up file links for bulk downloads and link imports was
  /// paused along with the downloads.
  final bool lookupsPaused;

  /// Blacklisted tags switched off in a post grid; they stay off in every
  /// grid until switched back on.
  final Set<String> disabledBlacklistTags;

  /// Whether downloading selected posts first shows the folder they go to.
  final bool confirmBulkDownloadFolder;

  /// Whether favorite tags show how many posts they have on the site.
  final bool showFavoriteTagCounts;

  final SearchBarPosition searchBarPosition;

  final HapticFeedbackLevel hapticFeedbackLevel;

  final AutoBackupSettings autoBackup;

  final CacheSize videoCacheMaxSize;

  Settings copyWith({
    String? blacklistedTags,
    String? language,
    bool? safeMode,
    KurumiThemeMode? themeMode,
    DataCollectingStatus? dataCollectingStatus,
    String? downloadPath,
    ImageQuality? imageQualityInFullView,
    bool? autoFocusSearchBar,
    bool? historyTapSearches,
    String? downloadedLayout,
    int? currentBooruConfigId,
    String? booruConfigIdOrders,
    DownloadQuality? downloadQuality,
    bool? enableIncognitoModeForKeyboard,
    bool? enableDynamicColoring,
    bool? clearImageCacheOnStartup,
    AppLockType? appLockType,
    int? appLockTimeoutSeconds,
    bool? hideAppPreviewWhenBackgrounded,
    BookmarkFilterType? bookmarkFilterType,
    PostGestureConfig? postGestures,
    BooruConfigSelectorPosition? booruConfigSelectorPosition,
    BooruConfigScrollDirection? booruConfigSelectorScrollDirection,
    int? swipeAreaToOpenSidebarPercentage,
    BooruConfigLabelVisibility? booruConfigLabelVisibility,
    bool? reduceAnimations,
    DownloadFileExistedBehavior? downloadFileExistedBehavior,
    bool? downloadFolderBySite,
    bool? downloadFolderBySearch,
    bool? downloadFolderByMediaType,
    bool? downloadPathPrompted,
    bool? showErrorDetails,
    int? maxConcurrentDownloads,
    bool? downloadsNewestFirst,
    int? maxDownloadsPerSite,
    int? bulkLookupWorkers,
    int? bulkLookupDelayMs,
    bool? downloadNotificationsEnabled,
    DownloadNetworkPolicy? downloadNetworkPolicy,
    SidecarFormat? downloadSidecarFormat,
    ImageListingSettings? listing,
    ImageViewerSettings? viewer,
    ColorSettings? colors,
    bool? volumeKeyViewerNavigation,
    SearchBarScrollBehavior? searchBarScrollBehavior,
    bool? pinResultsBar,
    bool? downloadsPaused,
    bool? openLinksInApp,
    bool? confirmExit,
    bool? lookupsPaused,
    Set<String>? disabledBlacklistTags,
    bool? confirmBulkDownloadFolder,
    bool? showFavoriteTagCounts,
    SearchBarPosition? searchBarPosition,
    HapticFeedbackLevel? hapticFeedbackLevel,
    AutoBackupSettings? autoBackup,
    CacheSize? videoCacheMaxSize,
  }) => Settings(
    listing: listing ?? this.listing,
    viewer: viewer ?? this.viewer,
    safeMode: safeMode ?? this.safeMode,
    blacklistedTags: blacklistedTags ?? this.blacklistedTags,
    themeMode: themeMode ?? this.themeMode,
    language: language ?? this.language,
    dataCollectingStatus: dataCollectingStatus ?? this.dataCollectingStatus,
    downloadPath: downloadPath ?? this.downloadPath,
    imageQualityInFullView:
        imageQualityInFullView ?? this.imageQualityInFullView,
    autoFocusSearchBar: autoFocusSearchBar ?? this.autoFocusSearchBar,
    historyTapSearches: historyTapSearches ?? this.historyTapSearches,
    downloadedLayout: downloadedLayout ?? this.downloadedLayout,
    currentBooruConfigId: currentBooruConfigId ?? this.currentBooruConfigId,
    booruConfigIdOrders: booruConfigIdOrders ?? this.booruConfigIdOrders,
    downloadQuality: downloadQuality ?? this.downloadQuality,
    enableIncognitoModeForKeyboard:
        enableIncognitoModeForKeyboard ?? this.enableIncognitoModeForKeyboard,
    enableDynamicColoring: enableDynamicColoring ?? this.enableDynamicColoring,
    clearImageCacheOnStartup:
        clearImageCacheOnStartup ?? this.clearImageCacheOnStartup,
    appLockType: appLockType ?? this.appLockType,
    appLockTimeoutSeconds: appLockTimeoutSeconds ?? this.appLockTimeoutSeconds,
    hideAppPreviewWhenBackgrounded:
        hideAppPreviewWhenBackgrounded ?? this.hideAppPreviewWhenBackgrounded,
    bookmarkFilterType: bookmarkFilterType ?? this.bookmarkFilterType,
    booruConfigSelectorPosition:
        booruConfigSelectorPosition ?? this.booruConfigSelectorPosition,
    booruConfigSelectorScrollDirection:
        booruConfigSelectorScrollDirection ??
        this.booruConfigSelectorScrollDirection,
    swipeAreaToOpenSidebarPercentage:
        swipeAreaToOpenSidebarPercentage ??
        this.swipeAreaToOpenSidebarPercentage,
    booruConfigLabelVisibility:
        booruConfigLabelVisibility ?? this.booruConfigLabelVisibility,
    reduceAnimations: reduceAnimations ?? this.reduceAnimations,
    downloadFileExistedBehavior:
        downloadFileExistedBehavior ?? this.downloadFileExistedBehavior,
    downloadFolderBySite: downloadFolderBySite ?? this.downloadFolderBySite,
    downloadFolderBySearch:
        downloadFolderBySearch ?? this.downloadFolderBySearch,
    downloadFolderByMediaType:
        downloadFolderByMediaType ?? this.downloadFolderByMediaType,
    downloadPathPrompted: downloadPathPrompted ?? this.downloadPathPrompted,
    showErrorDetails: showErrorDetails ?? this.showErrorDetails,
    maxConcurrentDownloads:
        maxConcurrentDownloads ?? this.maxConcurrentDownloads,
    downloadsNewestFirst: downloadsNewestFirst ?? this.downloadsNewestFirst,
    maxDownloadsPerSite: maxDownloadsPerSite ?? this.maxDownloadsPerSite,
    bulkLookupWorkers: bulkLookupWorkers ?? this.bulkLookupWorkers,
    bulkLookupDelayMs: bulkLookupDelayMs ?? this.bulkLookupDelayMs,
    downloadNotificationsEnabled:
        downloadNotificationsEnabled ?? this.downloadNotificationsEnabled,
    downloadNetworkPolicy: downloadNetworkPolicy ?? this.downloadNetworkPolicy,
    downloadSidecarFormat: downloadSidecarFormat ?? this.downloadSidecarFormat,
    colors: colors ?? this.colors,
    volumeKeyViewerNavigation:
        volumeKeyViewerNavigation ?? this.volumeKeyViewerNavigation,
    searchBarScrollBehavior:
        searchBarScrollBehavior ?? this.searchBarScrollBehavior,
    pinResultsBar: pinResultsBar ?? this.pinResultsBar,
    downloadsPaused: downloadsPaused ?? this.downloadsPaused,
    openLinksInApp: openLinksInApp ?? this.openLinksInApp,
    confirmExit: confirmExit ?? this.confirmExit,
    lookupsPaused: lookupsPaused ?? this.lookupsPaused,
    disabledBlacklistTags: disabledBlacklistTags ?? this.disabledBlacklistTags,
    confirmBulkDownloadFolder:
        confirmBulkDownloadFolder ?? this.confirmBulkDownloadFolder,
    showFavoriteTagCounts: showFavoriteTagCounts ?? this.showFavoriteTagCounts,
    searchBarPosition: searchBarPosition ?? this.searchBarPosition,
    hapticFeedbackLevel: hapticFeedbackLevel ?? this.hapticFeedbackLevel,
    autoBackup: autoBackup ?? this.autoBackup,
    videoCacheMaxSize: videoCacheMaxSize ?? this.videoCacheMaxSize,
  );

  Map<String, dynamic> toJson() {
    final listing = this.listing.toJson();
    final viewer = this.viewer.toJson();

    return {
      ...listing,
      ...viewer,
      'safeMode': safeMode,
      'hideBlacklist': blacklistedTags,
      'themeMode': themeMode.index,
      'dataCollectingStatus': dataCollectingStatus.toData(),
      'language': language,
      'downloadPath': downloadPath,
      'imageQualityInFullView': imageQualityInFullView.toData(),
      'autoFocusSearchBar': autoFocusSearchBar,
      'historyTapSearches': historyTapSearches,
      'downloadedLayout': downloadedLayout,
      'currentBooruConfigId': currentBooruConfigId,
      'booruConfigIdOrders': booruConfigIdOrders,
      'downloadQuality': downloadQuality.toData(),
      'enableIncognitoModeForKeyboard': enableIncognitoModeForKeyboard,
      'enableDynamicColoring': enableDynamicColoring,
      'clearImageCacheOnStartup': clearImageCacheOnStartup,
      'appLockType': appLockType.toData(),
      'appLockTimeoutSeconds': appLockTimeoutSeconds,
      'hideAppPreviewWhenBackgrounded': hideAppPreviewWhenBackgrounded,
      'bookmarkFilterType': bookmarkFilterType.toData(),
      'booruConfigSelectorPosition': booruConfigSelectorPosition.toData(),
      'booruConfigSelectorScrollDirection': booruConfigSelectorScrollDirection
          .toData(),
      'swipeAreaToOpenSidebarPercentage': swipeAreaToOpenSidebarPercentage,
      'booruConfigLabelVisibility': booruConfigLabelVisibility.toData(),
      'reduceAnimations': reduceAnimations,
      'downloadFileExistedBehavior': downloadFileExistedBehavior.toData(),
      'downloadFolderBySite': downloadFolderBySite,
      'downloadFolderBySearch': downloadFolderBySearch,
      'downloadFolderByMediaType': downloadFolderByMediaType,
      'downloadPathPrompted': downloadPathPrompted,
      'showErrorDetails': showErrorDetails,
      'maxConcurrentDownloads': maxConcurrentDownloads,
      'downloadsNewestFirst': downloadsNewestFirst,
      'maxDownloadsPerSite': maxDownloadsPerSite,
      'bulkLookupWorkers': bulkLookupWorkers,
      'bulkLookupDelayMs': bulkLookupDelayMs,
      'downloadNotificationsEnabled': downloadNotificationsEnabled,
      'downloadNetworkPolicy': downloadNetworkPolicy.toData(),
      'downloadSidecarFormat': downloadSidecarFormat.name,
      'colors': colors?.toJson(),
      'volumeKeyViewerNavigation': volumeKeyViewerNavigation,
      'searchBarScrollBehavior': searchBarScrollBehavior.toData(),
      'pinResultsBar': pinResultsBar,
      'downloadsPaused': downloadsPaused,
      'openLinksInApp': openLinksInApp,
      'confirmExit': confirmExit,
      'lookupsPaused': lookupsPaused,
      'disabledBlacklistTags': disabledBlacklistTags.toList(),
      'confirmBulkDownloadFolder': confirmBulkDownloadFolder,
      'showFavoriteTagCounts': showFavoriteTagCounts,
      'searchBarPosition': searchBarPosition.toData(),
      'hapticFeedbackLevel': hapticFeedbackLevel.toData(),
      'autoBackup': autoBackup.toJson(),
      'videoCacheMaxSize': videoCacheMaxSize.displayString(),
    };
  }

  @override
  List<Object?> get props => [
    listing,
    viewer,
    safeMode,
    blacklistedTags,
    themeMode,
    language,
    dataCollectingStatus,
    downloadPath,
    imageQualityInFullView,
    autoFocusSearchBar,
    historyTapSearches,
    downloadedLayout,
    currentBooruConfigId,
    booruConfigIdOrders,
    downloadQuality,
    enableIncognitoModeForKeyboard,
    enableDynamicColoring,
    clearImageCacheOnStartup,
    appLockType,
    appLockTimeoutSeconds,
    hideAppPreviewWhenBackgrounded,
    bookmarkFilterType,
    booruConfigSelectorPosition,
    booruConfigSelectorScrollDirection,
    swipeAreaToOpenSidebarPercentage,
    booruConfigLabelVisibility,
    reduceAnimations,
    downloadFileExistedBehavior,
    downloadFolderBySite,
    downloadFolderBySearch,
    downloadFolderByMediaType,
    downloadPathPrompted,
    showErrorDetails,
    maxConcurrentDownloads,
    downloadsNewestFirst,
    maxDownloadsPerSite,
    bulkLookupWorkers,
    bulkLookupDelayMs,
    downloadNotificationsEnabled,
    downloadNetworkPolicy,
    downloadSidecarFormat,
    colors,
    volumeKeyViewerNavigation,
    searchBarScrollBehavior,
    pinResultsBar,
    downloadsPaused,
    openLinksInApp,
    confirmExit,
    lookupsPaused,
    disabledBlacklistTags,
    confirmBulkDownloadFolder,
    showFavoriteTagCounts,
    searchBarPosition,
    hapticFeedbackLevel,
    autoBackup,
    videoCacheMaxSize,
  ];

  List<int> get booruConfigIdOrderList {
    try {
      if (booruConfigIdOrders.isEmpty) return [];

      return booruConfigIdOrders.split(' ').map(int.parse).toList();
    } catch (e) {
      return [];
    }
  }
}

class ListingConfigs extends Equatable {
  const ListingConfigs({
    required this.settings,
    required this.enable,
  });

  ListingConfigs.undefined()
    : settings = Settings.defaultSettings.listing,
      enable = false;

  factory ListingConfigs.fromJsonString(String? jsonString) =>
      switch (jsonString) {
        null => ListingConfigs.undefined(),
        final String s => tryDecodeJson(s).fold(
          (_) => ListingConfigs.undefined(),
          (json) => ListingConfigs.fromJson(json),
        ),
      };

  factory ListingConfigs.fromJson(Map<String, dynamic> json) {
    return ListingConfigs(
      settings: ImageListingSettings.fromJson(json['settings']),
      enable: json['enable'],
    );
  }
  final ImageListingSettings settings;
  final bool enable;

  ListingConfigs copyWith({
    ImageListingSettings? settings,
    bool? enable,
  }) {
    return ListingConfigs(
      settings: settings ?? this.settings,
      enable: enable ?? this.enable,
    );
  }

  @override
  List<Object> get props => [settings, enable];

  Map<String, dynamic> toJson() => {
    'settings': settings.toJson(),
    'enable': enable,
  };

  String toJsonString() => jsonEncode(toJson());
}

class ViewerConfigs extends Equatable {
  const ViewerConfigs({
    required this.settings,
    required this.enable,
  });

  ViewerConfigs.undefined()
    : settings = Settings.defaultSettings.viewer,
      enable = false;

  factory ViewerConfigs.fromJsonString(String? jsonString) =>
      switch (jsonString) {
        null => ViewerConfigs.undefined(),
        final String s => tryDecodeJson(s).fold(
          (_) => ViewerConfigs.undefined(),
          (json) => ViewerConfigs.fromJson(json),
        ),
      };

  factory ViewerConfigs.fromJson(Map<String, dynamic> json) {
    return ViewerConfigs(
      settings: ImageViewerSettings.fromJson(json['settings']),
      enable: json['enable'],
    );
  }
  final ImageViewerSettings settings;
  final bool enable;

  ViewerConfigs copyWith({
    ImageViewerSettings? settings,
    bool? enable,
  }) {
    return ViewerConfigs(
      settings: settings ?? this.settings,
      enable: enable ?? this.enable,
    );
  }

  @override
  List<Object> get props => [settings, enable];

  Map<String, dynamic> toJson() => {
    'settings': settings.toJson(),
    'enable': enable,
  };

  String toJsonString() => jsonEncode(toJson());
}

class ImageViewerSettings extends Equatable {
  const ImageViewerSettings({
    required this.swipeMode,
    required this.postDetailsOverlayInitialState,
    required this.slideshowDirection,
    required this.slideshowInterval,
    required this.slideshowTransitionType,
    required this.slideshowVideoBehavior,
    required this.videoAudioDefaultState,
    required this.videoPlayerEngine,
    required this.videoAudioFocusMode,
    required this.enableVideoCache,
    required this.doubleTapSeekDuration,
    this.resumeBufferSeconds = kDefaultResumeBufferSeconds,
    this.seekBarColors = SeekBarColors.defaultValue,
  });

  ImageViewerSettings.fromJson(Map<String, dynamic> json)
    : swipeMode = PostDetailsSwipeMode.parse(json['swipeMode']),
      postDetailsOverlayInitialState = PostDetailsOverlayInitialState.parse(
        json['postDetailsOverlayInitialState'],
      ),
      slideshowDirection = SlideshowDirection.parse(json['slideshowDirection']),
      slideshowInterval = json['slideshowInterval'] ?? 6,
      slideshowTransitionType = SlideshowTransitionType.parse(
        json['slideshowTransitionType'],
      ),
      slideshowVideoBehavior = SlideshowVideoBehavior.parse(
        json['slideshowVideoBehavior'],
      ),
      videoAudioDefaultState = VideoAudioDefaultState.parse(
        json['videoAudioDefaultState'],
      ),
      videoPlayerEngine = VideoPlayerEngine.parse(
        json['videoPlayerEngine'],
      ),
      videoAudioFocusMode = VideoAudioFocusMode.parse(
        json['videoAudioFocusMode'],
      ),
      enableVideoCache = json['enableVideoCache'] ?? true,
      doubleTapSeekDuration = json['doubleTapSeekDuration'] ?? 10,
      resumeBufferSeconds = switch (json['resumeBufferSeconds']) {
        final int v when kResumeBufferOptions.contains(v) => v,
        _ => kDefaultResumeBufferSeconds,
      },
      seekBarColors = SeekBarColors.parse(json['seekBarColors']);

  final PostDetailsSwipeMode swipeMode;
  final PostDetailsOverlayInitialState postDetailsOverlayInitialState;
  final SlideshowDirection slideshowDirection;
  final double slideshowInterval;
  final SlideshowTransitionType slideshowTransitionType;
  final SlideshowVideoBehavior slideshowVideoBehavior;
  final VideoAudioDefaultState videoAudioDefaultState;
  final VideoPlayerEngine videoPlayerEngine;
  final VideoAudioFocusMode videoAudioFocusMode;
  final bool enableVideoCache;
  final int doubleTapSeekDuration;

  /// When a playing video runs out of data, it stays paused until this many
  /// seconds ahead have loaded. 0 leaves it to the player.
  final int resumeBufferSeconds;
  final SeekBarColors seekBarColors;

  ImageViewerSettings copyWith({
    PostDetailsSwipeMode? swipeMode,
    PostDetailsOverlayInitialState? postDetailsOverlayInitialState,
    SlideshowDirection? slideshowDirection,
    double? slideshowInterval,
    SlideshowTransitionType? slideshowTransitionType,
    SlideshowVideoBehavior? slideshowVideoBehavior,
    VideoAudioDefaultState? videoAudioDefaultState,
    VideoPlayerEngine? videoPlayerEngine,
    VideoAudioFocusMode? videoAudioFocusMode,
    bool? enableVideoCache,
    int? doubleTapSeekDuration,
    int? resumeBufferSeconds,
    SeekBarColors? seekBarColors,
  }) {
    return ImageViewerSettings(
      swipeMode: swipeMode ?? this.swipeMode,
      postDetailsOverlayInitialState:
          postDetailsOverlayInitialState ?? this.postDetailsOverlayInitialState,
      slideshowDirection: slideshowDirection ?? this.slideshowDirection,
      slideshowInterval: slideshowInterval ?? this.slideshowInterval,
      slideshowTransitionType:
          slideshowTransitionType ?? this.slideshowTransitionType,
      slideshowVideoBehavior:
          slideshowVideoBehavior ?? this.slideshowVideoBehavior,
      videoAudioDefaultState:
          videoAudioDefaultState ?? this.videoAudioDefaultState,
      videoPlayerEngine: videoPlayerEngine ?? this.videoPlayerEngine,
      videoAudioFocusMode: videoAudioFocusMode ?? this.videoAudioFocusMode,
      enableVideoCache: enableVideoCache ?? this.enableVideoCache,
      doubleTapSeekDuration:
          doubleTapSeekDuration ?? this.doubleTapSeekDuration,
      resumeBufferSeconds: resumeBufferSeconds ?? this.resumeBufferSeconds,
      seekBarColors: seekBarColors ?? this.seekBarColors,
    );
  }

  Map<String, dynamic> toJson() => {
    'swipeMode': swipeMode.toData(),
    'postDetailsOverlayInitialState': postDetailsOverlayInitialState.toData(),
    'slideshowDirection': slideshowDirection.toData(),
    'slideshowInterval': slideshowInterval,
    'slideshowTransitionType': slideshowTransitionType.toData(),
    'slideshowVideoBehavior': slideshowVideoBehavior.toData(),
    'videoAudioDefaultState': videoAudioDefaultState.toData(),
    'videoPlayerEngine': videoPlayerEngine.toData(),
    'videoAudioFocusMode': videoAudioFocusMode.toData(),
    'enableVideoCache': enableVideoCache,
    'doubleTapSeekDuration': doubleTapSeekDuration,
    'resumeBufferSeconds': resumeBufferSeconds,
    'seekBarColors': seekBarColors.toData(),
  };

  @override
  List<Object> get props => [
    swipeMode,
    postDetailsOverlayInitialState,
    slideshowDirection,
    slideshowInterval,
    slideshowTransitionType,
    slideshowVideoBehavior,
    videoAudioDefaultState,
    videoPlayerEngine,
    videoAudioFocusMode,
    enableVideoCache,
    doubleTapSeekDuration,
    resumeBufferSeconds,
    seekBarColors,
  ];
}

class ImageListingSettings extends Equatable {
  const ImageListingSettings({
    required this.gridSize,
    required this.imageListType,
    required this.imageQuality,
    required this.pageMode,
    required this.pageIndicatorPosition,
    required this.showScoresInGrid,
    this.thumbnailIndexStyle = ThumbnailIndexStyle.none,
    required this.showPostListConfigHeader,
    required this.mediaBlurCondition,
    required this.imageGridSpacing,
    required this.imageBorderRadius,
    required this.imageGridPadding,
    required this.imageGridAspectRatio,
    required this.postsPerPage,
    required this.animatedPostsDefaultState,
    this.gridColumns = 0,
  });

  ImageListingSettings.fromJson(Map<String, dynamic> json)
    : gridSize = GridSize.parse(json['gridSize']),
      imageQuality = ImageQuality.parse(json['imageQuality']),
      imageListType = ImageListType.parse(json['imageListType']),
      pageMode = PageMode.parse(
        json['contentOrganizationCategory'],
      ),
      showScoresInGrid = json['showScoresInGrid'] ?? false,
      thumbnailIndexStyle = ThumbnailIndexStyle.parse(
        json['thumbnailIndexStyle'],
      ),
      showPostListConfigHeader = json['showPostListConfigHeader'] ?? true,
      imageBorderRadius = json['imageBorderRadius'],
      pageIndicatorPosition = PageIndicatorPosition.parse(
        json['pageIndicatorPosition'],
      ),
      mediaBlurCondition = MediaBlurCondition.parse(
        json['mediaBlurCondition'],
      ),
      postsPerPage = json['postsPerPage'] ?? 60,
      imageGridAspectRatio = json['imageGridAspectRatio'] ?? 0.7,
      imageGridPadding = json['imageGridPadding'] ?? 16,
      imageGridSpacing = json['imageGridSpacing'] ?? 4,
      animatedPostsDefaultState = AnimatedPostsDefaultState.parse(
        json['animatedPostsDefaultState'],
      ),
      gridColumns = switch (json['gridColumns']) {
        final int n when n >= 0 && n <= 6 => n,
        _ => 0,
      };

  final GridSize gridSize;
  final ImageListType imageListType;
  final ImageQuality imageQuality;
  final PageMode pageMode;
  final PageIndicatorPosition pageIndicatorPosition;
  final bool showScoresInGrid;
  final ThumbnailIndexStyle thumbnailIndexStyle;
  final bool showPostListConfigHeader;
  final MediaBlurCondition mediaBlurCondition;
  final double imageGridSpacing;
  final double imageBorderRadius;
  final double imageGridPadding;
  final double imageGridAspectRatio;
  final int postsPerPage;
  final AnimatedPostsDefaultState animatedPostsDefaultState;

  /// Columns in grid layouts; 0 picks them from the grid size and width.
  final int gridColumns;

  ImageListingSettings copyWith({
    GridSize? gridSize,
    ImageListType? imageListType,
    ImageQuality? imageQuality,
    PageMode? pageMode,
    PageIndicatorPosition? pageIndicatorPosition,
    bool? showScoresInGrid,
    ThumbnailIndexStyle? thumbnailIndexStyle,
    bool? showPostListConfigHeader,
    MediaBlurCondition? mediaBlurCondition,
    bool? enableDynamicColoring,
    KurumiThemeMode? themeMode,
    double? imageGridSpacing,
    double? imageBorderRadius,
    double? imageGridPadding,
    double? imageGridAspectRatio,
    int? postsPerPage,
    AnimatedPostsDefaultState? animatedPostsDefaultState,
    int? gridColumns,
  }) {
    return ImageListingSettings(
      gridColumns: gridColumns ?? this.gridColumns,
      gridSize: gridSize ?? this.gridSize,
      imageListType: imageListType ?? this.imageListType,
      imageQuality: imageQuality ?? this.imageQuality,
      pageMode: pageMode ?? this.pageMode,
      pageIndicatorPosition:
          pageIndicatorPosition ?? this.pageIndicatorPosition,
      showScoresInGrid: showScoresInGrid ?? this.showScoresInGrid,
      thumbnailIndexStyle: thumbnailIndexStyle ?? this.thumbnailIndexStyle,
      showPostListConfigHeader:
          showPostListConfigHeader ?? this.showPostListConfigHeader,
      mediaBlurCondition: mediaBlurCondition ?? this.mediaBlurCondition,
      imageGridSpacing: imageGridSpacing ?? this.imageGridSpacing,
      imageBorderRadius: imageBorderRadius ?? this.imageBorderRadius,
      imageGridPadding: imageGridPadding ?? this.imageGridPadding,
      imageGridAspectRatio: imageGridAspectRatio ?? this.imageGridAspectRatio,
      postsPerPage: postsPerPage ?? this.postsPerPage,
      animatedPostsDefaultState:
          animatedPostsDefaultState ?? this.animatedPostsDefaultState,
    );
  }

  Map<String, dynamic> toJson() => {
    'gridSize': gridSize.toData(),
    'imageListType': imageListType.toData(),
    'imageQuality': imageQuality.toData(),
    'contentOrganizationCategory': pageMode.toData(),
    'pageIndicatorPosition': pageIndicatorPosition.toData(),
    'showScoresInGrid': showScoresInGrid,
    'thumbnailIndexStyle': thumbnailIndexStyle.toData(),
    'showPostListConfigHeader': showPostListConfigHeader,
    'mediaBlurCondition': mediaBlurCondition.toData(),
    'imageGridSpacing': imageGridSpacing,
    'imageBorderRadius': imageBorderRadius,
    'imageGridPadding': imageGridPadding,
    'imageGridAspectRatio': imageGridAspectRatio,
    'postsPerPage': postsPerPage,
    'animatedPostsDefaultState': animatedPostsDefaultState.toData(),
    'gridColumns': gridColumns,
  };

  @override
  List<Object> get props => [
    gridSize,
    imageListType,
    imageQuality,
    pageMode,
    pageIndicatorPosition,
    showScoresInGrid,
    thumbnailIndexStyle,
    showPostListConfigHeader,
    mediaBlurCondition,
    imageGridSpacing,
    imageBorderRadius,
    imageGridPadding,
    imageGridAspectRatio,
    postsPerPage,
    animatedPostsDefaultState,
    gridColumns,
  ];
}
