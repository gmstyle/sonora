// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Sonora';

  @override
  String get home => 'Home';

  @override
  String get search => 'Search';

  @override
  String get settingsLabel => 'Settings';

  @override
  String get failedToLoadArtist => 'Failed to load artist';

  @override
  String get failedToLoadAlbum => 'Failed to load album';

  @override
  String get albums => 'Albums';

  @override
  String get singles => 'Singles';

  @override
  String get videos => 'Videos';

  @override
  String get similarArtists => 'Similar Artists';

  @override
  String get topSongs => 'Top Songs';

  @override
  String get featuredOn => 'Featured On';

  @override
  String get livePerformances => 'Live performances';

  @override
  String playlistsByArtist(String artist) {
    return 'Playlists by $artist';
  }

  @override
  String get relatedReleases => 'Related Releases';

  @override
  String get popular => 'Popular';

  @override
  String get showLess => 'Show less';

  @override
  String get showMore => 'Show more';

  @override
  String get failedToLoadSongs => 'Failed to load songs';

  @override
  String get playTopSongs => 'Play Top Songs';

  @override
  String get shuffle => 'Shuffle';

  @override
  String get share => 'Share';

  @override
  String get linkCopied => 'Link copied';

  @override
  String get deepLinkNeedsConnection =>
      'Connect to the internet to open this link';

  @override
  String get deepLinkOpenFailed => 'Could not open this link';

  @override
  String get more => 'More';

  @override
  String playingArtist(String artistName) {
    return 'Playing $artistName…';
  }

  @override
  String get failedToPlay => 'Failed to play';

  @override
  String shufflingArtist(String artistName) {
    return 'Shuffling $artistName…';
  }

  @override
  String get follow => 'Follow';

  @override
  String get following => 'Following';

  @override
  String get artistRadio => 'Artist Radio';

  @override
  String failedToStartArtistRadio(String error) {
    return 'Failed to start artist radio: $error';
  }

  @override
  String get subscribers => 'subscribers';

  @override
  String get monthlyListeners => 'Monthly listeners';

  @override
  String get totalViews => 'Total views';

  @override
  String get latestRelease => 'Latest release';

  @override
  String get discography => 'Discography';

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String get views => 'views';

  @override
  String get description => 'Description';

  @override
  String get failedToLoadPlaylist => 'Failed to load playlist';

  @override
  String get failedToLoadVideos => 'Failed to load videos';

  @override
  String get failedToLoadSingles => 'Failed to load singles';

  @override
  String get failedToLoadPodcast => 'Failed to load podcast';

  @override
  String get failedToLoadUser => 'Failed to load user profile';

  @override
  String videoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos',
      one: '1 video',
    );
    return '$_temp0';
  }

  @override
  String albumCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count albums',
      one: '1 album',
    );
    return '$_temp0';
  }

  @override
  String playlistCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists',
      one: '1 playlist',
    );
    return '$_temp0';
  }

  @override
  String singleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count singles',
      one: '1 single',
    );
    return '$_temp0';
  }

  @override
  String get playAll => 'Play all';

  @override
  String get shufflePlay => 'Shuffle play';

  @override
  String get addToQueue => 'Add to Queue';

  @override
  String addedToQueue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Added $_temp0 to queue';
  }

  @override
  String get failedToAddToQueue => 'Failed to add to queue';

  @override
  String playingPlaylist(String playlistName) {
    return 'Playing $playlistName…';
  }

  @override
  String get failedToPlayPlaylist => 'Failed to play playlist';

  @override
  String addedEpisodesToQueue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes',
      one: '1 episode',
    );
    return 'Added $_temp0 to queue';
  }

  @override
  String get noSongsInMix => 'No songs in this mix';

  @override
  String playingSongsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Playing $_temp0…';
  }

  @override
  String shufflingSongsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Shuffling $_temp0…';
  }

  @override
  String shufflingPlaylist(String playlistName) {
    return 'Shuffling $playlistName…';
  }

  @override
  String get allSongsAlreadyDownloading => 'All songs already downloading';

  @override
  String get alreadyDownloaded => 'Already downloaded';

  @override
  String alreadyDownloadedSongs(int count, String playlistName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'are',
      one: 'is',
    );
    return '$_temp0 from $playlistName $_temp1 already downloaded. Downloading again will overwrite existing files. Continue?';
  }

  @override
  String get back => 'Back';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get continueAction => 'Continue';

  @override
  String downloadingSongs(int count, String playlistName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Downloading $_temp0 from $playlistName…';
  }

  @override
  String get likePlaylist => 'Like Playlist';

  @override
  String get unlikePlaylist => 'Unlike Playlist';

  @override
  String downloadedCount(int downloaded, int total) {
    return 'Downloaded $downloaded/$total';
  }

  @override
  String get downloadPlaylist => 'Download Playlist';

  @override
  String get downloadAlbum => 'Download Album';

  @override
  String get playlistEmpty => 'This playlist is empty';

  @override
  String get library => 'Library';

  @override
  String get viewList => 'View List';

  @override
  String get viewGrid => 'View Grid';

  @override
  String get favorites => 'Favorites';

  @override
  String get artists => 'Artists';

  @override
  String get playlists => 'Playlists';

  @override
  String get history => 'History';

  @override
  String get failedToLoadFavorites => 'Failed to load favorites';

  @override
  String get failedToLoadArtists => 'Failed to load artists';

  @override
  String get failedToLoadPlaylists => 'Failed to load playlists';

  @override
  String get failedToLoadLikedPlaylists => 'Failed to load liked playlists';

  @override
  String get failedToLoadAlbums => 'Failed to load albums';

  @override
  String get failedToLoadHistory => 'Failed to load history';

  @override
  String get noFavoritesYet => 'No favorites yet';

  @override
  String get noFavoritesHint =>
      'Tap the heart icon on any song to add it here.';

  @override
  String get noFollowedArtists => 'No followed artists';

  @override
  String get noFollowedArtistsHint =>
      'Follow artists from their artist page to see them here.';

  @override
  String get myPlaylists => 'My Playlists';

  @override
  String get createPlaylist => 'Create Playlist';

  @override
  String get noLocalPlaylistsYet => 'No local playlists yet.';

  @override
  String get deletePlaylist => 'Delete playlist';

  @override
  String deletePlaylistConfirm(String name) {
    return 'Are you sure you want to delete \"$name\"?';
  }

  @override
  String get deleteDownload => 'Delete download';

  @override
  String deleteDownloadConfirm(String name) {
    return 'Are you sure you want to delete \"$name\"?';
  }

  @override
  String get delete => 'Delete';

  @override
  String get likedPlaylists => 'Liked Playlists';

  @override
  String get likePlaylistHint =>
      'Like a playlist from its page to see it here.';

  @override
  String get renamePlaylist => 'Rename playlist';

  @override
  String get noLikedAlbums => 'No liked albums';

  @override
  String get noLikedAlbumsHint => 'Like an album from its page to see it here.';

  @override
  String albumInfo(String artistName, String year) {
    return '$artistName · $year';
  }

  @override
  String get noListeningHistory => 'No listening history';

  @override
  String get noListeningHistoryHint =>
      'Your recently played songs will appear here.';

  @override
  String get clearHistory => 'Clear history';

  @override
  String get clearHistoryConfirm =>
      'Are you sure you want to clear all listening history?';

  @override
  String get clear => 'Clear';

  @override
  String get sortBy => 'Sort by';

  @override
  String get recentlyAdded => 'Recently added';

  @override
  String get leastRecentlyAdded => 'Least recently added';

  @override
  String get alphabetical => 'Alphabetical (A - Z)';

  @override
  String get alphabeticalReverse => 'Alphabetical (Z - A)';

  @override
  String get failedToLoadPlaylistEntries => 'Failed to load playlist entries';

  @override
  String get emptyPlaylist => 'Empty playlist';

  @override
  String get emptyPlaylistHint =>
      'Add songs from the context menu to grow your playlist.';

  @override
  String get remove => 'Remove';

  @override
  String get playlistNameRequired => 'A playlist name is required';

  @override
  String get downloads => 'Downloads';

  @override
  String get failedToLoadDownloads => 'Failed to load downloads';

  @override
  String get noDownloadsYet => 'No downloads yet';

  @override
  String get noDownloadsHint =>
      'Long-press on any song and select Download\nto save it for offline playback.';

  @override
  String get activeDownloads => 'Active Downloads';

  @override
  String get downloadFailed => 'Download failed';

  @override
  String get downloadedSongs => 'Downloaded Songs';

  @override
  String get downloadCollections => 'Library';

  @override
  String get downloadGroupFolders => 'Folders';

  @override
  String get downloadSingles => 'Singles';

  @override
  String get deleteDownloadCollection => 'Delete collection';

  @override
  String deleteDownloadCollectionConfirm(int count, String name) {
    return 'Delete all $count downloaded tracks in \"$name\"?';
  }

  @override
  String get selectDownloadCollection => 'Select a collection';

  @override
  String downloadGroupTrackStats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks',
      one: '1 track',
    );
    return '$_temp0';
  }

  @override
  String get unknownSize => 'unknown size';

  @override
  String get downloadQueued => 'Queued';

  @override
  String get cancelDownload => 'Cancel download';

  @override
  String get cancelAllDownloads => 'Cancel all';

  @override
  String get cancelBatchDownload => 'Cancel';

  @override
  String get downloadInProgress => 'Download in progress';

  @override
  String downloadsInProgress(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count downloads in progress',
      one: '1 download in progress',
    );
    return '$_temp0';
  }

  @override
  String downloadingBatchProgress(String name, int done, int total) {
    return '$name · $done/$total';
  }

  @override
  String songsDownloadedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs downloaded',
      one: '1 song downloaded',
    );
    return '$_temp0';
  }

  @override
  String songDownloaded(String title) {
    return '$title downloaded';
  }

  @override
  String get tapToOpenDownloads => 'Tap to open Downloads';

  @override
  String get downloadErrorWifi => 'Wi-Fi required to download';

  @override
  String get downloadErrorNetwork => 'Network error. Check your connection.';

  @override
  String get downloadErrorStorage => 'Storage error during download';

  @override
  String downloadsStats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String get goToSearch => 'Go to Search';

  @override
  String get sortDownloads => 'Sort by';

  @override
  String get sortNewest => 'Newest first';

  @override
  String get sortByTitle => 'Title';

  @override
  String get sortByYear => 'Year';

  @override
  String get sortBySize => 'Largest first';

  @override
  String downloadTimeLeft(String time) {
    return '$time left';
  }

  @override
  String get searchHint => 'Search songs, artists, albums...';

  @override
  String get askSearchHint => 'Describe the music you want…';

  @override
  String get askChip => 'Ask';

  @override
  String get askInterpretedAs => 'Interpreted as';

  @override
  String get askPlayResults => 'Play results';

  @override
  String get askModelRequired =>
      'Download the Ask model in Settings → Ask first';

  @override
  String get searchForMusic => 'Search for music';

  @override
  String get searchForMusicHint =>
      'Find your favorite songs, artists, and albums';

  @override
  String get recentSearches => 'Recent Searches';

  @override
  String get all => 'All';

  @override
  String get songs => 'Songs';

  @override
  String get searchArtists => 'Artists';

  @override
  String get searchAlbums => 'Albums';

  @override
  String get searchPlaylists => 'Playlists';

  @override
  String get searchCommunityPlaylists => 'Community playlists';

  @override
  String get searchFeaturedPlaylists => 'Featured playlists';

  @override
  String get searchPodcasts => 'Podcasts';

  @override
  String get searchEpisodes => 'Episodes';

  @override
  String get searchProfiles => 'Profiles';

  @override
  String get podcasts => 'Podcasts';

  @override
  String get episodes => 'Episodes';

  @override
  String get profiles => 'Profiles';

  @override
  String get searchFailed => 'Search failed';

  @override
  String get noResults => 'No results';

  @override
  String get noResultsHint => 'Try a different search term';

  @override
  String get topResult => 'Top Result';

  @override
  String get searchQuickMatches => 'Quick matches';

  @override
  String get searchSuggestions => 'Suggestions';

  @override
  String get yourLibrary => 'Your library';

  @override
  String get featuredTrack => 'Featured Track';

  @override
  String get featuredArtist => 'Featured Artist';

  @override
  String get settingsGroupAccountApp => 'Account & app';

  @override
  String get settingsGroupListening => 'Listening & offline';

  @override
  String get settingsGroupData => 'Data';

  @override
  String get androidOnly => 'Android only';

  @override
  String get settingsAppearanceSubtitle =>
      'Theme, AMOLED, colors and vinyl style';

  @override
  String get settingsPlaybackSubtitle =>
      'Crossfade, Up Next, country and language';

  @override
  String get settingsDownloadsSubtitle => 'Folder, Wi-Fi and disk space';

  @override
  String get settingsBackgroundSubtitle =>
      'Battery optimization for background playback';

  @override
  String get settingsPrivacySubtitle => 'Listening and search history';

  @override
  String get settingsBackupSubtitle =>
      'Export, import and local synchronization';

  @override
  String get settingsAboutSubtitle =>
      'Version, licenses, updates and donations';

  @override
  String get aiSettings => 'Ask';

  @override
  String get aiSettingsSubtitle =>
      'Engine for Search, Mix, curiosities, and lyrics translation';

  @override
  String get aiAskModeTitle => 'Engine';

  @override
  String get aiAskModeOnDevice => 'On-device';

  @override
  String get aiAskModeCloud => 'Cloud (Gemini)';

  @override
  String get aiAskModeAuto => 'Auto';

  @override
  String get aiAskModeHint =>
      'Auto uses Gemini when a key is set and you are online; otherwise the on-device model.';

  @override
  String get aiGeminiApiKeyTitle => 'Gemini API key';

  @override
  String get aiGeminiApiKeyHint =>
      'From Google AI Studio. Stored only on this device; prompts go to Google.';

  @override
  String get aiGeminiApiKeySave => 'Save key';

  @override
  String get aiGeminiApiKeyClear => 'Clear key';

  @override
  String get aiGeminiApiKeySaved => 'API key saved';

  @override
  String get aiGeminiApiKeyCleared => 'API key cleared';

  @override
  String get aiGeminiApiKeyMissing => 'Add a Gemini API key for Cloud Ask';

  @override
  String get aiAskModelTitle => 'On-device model (Qwen3 0.6B)';

  @override
  String aiAskModelHint(int sizeMb) {
    return 'Optional pack (~$sizeMb MB) for On-device and Auto when offline.';
  }

  @override
  String get aiAskModelDownload => 'Download model';

  @override
  String aiAskModelDownloading(int percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get aiAskModelReady => 'Model ready';

  @override
  String get aiAskModelRemove => 'Remove model';

  @override
  String get aiAskModelFailed => 'Model download failed';

  @override
  String get wrappedInsightAiBadge => 'Crafted with Ask';

  @override
  String get wrappedPreparingTitle => 'Preparing your Wrapped';

  @override
  String get wrappedPreparingBody =>
      'Ask is crafting your listening story. This can take a moment.';

  @override
  String get wrappedPreparingSkip => 'Start anyway';

  @override
  String get statsInsightTitle => 'Listening insight';

  @override
  String get system => 'System';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get appearance => 'Appearance';

  @override
  String get amoledDarkMode => 'AMOLED dark mode';

  @override
  String get amoledDarkModeHint => 'Use true black background';

  @override
  String get content => 'Content';

  @override
  String get countryGl => 'Country';

  @override
  String get languageHl => 'Language';

  @override
  String get playback => 'Playback';

  @override
  String get crossfade => 'Crossfade';

  @override
  String get duration => 'Duration';

  @override
  String get restoreQueueOnStartup => 'Restore queue on startup';

  @override
  String get autoPlayUpNext => 'Auto-play Up Next';

  @override
  String get autoPlayUpNextHint =>
      'Automatically play related content when queue ends';

  @override
  String get streamAudioQuality => 'Streaming audio quality';

  @override
  String get mediaCacheSize => 'Media cache size';

  @override
  String get mediaCacheSizeHint =>
      'Temporary cache for playback lookahead. Library downloads are not affected.';

  @override
  String get downloadQuality => 'Download quality';

  @override
  String get qualityHigh => 'High';

  @override
  String get qualityMid => 'Medium';

  @override
  String get qualityLow => 'Low';

  @override
  String get downloadsSettings => 'Downloads';

  @override
  String get downloadFolder => 'Download folder';

  @override
  String get defaultLocation => 'Default location';

  @override
  String get downloadOnlyOnWifi => 'Download only on Wi-Fi';

  @override
  String get backgroundPlayback => 'Background Playback';

  @override
  String get privacy => 'Privacy';

  @override
  String get account => 'Account';

  @override
  String get settingsAccountSubtitle =>
      'Sign in with YouTube for personalized feeds';

  @override
  String get accountSignedIn => 'Signed in';

  @override
  String get accountGuest => 'Not signed in';

  @override
  String get accountSignIn => 'Sign in with YouTube';

  @override
  String get accountSignInHint =>
      'Unlock your library feed and age-gated tracks';

  @override
  String get accountSignOut => 'Sign out';

  @override
  String get accountSignOutConfirm =>
      'Remove the saved YouTube sign-in from this device?';

  @override
  String get accountLinkDevice => 'Link a device';

  @override
  String get accountLinkDeviceHint =>
      'Scan a QR code shown on TV or Linux to send your sign-in';

  @override
  String get accountSignInUnavailable =>
      'Sign-in isn’t available on this device';

  @override
  String get accountSignInFailed =>
      'Couldn’t finish signing in. Please try again.';

  @override
  String get accountLoginDesktopStarting =>
      'Opening the YouTube sign-in window…';

  @override
  String get accountLoginDesktopHint =>
      'Finish signing in inside the YouTube window that just opened. It closes by itself when the session is ready.';

  @override
  String get accountLoginDesktopFinishing => 'Signed in, syncing your library…';

  @override
  String get accountLoginDesktopFailed =>
      'Couldn’t finish the Google sign-in. Try again, or link this device from your phone.';

  @override
  String get accountLoginUseQr => 'Link with my phone';

  @override
  String get accountLoginMethodWebview => 'Sign in with Google';

  @override
  String get accountLoginMethodWebviewHint =>
      'Open a YouTube sign-in window on this computer';

  @override
  String get accountLoginMethodQrHint =>
      'Scan a QR code from a signed-in Android phone on the same Wi-Fi';

  @override
  String get deviceLinkTitle => 'Link devices';

  @override
  String get deviceLinkIntro =>
      'Scan the QR code shown in Sonora on your TV or computer. This phone must already be signed in.';

  @override
  String get deviceLinkOpenCamera => 'Open camera';

  @override
  String get deviceLinkScanHint => 'Point the camera at the device’s QR code';

  @override
  String get deviceLinkSasHint =>
      'This code must match the other device. If it doesn’t, tap Cancel.';

  @override
  String get deviceLinkSend => 'Send sign-in';

  @override
  String get deviceLinkSending => 'Sending sign-in…';

  @override
  String get deviceLinkDone => 'Sent — finish on the other device';

  @override
  String get deviceLinkNeedLogin =>
      'Sign in on this phone first, then scan the QR code.';

  @override
  String get deviceLinkQrTitle => 'Scan with the Sonora app';

  @override
  String get deviceLinkQrHint =>
      'On your phone, open Sonora → Settings → Account → Link a device, then scan this code. Both devices must be on the same Wi-Fi.';

  @override
  String get deviceLinkQrWaiting => 'Waiting for the phone…';

  @override
  String get deviceLinkQrSasHint =>
      'Your phone will show this same code. Send only if they match.';

  @override
  String get deviceLinkErrorNetwork =>
      'Couldn’t reach this device. Check Wi-Fi and try again.';

  @override
  String get deviceLinkErrorTimeout =>
      'Timed out. Generate a new QR code and scan again.';

  @override
  String get deviceLinkErrorPayload =>
      'That QR code isn’t valid. Generate a new one and scan again.';

  @override
  String get deviceLinkErrorGeneric => 'Something went wrong. Try again.';

  @override
  String get deviceLinkNoLanIp =>
      'Couldn’t find a Wi-Fi address. Connect to a network and try again.';

  @override
  String get deviceLinkRegenerate => 'New QR code';

  @override
  String get trackListeningHistory => 'Track listening history';

  @override
  String get clearSearchHistory => 'Clear search history';

  @override
  String get clearListeningHistory => 'Clear listening history';

  @override
  String get clearSearchHistoryConfirm => 'This action cannot be undone.';

  @override
  String get searchHistoryCleared => 'Search history cleared';

  @override
  String get listeningHistoryCleared => 'Listening history cleared';

  @override
  String get backupRestore => 'Backup & Restore';

  @override
  String get exportData => 'Export data';

  @override
  String get exportDataHint => 'Save playlists, likes, and settings';

  @override
  String get importData => 'Import data';

  @override
  String get importDataHint => 'Restore from a backup file';

  @override
  String backupSaved(String path) {
    return 'Backup saved to $path';
  }

  @override
  String get backupExportedSuccessfully => 'Backup exported successfully';

  @override
  String get exportFailed => 'Export failed';

  @override
  String get importBackup => 'Import backup';

  @override
  String get importBackupConfirm =>
      'This will add backed-up songs, artists, and playlists to your existing library. No data will be overwritten.';

  @override
  String get import => 'Import';

  @override
  String get backupImportedSuccessfully => 'Backup imported successfully';

  @override
  String get importFailed => 'Import failed';

  @override
  String get networkPermissionDenied =>
      'Network permission denied. Please check app permissions.';

  @override
  String get localSync => 'Local Synchronization (Wi-Fi)';

  @override
  String get localSyncEnabled => 'Local Visibility';

  @override
  String get localSyncEnabledHint =>
      'Allow other Sonora devices on the local Wi-Fi to sync library data. Settings remain local.';

  @override
  String get syncNow => 'Sync Library';

  @override
  String get syncNowHint =>
      'Find other Sonora devices on the Wi-Fi to merge library data (likes, playlists, history). Settings are not synced.';

  @override
  String get searchingDevices => 'Searching for devices…';

  @override
  String get noDevicesFound => 'No Sonora devices found on local network';

  @override
  String get pairingRequiredTitle => 'Pairing Required';

  @override
  String get pairingRequiredDesc =>
      'Enter the 4-digit PIN shown on the other device to authorize pairing.';

  @override
  String get incorrectPinError => 'Incorrect pairing PIN. Please try again.';

  @override
  String get devicePairingTitle => 'Device Pairing';

  @override
  String devicePairingDesc(String name) {
    return 'The device \"$name\" wants to pair. Type this PIN on the other device to authorize:';
  }

  @override
  String get resetPairedDevices => 'Reset paired devices';

  @override
  String get resetPairedDevicesSuccess => 'Associations successfully reset';

  @override
  String get resetPairedDevicesDesc =>
      'Remove pairing association with all devices';

  @override
  String get pairingRemovedError =>
      'The remote device has removed the pairing. Please pair the devices again.';

  @override
  String get paired => 'Paired';

  @override
  String get pairedDevicesSection => 'My Devices';

  @override
  String get otherDevicesSection => 'Discovered Devices';

  @override
  String get online => 'Online';

  @override
  String get offline => 'Offline';

  @override
  String get resetPairedDevicesConfirmTitle => 'Reset Paired Devices';

  @override
  String get resetPairedDevicesConfirmMsg =>
      'Are you sure you want to remove the pairing association with all devices? Future syncs will require pairing again.';

  @override
  String get pairingSuccess => 'Device paired successfully!';

  @override
  String get accept => 'Accept';

  @override
  String get reject => 'Reject';

  @override
  String get syncStageExporting => 'Exporting local library...';

  @override
  String get syncStageExchanging => 'Exchanging data with remote device...';

  @override
  String get syncStageMerging => 'Merging remote library...';

  @override
  String get syncStageFinalizing => 'Finalizing...';

  @override
  String get syncSummaryTitle => 'Sync Summary';

  @override
  String get syncSummarySuccess => 'Library synchronized successfully!';

  @override
  String syncSummaryAddedSongs(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count favorite songs added',
      one: '1 favorite song added',
    );
    return '$_temp0';
  }

  @override
  String syncSummaryAddedPlaylists(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists added',
      one: '1 playlist added',
    );
    return '$_temp0';
  }

  @override
  String syncSummaryAddedAlbums(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count albums added',
      one: '1 album added',
    );
    return '$_temp0';
  }

  @override
  String syncSummaryAddedArtists(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count artists added',
      one: '1 artist added',
    );
    return '$_temp0';
  }

  @override
  String syncSummaryAddedHistory(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count listening history items added',
      one: '1 listening history item added',
    );
    return '$_temp0';
  }

  @override
  String get syncSummaryNoChanges => 'Your library is already up to date!';

  @override
  String get localSyncAutoEnabled => 'Automatic Sync';

  @override
  String get localSyncAutoEnabledHint =>
      'Sync occurs at app startup, whenever connected to a Wi-Fi network, and every 30 minutes in the background.';

  @override
  String get playlistConflictStrategy => 'Playlist Conflict Strategy';

  @override
  String get playlistConflictStrategyHint =>
      'Choose how to handle conflicting duplicate playlist names';

  @override
  String get conflictStrategyMerge => 'Merge tracks';

  @override
  String get conflictStrategyKeepBoth => 'Keep both (Rename)';

  @override
  String get conflictStrategyOverwrite => 'Overwrite local playlist';

  @override
  String get notificationSyncTitle => 'Sonora Sync Complete';

  @override
  String notificationSyncBody(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new items',
      one: '1 new item',
    );
    return 'Added $_temp0 to your library';
  }

  @override
  String get syncSuccess => 'Library synchronized successfully!';

  @override
  String syncFailed(String error) {
    return 'Synchronization failed: $error';
  }

  @override
  String get syncingData => 'Syncing library...';

  @override
  String get devicesFound => 'Devices found:';

  @override
  String get syncRejected =>
      'The synchronization request was rejected by the remote device.';

  @override
  String get connectionError =>
      'Could not connect to the remote device. Verify both devices are on the same Wi-Fi.';

  @override
  String get updates => 'Updates';

  @override
  String get checkOnStartup => 'Check on startup';

  @override
  String get checkOnStartupHint => 'Auto-check for updates (max once per 24h)';

  @override
  String get checkNow => 'Check now';

  @override
  String get updateAvailable => 'Update Available';

  @override
  String get upToDate => 'Up to Date';

  @override
  String currentVersion(String version) {
    return 'Current version: $version';
  }

  @override
  String latestVersion(String version) {
    return 'Latest version: $version';
  }

  @override
  String get close => 'Close';

  @override
  String get downloadUpdate => 'Download Update';

  @override
  String updateCheckFailed(String error) {
    return 'Update check failed: $error';
  }

  @override
  String get checkingForUpdates => 'Checking for updates…';

  @override
  String get downloadingUpdate => 'Downloading update…';

  @override
  String get verifyingUpdate => 'Verifying update…';

  @override
  String get installingUpdate => 'Installing update…';

  @override
  String get installingUpdateAuthHint =>
      'Enter your administrator password if prompted.';

  @override
  String get restartingApp => 'Restarting Sonora…';

  @override
  String get downloadComplete => 'Download complete';

  @override
  String get installUpdate => 'Install';

  @override
  String get updateChecksumFailed =>
      'The downloaded update file could not be verified. Please try again.';

  @override
  String get updateNoAuthAgent =>
      'No system authentication dialog is available. Download the update manually from GitHub.';

  @override
  String get updateInstallFailed =>
      'Could not install the update package. You can retry or download it manually from GitHub.';

  @override
  String get openGitHubReleases => 'Open GitHub Releases';

  @override
  String get error => 'Error';

  @override
  String get unknownError => 'Unknown error';

  @override
  String get support => 'Support';

  @override
  String get donate => 'Donate';

  @override
  String get donateHint => 'Support the development with a donation';

  @override
  String get supportSonoraTitle => 'Support Sonora';

  @override
  String get supportSonoraBody =>
      'Sonora is free and open-source. A small donation helps cover development and Ask proxy costs.';

  @override
  String get supportSonoraCompactHint =>
      'Buy a coffee to support development & Ask';

  @override
  String get aiCommunitySupportNote => 'The free proxy is community-supported.';

  @override
  String get aiCommunitySupportAction => 'Buy a coffee';

  @override
  String get settingsBackgroundOptimizedBadge => 'Unrestricted';

  @override
  String get settingsBackgroundRestrictedBadge => 'Check battery';

  @override
  String get settingsAiPulseActiveHint => 'Pulse notifications on';

  @override
  String get settingsAccountTapToSignIn =>
      'Sign in to sync playlists, taste and library';

  @override
  String get settingsAccountManageHint => 'Manage YouTube Music session';

  @override
  String get about => 'About';

  @override
  String get appVersion => 'App version';

  @override
  String get licenses => 'Licenses';

  @override
  String get gitHubRepository => 'GitHub repository';

  @override
  String get batteryOptimization => 'Battery Optimization';

  @override
  String get batteryOptimizationHint =>
      'Allow the app to run uninterrupted in the background';

  @override
  String get disableBatteryOptimization => 'Disable battery optimization';

  @override
  String get disableBatteryOptimizationHint =>
      'Prevents Android from stopping playback when the app is in the background';

  @override
  String get manufacturerBatteryOptimization =>
      'Manufacturer battery optimization';

  @override
  String get manufacturerBatteryOptimizationHint =>
      'Additional battery saving features from your device manufacturer';

  @override
  String get backgroundPlaybackPromptTitle => 'Background playback';

  @override
  String get backgroundPlaybackPromptMessage =>
      'Android may interrupt music when Sonora is in the background. Disable battery optimization to keep playback running smoothly.';

  @override
  String get disableNow => 'Disable now';

  @override
  String get notNow => 'Not now';

  @override
  String get dontShowAgain => 'Don\'t show again';

  @override
  String get batteryPromptDismissedHint =>
      'You can still disable battery optimization anytime in Settings → Background Playback if background playback gets interrupted.';

  @override
  String get playingFrom => 'PLAYING FROM';

  @override
  String get nowPlaying => 'NOW PLAYING';

  @override
  String get openPlayer => 'Open player';

  @override
  String get fromTheAlbum => 'From the album';

  @override
  String get aboutTheArtist => 'About the artist';

  @override
  String get fromThePodcast => 'From the podcast';

  @override
  String catalogSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '$count song',
    );
    return '$_temp0';
  }

  @override
  String get previousTrack => 'Previous';

  @override
  String get nextTrack => 'Next';

  @override
  String previousTrackNamed(String title) {
    return 'Previous, $title';
  }

  @override
  String nextTrackNamed(String title) {
    return 'Next, $title';
  }

  @override
  String get mv => 'MV';

  @override
  String get unknownArtist => 'Unknown Artist';

  @override
  String get lyrics => 'Lyrics';

  @override
  String get playerAskCuriosities => 'Curiosities';

  @override
  String get playerAskOriginal => 'Original';

  @override
  String get playerAskTranslate => 'Translate';

  @override
  String get playerAskTranslateLyrics => 'Translate lyrics';

  @override
  String get playerAskAiDisclaimerTitle => 'AI elaboration';

  @override
  String get playerAskAiDisclaimerBody =>
      'Generated by Ask from web sources or your lyrics — not official YouTube Music or Wikipedia content. Verify important facts.';

  @override
  String get playerAskSources => 'Sources';

  @override
  String get playerAskClose => 'Close';

  @override
  String get playerAskCloudRequired =>
      'Cloud Ask with a Gemini API key is required';

  @override
  String get playerAskNoSources =>
      'Could not find reliable sources for this track';

  @override
  String get playerAskNoLyrics => 'No lyrics available to translate';

  @override
  String get playerAskEmpty => 'Ask returned an empty result';

  @override
  String get playerAskFailed => 'Ask failed. Try again';

  @override
  String get related => 'Related';

  @override
  String get failedToLoadRelated => 'Failed to load related content';

  @override
  String get noRelatedContent => 'No related content available';

  @override
  String get showAll => 'Show all';

  @override
  String get queue => 'Queue';

  @override
  String get sleepTimerActive => 'Sleep timer active';

  @override
  String get sleepTimer => 'Sleep timer';

  @override
  String hours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '$count hour',
    );
    return '$_temp0';
  }

  @override
  String minutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '$count minute',
    );
    return '$_temp0';
  }

  @override
  String get cancelTimer => 'Cancel Timer';

  @override
  String get devices => 'Devices';

  @override
  String get shuffleOn => 'Shuffle on';

  @override
  String get shuffleOff => 'Shuffle off';

  @override
  String get repeatAll => 'Repeat all';

  @override
  String get repeatOne => 'Repeat one';

  @override
  String get repeatOff => 'Repeat off';

  @override
  String get queueIsEmpty => 'Queue is empty';

  @override
  String get lyricsNotAvailable => 'Lyrics not available';

  @override
  String get upNext => 'Up Next';

  @override
  String get noUpcomingSongs => 'No upcoming songs';

  @override
  String get playingNext => 'Playing Next';

  @override
  String get userQueueEmpty =>
      'No tracks queued. Add songs from the menu or use Play all.';

  @override
  String get upNextWillPopulate =>
      'Up Next will populate automatically when the queue ends.';

  @override
  String get autoplayDisabled =>
      'Autoplay is off. Enable it to get related tracks when the queue ends.';

  @override
  String get autoplayEnable => 'Enable';

  @override
  String get autoplayDisable => 'Disable autoplay';

  @override
  String get queueNowPlayingChip => 'Now playing';

  @override
  String get clearQueue => 'Clear';

  @override
  String get clearQueueConfirmTitle => 'Clear queue?';

  @override
  String get clearQueueConfirmMessage =>
      'Queued tracks will be removed. The current track and Up Next stay.';

  @override
  String get playNow => 'Play Now';

  @override
  String get playNext => 'Play Next';

  @override
  String get quickActionPlay => 'Play';

  @override
  String get quickActionNext => 'Next';

  @override
  String get quickActionQueue => 'Queue';

  @override
  String get quickActionRadio => 'Radio';

  @override
  String get quickActionPlaylist => 'Playlist';

  @override
  String get quickActionTimer => 'Timer';

  @override
  String get playerTabNotes => 'Notes';

  @override
  String get playerTabRelated => 'Related';

  @override
  String get playerTabAsk => 'Ask';

  @override
  String get goToArtist => 'Go to Artist';

  @override
  String get goToArtists => 'Go to Artists';

  @override
  String get goToAlbum => 'Go to Album';

  @override
  String get goToPlaylist => 'Go to Playlist';

  @override
  String get startRadio => 'Start Radio';

  @override
  String get failedToStartRadio => 'Failed to start radio';

  @override
  String get queueTuneLabel => 'Tune Up Next';

  @override
  String get failedToTuneQueue => 'Couldn\'t update Up Next';

  @override
  String get addToPlaylist => 'Add to Playlist';

  @override
  String get downloaded => 'Downloaded';

  @override
  String get download => 'Download';

  @override
  String get alreadyDownloadedConfirm =>
      'This song is already downloaded. Downloading again will overwrite the existing file. Continue?';

  @override
  String get downloadStarted => 'Download started';

  @override
  String get like => 'Like';

  @override
  String get liked => 'Liked';

  @override
  String get unlike => 'Unlike';

  @override
  String get createNewPlaylist => 'Create New Playlist';

  @override
  String addedTo(String name) {
    return 'Added to \"$name\"';
  }

  @override
  String addedToPlaylist(String playlistName) {
    return 'Added to \"$playlistName\"';
  }

  @override
  String get continueListening => 'Continue Listening';

  @override
  String get yourMusicZone => 'Your music';

  @override
  String get discoverZone => 'Discover';

  @override
  String get forYouZone => 'For you';

  @override
  String get pickedForYou => 'Picked for you';

  @override
  String get refresh => 'Refresh';

  @override
  String get failedToLoadHomeFeed => 'Failed to load home feed';

  @override
  String get yourPlaylists => 'Your playlists';

  @override
  String get yourArtists => 'Your artists';

  @override
  String get likedAlbumsHome => 'Liked albums';

  @override
  String get newReleases => 'New releases';

  @override
  String get trending => 'Trending';

  @override
  String get discover => 'Discover';

  @override
  String get similarArtistsHome => 'Similar artists';

  @override
  String get explore => 'Explore';

  @override
  String get charts => 'Charts';

  @override
  String get moodsAndGenres => 'Moods & genres';

  @override
  String get topArtists => 'Top Artists';

  @override
  String get chartVideos => 'Top music videos';

  @override
  String get chartDaily => 'Daily';

  @override
  String get chartWeekly => 'Weekly';

  @override
  String get chartGenres => 'Genres';

  @override
  String get chartLanguages => 'Languages';

  @override
  String get failedToLoadExplore => 'Failed to load explore content';

  @override
  String get noContentAvailable => 'No content available';

  @override
  String get retry => 'Retry';

  @override
  String get newPlaylist => 'New playlist';

  @override
  String get playlistName => 'Playlist name';

  @override
  String get myPlaylist => 'My playlist';

  @override
  String get save => 'Save';

  @override
  String get onLabel => 'On';

  @override
  String get offLabel => 'Off';

  @override
  String get reduceEffects => 'Reduce visual effects';

  @override
  String get reduceEffectsHint =>
      'Disable background blurs and shadows to improve performance on older devices';

  @override
  String get goodMorning => 'Good morning';

  @override
  String get goodAfternoon => 'Good afternoon';

  @override
  String get goodEvening => 'Good evening';

  @override
  String get castToDevice => 'Cast to a device';

  @override
  String get castNoDevices => 'No devices found';

  @override
  String get castNoDevicesHint =>
      'Make sure your TV or speaker is on and on the same Wi‑Fi network, then try again.';

  @override
  String get castScanAgain => 'Scan again';

  @override
  String castConnectedTo(String name) {
    return 'Connected to $name';
  }

  @override
  String get disconnect => 'Disconnect';

  @override
  String get alexaBluetooth => 'Amazon Alexa (Bluetooth)';

  @override
  String get alexaBluetoothInstructions =>
      'Say \"Alexa, connect Bluetooth\" and pair from your device\'s panel.';

  @override
  String get openBluetoothSettings => 'Open Bluetooth Settings';

  @override
  String get offlineNotification => 'You\'re offline';

  @override
  String get connectionRestored => 'Connection restored';

  @override
  String get weakConnectionError =>
      'Internet connection is weak or absent. Please check your network or play downloaded tracks.';

  @override
  String get youtubeRateLimitedError =>
      'YouTube temporarily limited this network. Wait a bit, try mobile data, or play downloaded tracks.';

  @override
  String trackUnplayable(String title) {
    return 'Can\'t play \"$title\".';
  }

  @override
  String trackUnplayableSkipped(String title) {
    return 'Can\'t play \"$title\". Playing next.';
  }

  @override
  String tracksUnavailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unavailable',
      one: '1 unavailable',
    );
    return '$_temp0';
  }

  @override
  String get connection => 'Connection';

  @override
  String get offlineMode => 'Offline Mode';

  @override
  String get offlineModeHint =>
      'Play only downloaded tracks and disable network actions';

  @override
  String get offlineModeActiveMessage =>
      'Offline mode is on. Only downloaded tracks can play.';

  @override
  String get offlineModeKeepCurrentHint =>
      'Offline mode on. This track will finish; next plays only if downloaded.';

  @override
  String get noConnectionActiveMessage =>
      'No internet connection. Streaming may fail — downloaded tracks still play.';

  @override
  String get goToDownloads => 'Go to Downloads';

  @override
  String get disableOfflineMode => 'Turn off offline';

  @override
  String get offlineModeDisabled => 'Offline mode disabled';

  @override
  String get noConnectionMessage =>
      'No internet connection. Check your network.';

  @override
  String get importPlaylist => 'Import Playlist';

  @override
  String get importPlaylistHint =>
      'Paste a YouTube Music or Spotify playlist link.';

  @override
  String get youtubePlaylistUrl => 'YouTube or Spotify playlist URL';

  @override
  String get playlistUrlRequired => 'A playlist URL or ID is required';

  @override
  String get playlistImported => 'Playlist imported successfully';

  @override
  String playlistImportedPartial(int imported, int total) {
    return 'Imported $imported of $total tracks';
  }

  @override
  String get importing => 'Importing...';

  @override
  String importingProgress(int current, int total) {
    return 'Importing $current/$total…';
  }

  @override
  String get importMatchReviewTitle => 'Choose the right track';

  @override
  String importMatchReviewProgress(int current, int total) {
    return 'Track $current/$total';
  }

  @override
  String get importMatchReviewSpotifyLabel => 'From Spotify';

  @override
  String get importMatchSkip => 'Skip';

  @override
  String get importMatchSkipAll => 'Skip all remaining';

  @override
  String get importMatchReviewing => 'Reviewing matches…';

  @override
  String get importProgressMatching => 'Matching on YouTube Music';

  @override
  String get importProgressSaving => 'Saving playlist…';

  @override
  String get importAiAssistReadyTitle => 'Ask assist available';

  @override
  String get importAiAssistReadyBody =>
      'If a match is uncertain, Ask can rewrite the search — you confirm before anything is saved.';

  @override
  String get importAiAssistDisabledTitle => 'Ask assist is off';

  @override
  String get importAiAssistDisabledBody =>
      'Download the Ask model in Settings → Ask to improve uncertain Spotify matches.';

  @override
  String get importAiAssistOpenSettings => 'Open Ask settings';

  @override
  String get importJobMinimize => 'Run in background';

  @override
  String get importJobTapToExpand => 'Tap to expand';

  @override
  String get importJobTapToReview => 'Tap to choose matches';

  @override
  String get importJobAlreadyRunning => 'An import is already in progress';

  @override
  String get invalidPlaylistUrlOrId =>
      'Invalid YouTube or Spotify playlist URL';

  @override
  String get playlistEmptyError =>
      'The playlist is empty or could not be retrieved';

  @override
  String get playlistNoMatchesError =>
      'No tracks from this Spotify playlist could be matched on YouTube Music';

  @override
  String get playlistSyncError =>
      'An error occurred while syncing. Please check your internet connection.';

  @override
  String get linkedBadge => 'Linked';

  @override
  String get linkedToSpotify => 'Linked to Spotify';

  @override
  String get linkedToYouTube => 'Linked to YouTube';

  @override
  String get syncFromSpotify => 'Sync from Spotify';

  @override
  String get syncFromYouTube => 'Sync from YouTube';

  @override
  String get syncFromRemote => 'Sync from remote';

  @override
  String get syncingPlaylist => 'Syncing…';

  @override
  String get unlinkPlaylist => 'Unlink';

  @override
  String unlinkPlaylistConfirm(String name) {
    return 'Unlink \"$name\"? It stays as a local playlist and will no longer sync.';
  }

  @override
  String playlistSyncConfirm(String name, String source) {
    return 'Sync \"$name\" from $source? Local track and order changes will be replaced by the remote playlist. A custom name is kept.';
  }

  @override
  String get playlistUnlinked => 'Playlist unlinked';

  @override
  String playlistAlreadyImported(String name) {
    return 'Already imported as \"$name\". Sync and replace the local track list with the remote playlist?';
  }

  @override
  String get syncInstead => 'Sync';

  @override
  String get playlistSyncNoChanges => 'Already up to date';

  @override
  String get playlistSyncSpotifyLagHint =>
      'Spotify does not publish playlist changes to public links immediately — updates can take hours';

  @override
  String get playlistSyncSpotifyUnstable =>
      'Spotify is still updating this playlist. Try again later — local tracks were left unchanged.';

  @override
  String get playlistSyncSpotifyCooldown =>
      'Spotify sync is limited to once every 12 hours (public links update slowly)';

  @override
  String get playlistSyncSpotifyRateLimitHint =>
      'Spotify public links update slowly. Sync is available at most once every 12 hours.';

  @override
  String playlistSyncResult(
    int added,
    int removed,
    String reorderPart,
    String skipPart,
  ) {
    return '$added added · $removed removed$reorderPart$skipPart';
  }

  @override
  String get playlistSyncReorderPart => ' · order updated';

  @override
  String playlistSyncSkipPart(int count) {
    return ' · $count skipped';
  }

  @override
  String get mixes => 'Mixes';

  @override
  String get mostPlayed => 'Most Played';

  @override
  String get mostPlayedDesc => 'Your most played tracks';

  @override
  String get recentlyPlayed => 'Recently Played';

  @override
  String get recentlyPlayedDesc => 'Tracks you listened to recently';

  @override
  String get forgottenFavorites => 'Forgotten Favorites';

  @override
  String get forgottenFavoritesDesc =>
      'Liked tracks you haven\'t heard in a while';

  @override
  String get yourMixes => 'Your Mixes';

  @override
  String get mixForThisMoment => 'Mix for this moment';

  @override
  String get mixForThisMomentHint =>
      'Describe a vibe — Sonora builds a queue from your library and catalog';

  @override
  String get savePlaylist => 'Save playlist';

  @override
  String momentMixSaved(String playlistName) {
    return 'Saved as \"$playlistName\"';
  }

  @override
  String get mixMoodCalm => 'Calm';

  @override
  String get mixMoodEnergetic => 'Energetic';

  @override
  String get mixMoodFocus => 'Focus';

  @override
  String get mixMoodHappy => 'Happy';

  @override
  String get mixMoodMelancholic => 'Melancholic';

  @override
  String get mixMoodRomantic => 'Romantic';

  @override
  String get mixMoodWorkout => 'Workout';

  @override
  String get mixMoodParty => 'Party';

  @override
  String get mixMoodChill => 'Chill';

  @override
  String get mixEnergyLow => 'Low energy';

  @override
  String get mixEnergyMedium => 'Medium energy';

  @override
  String get mixEnergyHigh => 'High energy';

  @override
  String get artworkStyle => 'Player artwork';

  @override
  String get artworkStyleHint =>
      'Vinyl with a tonearm, a pulse ring, animated bars, or the plain cover';

  @override
  String get artworkStyleVinyl => 'Vinyl';

  @override
  String get artworkStylePulse => 'Pulse';

  @override
  String get artworkStyleBars => 'Bars';

  @override
  String get artworkStylePlain => 'Off';

  @override
  String get brandAccent => 'Accent color';

  @override
  String get brandAccentHint =>
      'Recolors playback, selection, and brand fills. Surfaces stay the same.';

  @override
  String get brandAccentCyan => 'Cyan';

  @override
  String get brandAccentAzure => 'Azure';

  @override
  String get brandAccentIndigo => 'Indigo';

  @override
  String get brandAccentViolet => 'Violet';

  @override
  String get brandAccentFuchsia => 'Fuchsia';

  @override
  String get brandAccentRose => 'Rose';

  @override
  String get brandAccentRed => 'Red';

  @override
  String get brandAccentOrange => 'Orange';

  @override
  String get brandAccentAmber => 'Amber';

  @override
  String get brandAccentLime => 'Lime';

  @override
  String get brandAccentGreen => 'Green';

  @override
  String get brandAccentMint => 'Mint';

  @override
  String get equalizer => 'Equalizer';

  @override
  String get equalizerEnabled => 'Equalizer enabled';

  @override
  String get linuxEqualizerUnavailable => 'Use system equalizer';

  @override
  String get linuxEqualizerHint =>
      'Sonora does not apply in-app EQ on Linux. Use EasyEffects or your PipeWire / PulseAudio equalizer instead.';

  @override
  String get presetCustom => 'Custom';

  @override
  String get presetFlat => 'Flat';

  @override
  String get presetBassBoost => 'Bass Boost';

  @override
  String get presetRock => 'Rock';

  @override
  String get presetPop => 'Pop';

  @override
  String get presetClassical => 'Classical';

  @override
  String get presetVocal => 'Vocal';

  @override
  String get stats => 'Stats';

  @override
  String get listeningTime => 'Listening Time';

  @override
  String get insufficientData => 'Listen to more tracks to unlock your stats!';

  @override
  String get wrappedTitle => 'Sonora Wrapped';

  @override
  String get minutesLabel => 'minutes';

  @override
  String get startWrapped => 'Launch your Wrapped';

  @override
  String get wrappedIntro => 'Your listening on Sonora';

  @override
  String get wrappedReplay => 'Replay your Wrapped';

  @override
  String get wrappedTimeSubtitle => 'You spent a lot of time with music!';

  @override
  String get wrappedTopArtistSubtitle => 'Your number one artist!';

  @override
  String get wrappedTopSongsSubtitle => 'The soundtrack of your days';

  @override
  String get wrappedSummary => 'Your music profile';

  @override
  String wrappedTitleForYear(int year) {
    return 'Sonora Wrapped $year';
  }

  @override
  String wrappedIntroForYear(int year) {
    return 'Your $year on Sonora';
  }

  @override
  String wrappedReplayForYear(int year) {
    return 'Replay your $year Wrapped';
  }

  @override
  String get wrappedRestart => 'Restart';

  @override
  String get wrappedShare => 'Share';

  @override
  String wrappedShareHeader(int year) {
    return 'My $year Sonora Wrapped!';
  }

  @override
  String get wrappedShareHeaderGeneric => 'My music profile on Sonora!';

  @override
  String wrappedShareListeningTime(int minutes) {
    return 'Listening time: $minutes minutes';
  }

  @override
  String wrappedShareTopArtist(String artist) {
    return 'Top Artist: $artist';
  }

  @override
  String wrappedShareTopSong(String song) {
    return 'Top Song: $song';
  }

  @override
  String wrappedShareTopPodcast(String podcast) {
    return 'Top Podcast: $podcast';
  }

  @override
  String get wrappedShareFooter => 'Listened on Sonora Player 🎧';

  @override
  String get plays => 'plays';

  @override
  String get noLikedPodcasts => 'No subscribed podcasts';

  @override
  String get noLikedPodcastsHint =>
      'Subscribe to a podcast from its page to see it here.';

  @override
  String get subscribe => 'Subscribe';

  @override
  String get subscribed => 'Subscribed';

  @override
  String get unsubscribe => 'Unsubscribe';

  @override
  String get saveEpisode => 'Save Episode';

  @override
  String get episodeSaved => 'Saved';

  @override
  String get unsaveEpisode => 'Unsave Episode';

  @override
  String get downloadPodcast => 'Download Podcast';

  @override
  String get topPodcasts => 'Top Podcasts';

  @override
  String get topEpisodes => 'Top Episodes';

  @override
  String get episode => 'Episode';

  @override
  String get goToPodcast => 'Go to Podcast';

  @override
  String get loadMoreEpisodes => 'Load more episodes';

  @override
  String get failedToLoadEpisode => 'Failed to load episode';

  @override
  String get podcastListeningTime => 'Podcast Listening Time';

  @override
  String get sleepEndOfEpisode => 'End of episode';

  @override
  String get showNotes => 'Show notes';

  @override
  String get noShowNotes => 'No show notes available';

  @override
  String get seekBack15 => 'Seek back 15 seconds';

  @override
  String get seekForward30 => 'Seek forward 30 seconds';

  @override
  String get autoplayLabel => 'AUTOPLAY';

  @override
  String get queueEndLabel => 'QUEUE END';

  @override
  String get autoplayActive => 'Autoplay is on';

  @override
  String get nextEpisode => 'Next episode';

  @override
  String get noUpcomingEpisodes => 'No upcoming episodes';

  @override
  String get moreFromPodcast => 'More from this podcast';

  @override
  String get episodeShort => 'EP';

  @override
  String get entityKindAlbum => 'Album';

  @override
  String get entityKindPlaylist => 'Playlist';

  @override
  String get entityKindPodcast => 'Podcast';

  @override
  String get entityKindEpisode => 'Episode';

  @override
  String get entityKindProfile => 'Profile';

  @override
  String get tvStageArtwork => 'Artwork';

  @override
  String get tvExitAppTitle => 'Exit Sonora?';

  @override
  String get tvExitAppMessage => 'Playback will stop if you exit.';

  @override
  String get tvExitAppAction => 'Exit';

  @override
  String get aiDeepSeekStatusTitle => 'Ask Engine (DeepSeek)';

  @override
  String aiDeepSeekStatusProxy(int remaining, int limit) {
    return 'Sonora Cloud ($remaining/$limit credits today)';
  }

  @override
  String get aiDeepSeekStatusByok => 'Personal DeepSeek key (Unlimited)';

  @override
  String get aiDeepSeekStatusUnconfigured =>
      'Proxy URL not configured — add a personal key or proxy URL below';

  @override
  String get aiUseTasteContextTitle => 'Use listening history';

  @override
  String get aiUseTasteContextHint =>
      'Allow Ask to read top artists, playlists, and recent plays for tailored mixes';

  @override
  String get aiDropsEnabledTitle => 'Proactive Pulse Drops';

  @override
  String get aiDropsEnabledHint =>
      'Show music discovery cards based on listening trends';

  @override
  String get aiNotificationsEnabledTitle => 'Ask local notifications';

  @override
  String get aiNotificationsEnabledHint =>
      'Get periodic music highlights even when Sonora is closed (respects quiet hours)';

  @override
  String get aiDeepSeekApiKeyTitle => 'Personal DeepSeek API key (optional)';

  @override
  String get aiDeepSeekApiKeyHint =>
      'Bypass daily credit limit. Stored locally on this device.';

  @override
  String get aiDeepSeekApiKeySave => 'Save key';

  @override
  String get aiDeepSeekApiKeyClear => 'Clear key';

  @override
  String get aiDeepSeekApiKeySaved => 'DeepSeek API key saved';

  @override
  String get aiDeepSeekApiKeyCleared => 'DeepSeek API key cleared';

  @override
  String get aiAskProxyUrlTitle => 'Ask proxy URL (optional)';

  @override
  String get aiAskProxyUrlHint =>
      'Override the default Sonora proxy endpoint (advanced).';

  @override
  String get aiAskProxyUrlSave => 'Save proxy URL';

  @override
  String get aiAskProxyUrlSaved => 'Proxy URL updated';

  @override
  String get askNavLabel => 'Ask';

  @override
  String get askHubTitle => 'Sonora Ask';

  @override
  String get askWelcomeTitle => 'What\'s the vibe today?';

  @override
  String get askHubSubtitle =>
      'Tell me your mood, an artist stuck in your head, or let me dig through your library for mixes, hidden gems, and playlists.';

  @override
  String get askNewChat => 'New chat';

  @override
  String get askHistoryTitle => 'Conversations';

  @override
  String get askHistoryEmpty => 'No conversations yet';

  @override
  String get askDeleteChat => 'Delete chat';

  @override
  String get askClearHistory => 'Clear history';

  @override
  String get askComposerHint =>
      'Ask for a late-night mix, similar artists, or playlist ideas…';

  @override
  String get askSend => 'Send';

  @override
  String get askWebSearchChip => 'Web search';

  @override
  String askQuotaBadge(int remaining, int limit) {
    return '$remaining/$limit left';
  }

  @override
  String get askByokBadge => 'BYOK · Unlimited';

  @override
  String get askDropsHeader => 'Pulse Drops';

  @override
  String get askDropsEmpty =>
      'Spin a few more tracks and I\'ll drop fresh music picks for you right here.';

  @override
  String get askGuidedHeader => 'Quick actions';

  @override
  String get askGuidedMixTitle => 'Mix for this vibe';

  @override
  String get askGuidedMixPrompt =>
      'Put together a 15-track mix that matches my recent listening vibe right now.';

  @override
  String get askGuidedDiscoverTitle => 'Find new artists';

  @override
  String get askGuidedDiscoverPrompt =>
      'Put me onto 5 artists I\'d probably love based on what I\'ve been spinning lately.';

  @override
  String get askGuidedPlaylistTitle => 'Build a playlist';

  @override
  String get askGuidedPlaylistPrompt =>
      'Draft a cool playlist from my taste so I can review it and save it to my library.';

  @override
  String get askGuidedTasteTitle => 'Read my listening vibe';

  @override
  String get askGuidedTastePrompt =>
      'Take a look at my recent plays and top artists and tell me what my listening vibe looks like.';

  @override
  String get askActionPlay => 'Play';

  @override
  String get askActionQueue => 'Add to queue';

  @override
  String get askActionSavePlaylist => 'Save playlist';

  @override
  String get askActionConfirmSave => 'Confirm & save';

  @override
  String get askActionDiscard => 'Discard';

  @override
  String get askActionOpenPlaylist => 'Open playlist';

  @override
  String get askSavedStatus => 'Saved';

  @override
  String get askDiscardedStatus => 'Discarded';

  @override
  String askShowAllTracks(int count) {
    return 'Show all $count tracks';
  }

  @override
  String get askShowLessTracks => 'Show fewer';

  @override
  String get askSectionArtists => 'Artists';

  @override
  String get askSectionAlbums => 'Albums';

  @override
  String get askSectionPlaylists => 'Playlists';

  @override
  String get askSectionTracks => 'Tracks';

  @override
  String get askSectionPodcasts => 'Podcasts';

  @override
  String get askSectionEpisodes => 'Episodes';

  @override
  String get askPlaylistOpCreate => 'New playlist proposal';

  @override
  String get askPlaylistOpAppend => 'Add tracks proposal';

  @override
  String get askPlaylistOpRemove => 'Remove tracks proposal';

  @override
  String get askSaveDialogTitle => 'Save as playlist';

  @override
  String get askPlaylistNameLabel => 'Playlist name';

  @override
  String askTracksCount(int count) {
    return '$count tracks';
  }

  @override
  String get askSourcesLabel => 'Sources';

  @override
  String get askErrorOffline => 'You\'re offline. Reconnect to chat with Ask.';

  @override
  String get askErrorNotConfigured =>
      'Ask is not configured yet. Check Settings → Ask.';

  @override
  String askErrorQuotaExceeded(int limit) {
    return 'Daily limit ($limit credits) reached. Add a personal API key in Settings or come back tomorrow.';
  }

  @override
  String get askErrorFailed =>
      'Couldn\'t get a reply right now — try again in a moment.';

  @override
  String get askOpenSettings => 'Open Ask settings';

  @override
  String get askOpenFromSearch => 'Ask Sonora';

  @override
  String get askThinkingStatus => 'Digging through your library & catalog…';

  @override
  String get askStop => 'Stop';

  @override
  String get askCopyReply => 'Copy reply';

  @override
  String get askCopied => 'Reply copied';

  @override
  String get askRegenerate => 'Regenerate';

  @override
  String get askJumpToLatest => 'Jump to latest';

  @override
  String get askActionRetry => 'Retry';

  @override
  String get askProgressReadingProfile => 'Checking your listening taste…';

  @override
  String get askProgressReadingPlaylist => 'Reading your playlist tracks…';

  @override
  String get askProgressSearchingCatalog => 'Searching catalog & matches…';

  @override
  String get askProgressExploringSimilar =>
      'Exploring related artists & sounds…';

  @override
  String get askProgressBuildingProposal =>
      'Putting your interactive cards together…';

  @override
  String get askProgressFinalizing => 'Wrapping up the reply…';

  @override
  String get askGuidedExpandPlaylistTitle => 'Expand a playlist';

  @override
  String get askGuidedExpandPlaylistPrompt =>
      'Pick one of my local playlists and propose fresh matching tracks to expand it without duplicates.';

  @override
  String get askExpandSheetTitle => 'Expand a playlist';

  @override
  String get askExpandPickPlaylist => 'Playlist';

  @override
  String get askExpandNoPlaylists => 'You don\'t have any local playlists yet.';

  @override
  String get askExpandTargetLabel => 'Target';

  @override
  String get askExpandTargetAdd15 => '+15 tracks';

  @override
  String get askExpandTargetReach30 => 'Reach 30 tracks';

  @override
  String get askExpandTargetReach50 => 'Reach 50 tracks';

  @override
  String get askExpandMoodLabel => 'Optional mood or direction';

  @override
  String get askExpandMoodHint => 'e.g. warmer late-night vibes, more upbeat…';

  @override
  String get askExpandSubmit => 'Propose new tracks';

  @override
  String askExpandPromptAdd(String name, int id, int count) {
    return 'Expand my playlist \"$name\" (id $id) by adding $count fitting new tracks without duplicates, and attach a playlist proposal card.';
  }

  @override
  String askExpandPromptReach(String name, int id, int total) {
    return 'Expand my playlist \"$name\" (id $id) up to $total total tracks without duplicates, and attach a playlist proposal card.';
  }

  @override
  String askExpandPromptMoodSuffix(String mood) {
    return ' Direction: $mood.';
  }

  @override
  String get askMixSheetTitle => 'Build a tailored mix';

  @override
  String get askMixVibeLabel => 'Vibe';

  @override
  String get askMixVibeChill => 'Chill / Late-night';

  @override
  String get askMixVibeFocus => 'Focus';

  @override
  String get askMixVibeEnergetic => 'Energetic';

  @override
  String get askMixVibeWorkout => 'Workout';

  @override
  String get askMixVibeSurprise => 'Surprise me';

  @override
  String get askMixLengthLabel => 'Length';

  @override
  String get askMixSourceLabel => 'Starting point';

  @override
  String get askMixSourceTaste => 'My listening';

  @override
  String get askMixSourceNowPlaying => 'Now playing';

  @override
  String get askMixSourceDiscovery => 'Fresh discoveries';

  @override
  String get askMixSubmit => 'Generate mix';

  @override
  String askTailoredMixPrompt(int count, String vibe, String source) {
    return 'Put together a $count-track mix with a \"$vibe\" vibe starting from \"$source\", and attach the interactive mix card.';
  }

  @override
  String get askFollowUpExpand40 => 'Expand to 40 tracks';

  @override
  String askFollowUpExpand40Prompt(String title) {
    return 'Expand the mix \"$title\" up to 40 tracks while keeping the same vibe, and attach the updated mix card.';
  }

  @override
  String get askFollowUpCalmer => 'Make it calmer';

  @override
  String get askFollowUpCalmerPrompt =>
      'Give me a calmer, warmer version of this mix as an interactive mix card.';

  @override
  String get askFollowUpEnergetic => 'More energetic';

  @override
  String get askFollowUpEnergeticPrompt =>
      'Give me a higher-energy twist on these recommendations with an interactive mix card.';

  @override
  String get askFollowUpAddMore15 => 'Add 15 more';

  @override
  String askFollowUpAddMore15Prompt(String name) {
    return 'Propose 15 more fitting tracks to add to \"$name\" without duplicating the tracks already suggested.';
  }

  @override
  String get askFollowUpMixArtists => 'Mix with these artists';

  @override
  String get askFollowUpMixArtistsPrompt =>
      'Create a 20-track mix blending the artists you just suggested and attach the interactive mix card.';

  @override
  String get askFollowUpBestAlbums => 'Their best albums';

  @override
  String get askFollowUpBestAlbumsPrompt =>
      'Show me the essential albums by the artists you just suggested in interactive album cards.';

  @override
  String get askFollowUpSimilarArtists => 'Similar artists';

  @override
  String get askFollowUpSimilarArtistsPrompt =>
      'Recommend 5 similar artists in interactive artist cards.';

  @override
  String get askFollowUpTurnIntoMix => 'Turn into a mix';

  @override
  String get askFollowUpTurnIntoMixPrompt =>
      'Turn these picks into a 20-track playable mix card with complementary songs.';

  @override
  String get askFollowUpMixThisMood => 'Mix for this mood';

  @override
  String get askFollowUpMixThisMoodPrompt =>
      'Build a 20-track interactive mix matching my listening profile described above.';

  @override
  String get askFollowUpMorePodcasts => 'More like this';

  @override
  String get askFollowUpMorePodcastsPrompt =>
      'Find more podcasts or episodes with a similar theme and present them as interactive cards.';

  @override
  String get askClearHistoryConfirmTitle => 'Clear all conversations?';

  @override
  String get askClearHistoryConfirmBody =>
      'This will permanently remove your Ask chat history on this device.';

  @override
  String get askRemoveTrackFromCard => 'Remove track';

  @override
  String get askContextExpandPlaylist => 'Expand with Ask';

  @override
  String get askContextSimilarArtists => 'Ask Sonora for similar';

  @override
  String askContextSimilarArtistPrompt(String artist) {
    return 'Recommend 5 artists similar to $artist and build a 15-track mix in the same vibe, attaching interactive artist and mix cards.';
  }

  @override
  String get askContextSimilarSongs => 'Ask Sonora for similar';

  @override
  String askContextSimilarSongPrompt(String title, String artist) {
    return 'Build a 15-track mix inspired by \"$title\" by $artist, with tracks that match its mood and style, and attach the interactive mix card.';
  }

  @override
  String askContextSimilarSongPromptNoArtist(String title) {
    return 'Build a 15-track mix inspired by \"$title\" with songs that match its mood and style, and attach the interactive mix card.';
  }

  @override
  String get aaForYouSubtitle => 'For you';

  @override
  String get aaYourMusicSubtitle => 'Your music';

  @override
  String get aaExploreSubtitle => 'Discover new music';

  @override
  String get aaDownloadsSubtitle => 'Offline music';

  @override
  String get aaContinueListening => 'Continue listening';

  @override
  String get aaPulseAndMixes => 'Pulse Drops & Smart Mixes';

  @override
  String get aaMoodsForDrive => 'Moods for your drive';

  @override
  String get aaSavedEpisodes => 'Saved episodes';

  @override
  String get aaSavedEpisodesSubtitle => 'Your bookmarked episodes';

  @override
  String get aaPodcastsAndEpisodes => 'Podcasts & Episodes';

  @override
  String get aaSubscribedPodcasts => 'Subscribed podcasts';

  @override
  String get aaDownloadedAlbums => 'Downloaded albums';

  @override
  String get aaDownloadedPlaylists => 'Downloaded playlists';

  @override
  String get aaDownloadedPodcasts => 'Downloaded podcasts';

  @override
  String get aaDownloadedTracks => 'Downloaded tracks';

  @override
  String get aaSingleTracks => 'Singles';

  @override
  String get aaLocalLibraryMatches => 'In your library';

  @override
  String get aaOfflineExploreTitle => 'You\'re offline';

  @override
  String get aaOfflineExploreSubtitle => 'Open Downloads to play saved music';

  @override
  String get aaLinkedSourceSpotify => 'Spotify';

  @override
  String get aaLinkedSourceYoutube => 'YouTube';

  @override
  String get aaLocalPlaylistSubtitle => 'Local playlist';

  @override
  String get aaLikedPlaylistSubtitle => 'Liked playlist';

  @override
  String get aaPulseDropSubtitle => 'Sonora Pulse Drop';

  @override
  String get aaAskMixSubtitle => 'Sonora Ask Mix';

  @override
  String get aaShuffleOn => 'Shuffle on';

  @override
  String get aaRepeatAll => 'Repeat all';

  @override
  String get aaRepeatOne => 'Repeat one';

  @override
  String get aaLike => 'Like';

  @override
  String get aaUnlike => 'Unlike';

  @override
  String get aaStartRadio => 'Start radio';

  @override
  String get aaRewind10 => 'Rewind 10s';

  @override
  String get aaForward30 => 'Forward 30s';

  @override
  String get aaSaveEpisode => 'Save episode';

  @override
  String get aaUnsaveEpisode => 'Remove saved episode';

  @override
  String aaPlaybackSpeed(String rate) {
    return 'Speed ${rate}x';
  }

  @override
  String get aaErrorOffline => 'No internet connection';

  @override
  String get aaErrorPlaybackFailed => 'Unable to play this track';

  @override
  String get trayPlaying => 'Playing';

  @override
  String get trayPaused => 'Paused';

  @override
  String get trayEpisode => 'Episode';

  @override
  String get trayNothingPlaying => 'Nothing playing';

  @override
  String get trayPlay => 'Play';

  @override
  String get trayPause => 'Pause';

  @override
  String get trayPrevious => 'Previous';

  @override
  String get trayNext => 'Next';

  @override
  String get trayLikeTrack => 'Like track';

  @override
  String get traySaveEpisode => 'Save episode';

  @override
  String get trayRepeat => 'Repeat';

  @override
  String get trayUpNext => 'Up Next';

  @override
  String get traySleepOff => 'Off';

  @override
  String get traySleepEndOfTrack => 'End of track';

  @override
  String traySleepMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get trayVolume => 'Volume';

  @override
  String get trayMute => 'Mute audio';

  @override
  String get trayQuickOpen => 'Go to';

  @override
  String get trayShowWindow => 'Show Sonora';

  @override
  String get trayHideWindow => 'Hide to tray';

  @override
  String get trayQuit => 'Quit Sonora';

  @override
  String get trayResumeLast => 'Resume playback';

  @override
  String get trayShuffleLiked => 'Shuffle liked songs';

  @override
  String get navYtMusic => 'YT Music';

  @override
  String get ytmLibraryTitle => 'YouTube Music';

  @override
  String get ytmSignInTitle => 'Connect your YouTube Music library';

  @override
  String get ytmSignInSubtitle =>
      'Sign in with your Google account to browse your playlists, liked songs, albums, followed artists, and podcasts, and sync changes back to YouTube Music.';

  @override
  String get ytmAll => 'All';

  @override
  String get ytmFilterHint => 'Filter library…';

  @override
  String get ytmSortBy => 'Sort by';

  @override
  String get ytmEmptyTitle => 'Nothing here yet';

  @override
  String get ytmEmptySubtitle =>
      'Items you save or create on YouTube Music will appear here.';

  @override
  String get ytmLoadMore => 'Load more';

  @override
  String get ytmRefresh => 'Refresh';

  @override
  String get ytmNewPlaylist => 'New playlist';

  @override
  String get ytmCreatePlaylistTitle => 'New YouTube Music playlist';

  @override
  String get ytmPlaylistNameLabel => 'Playlist name';

  @override
  String get ytmPlaylistDescriptionLabel => 'Description (optional)';

  @override
  String get ytmPlaylistPrivacyLabel => 'Visibility';

  @override
  String get ytmPrivacyPrivate => 'Private';

  @override
  String get ytmPrivacyUnlisted => 'Unlisted';

  @override
  String get ytmPrivacyPublic => 'Public';

  @override
  String get ytmRenamePlaylist => 'Rename YT Music playlist';

  @override
  String get ytmEditPlaylist => 'Edit YT Music playlist';

  @override
  String get ytmDeletePlaylist => 'Delete YT Music playlist';

  @override
  String get ytmDeletePlaylistConfirm =>
      'Delete this playlist from YouTube Music? This cannot be undone.';

  @override
  String get ytmAddToPlaylist => 'Add to YT Music playlist';

  @override
  String get ytmRemoveFromPlaylist => 'Remove from YT Music playlist';

  @override
  String get ytmRemoveFromHistory => 'Remove from YT Music history';

  @override
  String get ytmSectionTitle => 'YouTube Music';

  @override
  String get ytmLikeSong => 'Like on YT Music';

  @override
  String get ytmRemoveLike => 'Remove like on YT Music';

  @override
  String get ytmSubscribeArtist => 'Subscribe on YT Music';

  @override
  String get ytmUnsubscribeArtist => 'Unsubscribe on YT Music';

  @override
  String get ytmSaveAlbum => 'Save album to YT Music library';

  @override
  String get ytmRemoveAlbum => 'Remove album from YT Music library';

  @override
  String get ytmSavePlaylist => 'Save playlist to YT Music library';

  @override
  String get ytmRemovePlaylist => 'Remove playlist from YT Music library';

  @override
  String get ytmSavePodcast => 'Save podcast to YT Music library';

  @override
  String get ytmRemovePodcast => 'Remove podcast from YT Music library';

  @override
  String get ytmActionFailed => 'Unable to update YouTube Music library';

  @override
  String get ytmSongLiked => 'Liked on YouTube Music';

  @override
  String get ytmSongUnliked => 'Like removed from YouTube Music';

  @override
  String get ytmArtistSubscribed => 'Subscribed on YouTube Music';

  @override
  String get ytmArtistUnsubscribed => 'Unsubscribed from YouTube Music';

  @override
  String get ytmSavedToLibrary => 'Saved to YouTube Music library';

  @override
  String get ytmRemovedFromLibrary => 'Removed from YouTube Music library';

  @override
  String get ytmPlaylistCreated => 'YT Music playlist created';

  @override
  String get ytmPlaylistRenamed => 'YT Music playlist renamed';

  @override
  String get ytmPlaylistUpdated => 'YT Music playlist updated';

  @override
  String get ytmPlaylistDeleted => 'YT Music playlist deleted';

  @override
  String get ytmAddedToPlaylist => 'Added to YT Music playlist';

  @override
  String get ytmRemovedFromPlaylist => 'Removed from YT Music playlist';

  @override
  String get ytmRemovedFromHistory => 'Removed from YT Music history';

  @override
  String get aaYtmLibrarySubtitle => 'Your YouTube Music library';

  @override
  String get aaYtmLikedSongsSubtitle => 'Liked on YouTube Music';

  @override
  String get suggestedSongs => 'Suggested songs';

  @override
  String get suggestedSongsEmpty => 'No suggestions available right now';

  @override
  String get removeFromHistory => 'Remove from history';

  @override
  String get removedFromHistory => 'Removed from history';

  @override
  String removedItemsFromHistory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items removed from history',
      one: '1 item removed from history',
    );
    return '$_temp0';
  }

  @override
  String get undo => 'Undo';

  @override
  String get selectItems => 'Select items';

  @override
  String selectedCount(int count) {
    return '$count selected';
  }

  @override
  String get selectAll => 'Select all';

  @override
  String get deselectAll => 'Deselect all';

  @override
  String historyCountTotal(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total items in history',
      one: '1 item in history',
    );
    return '$_temp0';
  }

  @override
  String historyShowingOf(int shown, int total) {
    return 'Showing $shown of $total';
  }

  @override
  String get loadMore => 'Load more';

  @override
  String get historyToday => 'Today';

  @override
  String get historyYesterday => 'Yesterday';

  @override
  String get historyLast7Days => 'Last 7 days';

  @override
  String get historyThisMonth => 'This month';

  @override
  String get clearHistoryLastHour => 'Last hour';

  @override
  String get clearHistoryLast24Hours => 'Last 24 hours';

  @override
  String get clearHistoryLast7Days => 'Last 7 days';

  @override
  String clearHistoryAll(int count) {
    return 'All history ($count)';
  }

  @override
  String get librarySourceLocal => 'Local';

  @override
  String get profileAndSettings => 'Profile & Settings';

  @override
  String get profileGuestLabel => 'Guest';

  @override
  String get accountGuestHint => 'Sign in to sync your YouTube Music library';

  @override
  String get statsHourlyDistribution => 'Hourly distribution (24h)';

  @override
  String get statsWeeklyDistribution => 'Weekly distribution';

  @override
  String get statsPeriod7Days => 'Last 7 days';

  @override
  String get statsPeriod30Days => 'Last 30 days';

  @override
  String get statsPeriodThisYear => 'This year';

  @override
  String get statsPeriodAllTime => 'All time';

  @override
  String get statsNoDataForPeriod => 'No listening activity in this period';

  @override
  String get statsNoDataForPeriodHint => 'Try selecting a wider period above.';

  @override
  String get statsTotalPlays => 'Plays';

  @override
  String get statsUniqueTracks => 'Tracks';

  @override
  String get statsUniqueArtists => 'Artists';

  @override
  String get statsActiveDays => 'Active days';

  @override
  String get statsActivityDaily => 'Daily activity';

  @override
  String get statsActivityMonthly => 'Monthly activity';

  @override
  String statsHoursMinutes(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String statsInsightYearBadge(int year) {
    return 'Wrapped $year';
  }

  @override
  String get viewSongCredits => 'View song credits';

  @override
  String get songCredits => 'Song credits';

  @override
  String get songCreditsUnavailable => 'No credits available for this track';

  @override
  String get songCreditsLoadFailed => 'Failed to load song credits';

  @override
  String get retryFailedDownloads => 'Retry failed';

  @override
  String get searchDownloadsHint => 'Search downloads...';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get downloadsStorageBreakdown => 'Storage';

  @override
  String get openDownloadFolder => 'Open download folder';

  @override
  String episodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes',
      one: '1 episode',
    );
    return '$_temp0';
  }
}
