// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('it'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Sonora'**
  String get appTitle;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @settingsLabel.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsLabel;

  /// No description provided for @failedToLoadArtist.
  ///
  /// In en, this message translates to:
  /// **'Failed to load artist'**
  String get failedToLoadArtist;

  /// No description provided for @failedToLoadAlbum.
  ///
  /// In en, this message translates to:
  /// **'Failed to load album'**
  String get failedToLoadAlbum;

  /// No description provided for @albums.
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get albums;

  /// No description provided for @singles.
  ///
  /// In en, this message translates to:
  /// **'Singles'**
  String get singles;

  /// No description provided for @videos.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get videos;

  /// No description provided for @similarArtists.
  ///
  /// In en, this message translates to:
  /// **'Similar Artists'**
  String get similarArtists;

  /// No description provided for @topSongs.
  ///
  /// In en, this message translates to:
  /// **'Top Songs'**
  String get topSongs;

  /// No description provided for @featuredOn.
  ///
  /// In en, this message translates to:
  /// **'Featured On'**
  String get featuredOn;

  /// No description provided for @livePerformances.
  ///
  /// In en, this message translates to:
  /// **'Live performances'**
  String get livePerformances;

  /// No description provided for @playlistsByArtist.
  ///
  /// In en, this message translates to:
  /// **'Playlists by {artist}'**
  String playlistsByArtist(String artist);

  /// No description provided for @relatedReleases.
  ///
  /// In en, this message translates to:
  /// **'Related Releases'**
  String get relatedReleases;

  /// No description provided for @popular.
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get popular;

  /// No description provided for @showLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get showLess;

  /// No description provided for @showMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get showMore;

  /// No description provided for @failedToLoadSongs.
  ///
  /// In en, this message translates to:
  /// **'Failed to load songs'**
  String get failedToLoadSongs;

  /// No description provided for @playTopSongs.
  ///
  /// In en, this message translates to:
  /// **'Play Top Songs'**
  String get playTopSongs;

  /// No description provided for @shuffle.
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get shuffle;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @linkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get linkCopied;

  /// No description provided for @deepLinkNeedsConnection.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to open this link'**
  String get deepLinkNeedsConnection;

  /// No description provided for @deepLinkOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open this link'**
  String get deepLinkOpenFailed;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @playingArtist.
  ///
  /// In en, this message translates to:
  /// **'Playing {artistName}…'**
  String playingArtist(String artistName);

  /// No description provided for @failedToPlay.
  ///
  /// In en, this message translates to:
  /// **'Failed to play'**
  String get failedToPlay;

  /// No description provided for @shufflingArtist.
  ///
  /// In en, this message translates to:
  /// **'Shuffling {artistName}…'**
  String shufflingArtist(String artistName);

  /// No description provided for @follow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get follow;

  /// No description provided for @following.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get following;

  /// No description provided for @artistRadio.
  ///
  /// In en, this message translates to:
  /// **'Artist Radio'**
  String get artistRadio;

  /// No description provided for @failedToStartArtistRadio.
  ///
  /// In en, this message translates to:
  /// **'Failed to start artist radio: {error}'**
  String failedToStartArtistRadio(String error);

  /// No description provided for @subscribers.
  ///
  /// In en, this message translates to:
  /// **'subscribers'**
  String get subscribers;

  /// No description provided for @monthlyListeners.
  ///
  /// In en, this message translates to:
  /// **'Monthly listeners'**
  String get monthlyListeners;

  /// No description provided for @totalViews.
  ///
  /// In en, this message translates to:
  /// **'Total views'**
  String get totalViews;

  /// No description provided for @latestRelease.
  ///
  /// In en, this message translates to:
  /// **'Latest release'**
  String get latestRelease;

  /// No description provided for @discography.
  ///
  /// In en, this message translates to:
  /// **'Discography'**
  String get discography;

  /// No description provided for @songCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}}'**
  String songCount(int count);

  /// No description provided for @views.
  ///
  /// In en, this message translates to:
  /// **'views'**
  String get views;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @failedToLoadPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Failed to load playlist'**
  String get failedToLoadPlaylist;

  /// No description provided for @failedToLoadVideos.
  ///
  /// In en, this message translates to:
  /// **'Failed to load videos'**
  String get failedToLoadVideos;

  /// No description provided for @failedToLoadSingles.
  ///
  /// In en, this message translates to:
  /// **'Failed to load singles'**
  String get failedToLoadSingles;

  /// No description provided for @failedToLoadPodcast.
  ///
  /// In en, this message translates to:
  /// **'Failed to load podcast'**
  String get failedToLoadPodcast;

  /// No description provided for @failedToLoadUser.
  ///
  /// In en, this message translates to:
  /// **'Failed to load user profile'**
  String get failedToLoadUser;

  /// No description provided for @videoCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 video} other{{count} videos}}'**
  String videoCount(int count);

  /// No description provided for @albumCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 album} other{{count} albums}}'**
  String albumCount(int count);

  /// No description provided for @playlistCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 playlist} other{{count} playlists}}'**
  String playlistCount(int count);

  /// No description provided for @singleCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 single} other{{count} singles}}'**
  String singleCount(int count);

  /// No description provided for @playAll.
  ///
  /// In en, this message translates to:
  /// **'Play all'**
  String get playAll;

  /// No description provided for @shufflePlay.
  ///
  /// In en, this message translates to:
  /// **'Shuffle play'**
  String get shufflePlay;

  /// No description provided for @addToQueue.
  ///
  /// In en, this message translates to:
  /// **'Add to Queue'**
  String get addToQueue;

  /// No description provided for @addedToQueue.
  ///
  /// In en, this message translates to:
  /// **'Added {count, plural, =1{1 song} other{{count} songs}} to queue'**
  String addedToQueue(int count);

  /// No description provided for @failedToAddToQueue.
  ///
  /// In en, this message translates to:
  /// **'Failed to add to queue'**
  String get failedToAddToQueue;

  /// No description provided for @playingPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Playing {playlistName}…'**
  String playingPlaylist(String playlistName);

  /// No description provided for @failedToPlayPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Failed to play playlist'**
  String get failedToPlayPlaylist;

  /// No description provided for @addedEpisodesToQueue.
  ///
  /// In en, this message translates to:
  /// **'Added {count, plural, =1{1 episode} other{{count} episodes}} to queue'**
  String addedEpisodesToQueue(int count);

  /// No description provided for @noSongsInMix.
  ///
  /// In en, this message translates to:
  /// **'No songs in this mix'**
  String get noSongsInMix;

  /// No description provided for @playingSongsCount.
  ///
  /// In en, this message translates to:
  /// **'Playing {count, plural, =1{1 song} other{{count} songs}}…'**
  String playingSongsCount(int count);

  /// No description provided for @shufflingSongsCount.
  ///
  /// In en, this message translates to:
  /// **'Shuffling {count, plural, =1{1 song} other{{count} songs}}…'**
  String shufflingSongsCount(int count);

  /// No description provided for @shufflingPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Shuffling {playlistName}…'**
  String shufflingPlaylist(String playlistName);

  /// No description provided for @allSongsAlreadyDownloading.
  ///
  /// In en, this message translates to:
  /// **'All songs already downloading'**
  String get allSongsAlreadyDownloading;

  /// No description provided for @alreadyDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Already downloaded'**
  String get alreadyDownloaded;

  /// No description provided for @alreadyDownloadedSongs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} from {playlistName} {count, plural, =1{is} other{are}} already downloaded. Downloading again will overwrite existing files. Continue?'**
  String alreadyDownloadedSongs(int count, String playlistName);

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @continueAction.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueAction;

  /// No description provided for @downloadingSongs.
  ///
  /// In en, this message translates to:
  /// **'Downloading {count, plural, =1{1 song} other{{count} songs}} from {playlistName}…'**
  String downloadingSongs(int count, String playlistName);

  /// No description provided for @likePlaylist.
  ///
  /// In en, this message translates to:
  /// **'Like Playlist'**
  String get likePlaylist;

  /// No description provided for @unlikePlaylist.
  ///
  /// In en, this message translates to:
  /// **'Unlike Playlist'**
  String get unlikePlaylist;

  /// No description provided for @downloadedCount.
  ///
  /// In en, this message translates to:
  /// **'Downloaded {downloaded}/{total}'**
  String downloadedCount(int downloaded, int total);

  /// No description provided for @downloadPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Download Playlist'**
  String get downloadPlaylist;

  /// No description provided for @downloadAlbum.
  ///
  /// In en, this message translates to:
  /// **'Download Album'**
  String get downloadAlbum;

  /// No description provided for @playlistEmpty.
  ///
  /// In en, this message translates to:
  /// **'This playlist is empty'**
  String get playlistEmpty;

  /// No description provided for @library.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get library;

  /// No description provided for @viewList.
  ///
  /// In en, this message translates to:
  /// **'View List'**
  String get viewList;

  /// No description provided for @viewGrid.
  ///
  /// In en, this message translates to:
  /// **'View Grid'**
  String get viewGrid;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @artists.
  ///
  /// In en, this message translates to:
  /// **'Artists'**
  String get artists;

  /// No description provided for @playlists.
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get playlists;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @failedToLoadFavorites.
  ///
  /// In en, this message translates to:
  /// **'Failed to load favorites'**
  String get failedToLoadFavorites;

  /// No description provided for @failedToLoadArtists.
  ///
  /// In en, this message translates to:
  /// **'Failed to load artists'**
  String get failedToLoadArtists;

  /// No description provided for @failedToLoadPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Failed to load playlists'**
  String get failedToLoadPlaylists;

  /// No description provided for @failedToLoadLikedPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Failed to load liked playlists'**
  String get failedToLoadLikedPlaylists;

  /// No description provided for @failedToLoadAlbums.
  ///
  /// In en, this message translates to:
  /// **'Failed to load albums'**
  String get failedToLoadAlbums;

  /// No description provided for @failedToLoadHistory.
  ///
  /// In en, this message translates to:
  /// **'Failed to load history'**
  String get failedToLoadHistory;

  /// No description provided for @noFavoritesYet.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet'**
  String get noFavoritesYet;

  /// No description provided for @noFavoritesHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart icon on any song to add it here.'**
  String get noFavoritesHint;

  /// No description provided for @noFollowedArtists.
  ///
  /// In en, this message translates to:
  /// **'No followed artists'**
  String get noFollowedArtists;

  /// No description provided for @noFollowedArtistsHint.
  ///
  /// In en, this message translates to:
  /// **'Follow artists from their artist page to see them here.'**
  String get noFollowedArtistsHint;

  /// No description provided for @myPlaylists.
  ///
  /// In en, this message translates to:
  /// **'My Playlists'**
  String get myPlaylists;

  /// No description provided for @createPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Create Playlist'**
  String get createPlaylist;

  /// No description provided for @noLocalPlaylistsYet.
  ///
  /// In en, this message translates to:
  /// **'No local playlists yet.'**
  String get noLocalPlaylistsYet;

  /// No description provided for @deletePlaylist.
  ///
  /// In en, this message translates to:
  /// **'Delete playlist'**
  String get deletePlaylist;

  /// No description provided for @deletePlaylistConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"?'**
  String deletePlaylistConfirm(String name);

  /// No description provided for @deleteDownload.
  ///
  /// In en, this message translates to:
  /// **'Delete download'**
  String get deleteDownload;

  /// No description provided for @deleteDownloadConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"?'**
  String deleteDownloadConfirm(String name);

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @likedPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Liked Playlists'**
  String get likedPlaylists;

  /// No description provided for @likePlaylistHint.
  ///
  /// In en, this message translates to:
  /// **'Like a playlist from its page to see it here.'**
  String get likePlaylistHint;

  /// No description provided for @renamePlaylist.
  ///
  /// In en, this message translates to:
  /// **'Rename playlist'**
  String get renamePlaylist;

  /// No description provided for @noLikedAlbums.
  ///
  /// In en, this message translates to:
  /// **'No liked albums'**
  String get noLikedAlbums;

  /// No description provided for @noLikedAlbumsHint.
  ///
  /// In en, this message translates to:
  /// **'Like an album from its page to see it here.'**
  String get noLikedAlbumsHint;

  /// No description provided for @albumInfo.
  ///
  /// In en, this message translates to:
  /// **'{artistName} · {year}'**
  String albumInfo(String artistName, String year);

  /// No description provided for @noListeningHistory.
  ///
  /// In en, this message translates to:
  /// **'No listening history'**
  String get noListeningHistory;

  /// No description provided for @noListeningHistoryHint.
  ///
  /// In en, this message translates to:
  /// **'Your recently played songs will appear here.'**
  String get noListeningHistoryHint;

  /// No description provided for @clearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get clearHistory;

  /// No description provided for @clearHistoryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to clear all listening history?'**
  String get clearHistoryConfirm;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortBy;

  /// No description provided for @recentlyAdded.
  ///
  /// In en, this message translates to:
  /// **'Recently added'**
  String get recentlyAdded;

  /// No description provided for @leastRecentlyAdded.
  ///
  /// In en, this message translates to:
  /// **'Least recently added'**
  String get leastRecentlyAdded;

  /// No description provided for @alphabetical.
  ///
  /// In en, this message translates to:
  /// **'Alphabetical (A - Z)'**
  String get alphabetical;

  /// No description provided for @alphabeticalReverse.
  ///
  /// In en, this message translates to:
  /// **'Alphabetical (Z - A)'**
  String get alphabeticalReverse;

  /// No description provided for @failedToLoadPlaylistEntries.
  ///
  /// In en, this message translates to:
  /// **'Failed to load playlist entries'**
  String get failedToLoadPlaylistEntries;

  /// No description provided for @emptyPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Empty playlist'**
  String get emptyPlaylist;

  /// No description provided for @emptyPlaylistHint.
  ///
  /// In en, this message translates to:
  /// **'Add songs from the context menu to grow your playlist.'**
  String get emptyPlaylistHint;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @playlistNameRequired.
  ///
  /// In en, this message translates to:
  /// **'A playlist name is required'**
  String get playlistNameRequired;

  /// No description provided for @downloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get downloads;

  /// No description provided for @failedToLoadDownloads.
  ///
  /// In en, this message translates to:
  /// **'Failed to load downloads'**
  String get failedToLoadDownloads;

  /// No description provided for @noDownloadsYet.
  ///
  /// In en, this message translates to:
  /// **'No downloads yet'**
  String get noDownloadsYet;

  /// No description provided for @noDownloadsHint.
  ///
  /// In en, this message translates to:
  /// **'Long-press on any song and select Download\nto save it for offline playback.'**
  String get noDownloadsHint;

  /// No description provided for @activeDownloads.
  ///
  /// In en, this message translates to:
  /// **'Active Downloads'**
  String get activeDownloads;

  /// No description provided for @downloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed'**
  String get downloadFailed;

  /// No description provided for @downloadedSongs.
  ///
  /// In en, this message translates to:
  /// **'Downloaded Songs'**
  String get downloadedSongs;

  /// No description provided for @downloadCollections.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get downloadCollections;

  /// No description provided for @downloadGroupFolders.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get downloadGroupFolders;

  /// No description provided for @downloadSingles.
  ///
  /// In en, this message translates to:
  /// **'Singles'**
  String get downloadSingles;

  /// No description provided for @deleteDownloadCollection.
  ///
  /// In en, this message translates to:
  /// **'Delete collection'**
  String get deleteDownloadCollection;

  /// No description provided for @deleteDownloadCollectionConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete all {count} downloaded tracks in \"{name}\"?'**
  String deleteDownloadCollectionConfirm(int count, String name);

  /// No description provided for @selectDownloadCollection.
  ///
  /// In en, this message translates to:
  /// **'Select a collection'**
  String get selectDownloadCollection;

  /// No description provided for @downloadGroupTrackStats.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 track} other{{count} tracks}}'**
  String downloadGroupTrackStats(int count);

  /// No description provided for @unknownSize.
  ///
  /// In en, this message translates to:
  /// **'unknown size'**
  String get unknownSize;

  /// No description provided for @downloadQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get downloadQueued;

  /// No description provided for @cancelDownload.
  ///
  /// In en, this message translates to:
  /// **'Cancel download'**
  String get cancelDownload;

  /// No description provided for @cancelAllDownloads.
  ///
  /// In en, this message translates to:
  /// **'Cancel all'**
  String get cancelAllDownloads;

  /// No description provided for @cancelBatchDownload.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelBatchDownload;

  /// No description provided for @downloadInProgress.
  ///
  /// In en, this message translates to:
  /// **'Download in progress'**
  String get downloadInProgress;

  /// No description provided for @downloadsInProgress.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 download in progress} other{{count} downloads in progress}}'**
  String downloadsInProgress(int count);

  /// No description provided for @downloadingBatchProgress.
  ///
  /// In en, this message translates to:
  /// **'{name} · {done}/{total}'**
  String downloadingBatchProgress(String name, int done, int total);

  /// No description provided for @songsDownloadedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song downloaded} other{{count} songs downloaded}}'**
  String songsDownloadedCount(int count);

  /// No description provided for @songDownloaded.
  ///
  /// In en, this message translates to:
  /// **'{title} downloaded'**
  String songDownloaded(String title);

  /// No description provided for @tapToOpenDownloads.
  ///
  /// In en, this message translates to:
  /// **'Tap to open Downloads'**
  String get tapToOpenDownloads;

  /// No description provided for @downloadErrorWifi.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi required to download'**
  String get downloadErrorWifi;

  /// No description provided for @downloadErrorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network error. Check your connection.'**
  String get downloadErrorNetwork;

  /// No description provided for @downloadErrorStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage error during download'**
  String get downloadErrorStorage;

  /// No description provided for @downloadsStats.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}}'**
  String downloadsStats(int count);

  /// No description provided for @goToSearch.
  ///
  /// In en, this message translates to:
  /// **'Go to Search'**
  String get goToSearch;

  /// No description provided for @sortDownloads.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortDownloads;

  /// No description provided for @sortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get sortNewest;

  /// No description provided for @sortByTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get sortByTitle;

  /// No description provided for @sortByYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get sortByYear;

  /// No description provided for @sortBySize.
  ///
  /// In en, this message translates to:
  /// **'Largest first'**
  String get sortBySize;

  /// No description provided for @downloadTimeLeft.
  ///
  /// In en, this message translates to:
  /// **'{time} left'**
  String downloadTimeLeft(String time);

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search songs, artists, albums...'**
  String get searchHint;

  /// No description provided for @askSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Describe the music you want…'**
  String get askSearchHint;

  /// No description provided for @askChip.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get askChip;

  /// No description provided for @askInterpretedAs.
  ///
  /// In en, this message translates to:
  /// **'Interpreted as'**
  String get askInterpretedAs;

  /// No description provided for @askPlayResults.
  ///
  /// In en, this message translates to:
  /// **'Play results'**
  String get askPlayResults;

  /// No description provided for @askModelRequired.
  ///
  /// In en, this message translates to:
  /// **'Download the Ask model in Settings → Ask first'**
  String get askModelRequired;

  /// No description provided for @searchForMusic.
  ///
  /// In en, this message translates to:
  /// **'Search for music'**
  String get searchForMusic;

  /// No description provided for @searchForMusicHint.
  ///
  /// In en, this message translates to:
  /// **'Find your favorite songs, artists, and albums'**
  String get searchForMusicHint;

  /// No description provided for @recentSearches.
  ///
  /// In en, this message translates to:
  /// **'Recent Searches'**
  String get recentSearches;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @songs.
  ///
  /// In en, this message translates to:
  /// **'Songs'**
  String get songs;

  /// No description provided for @searchArtists.
  ///
  /// In en, this message translates to:
  /// **'Artists'**
  String get searchArtists;

  /// No description provided for @searchAlbums.
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get searchAlbums;

  /// No description provided for @searchPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get searchPlaylists;

  /// No description provided for @searchCommunityPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Community playlists'**
  String get searchCommunityPlaylists;

  /// No description provided for @searchFeaturedPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Featured playlists'**
  String get searchFeaturedPlaylists;

  /// No description provided for @searchPodcasts.
  ///
  /// In en, this message translates to:
  /// **'Podcasts'**
  String get searchPodcasts;

  /// No description provided for @searchEpisodes.
  ///
  /// In en, this message translates to:
  /// **'Episodes'**
  String get searchEpisodes;

  /// No description provided for @searchProfiles.
  ///
  /// In en, this message translates to:
  /// **'Profiles'**
  String get searchProfiles;

  /// No description provided for @podcasts.
  ///
  /// In en, this message translates to:
  /// **'Podcasts'**
  String get podcasts;

  /// No description provided for @episodes.
  ///
  /// In en, this message translates to:
  /// **'Episodes'**
  String get episodes;

  /// No description provided for @profiles.
  ///
  /// In en, this message translates to:
  /// **'Profiles'**
  String get profiles;

  /// No description provided for @searchFailed.
  ///
  /// In en, this message translates to:
  /// **'Search failed'**
  String get searchFailed;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get noResults;

  /// No description provided for @noResultsHint.
  ///
  /// In en, this message translates to:
  /// **'Try a different search term'**
  String get noResultsHint;

  /// No description provided for @topResult.
  ///
  /// In en, this message translates to:
  /// **'Top Result'**
  String get topResult;

  /// No description provided for @searchQuickMatches.
  ///
  /// In en, this message translates to:
  /// **'Quick matches'**
  String get searchQuickMatches;

  /// No description provided for @searchSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get searchSuggestions;

  /// No description provided for @yourLibrary.
  ///
  /// In en, this message translates to:
  /// **'Your library'**
  String get yourLibrary;

  /// No description provided for @featuredTrack.
  ///
  /// In en, this message translates to:
  /// **'Featured Track'**
  String get featuredTrack;

  /// No description provided for @featuredArtist.
  ///
  /// In en, this message translates to:
  /// **'Featured Artist'**
  String get featuredArtist;

  /// No description provided for @settingsGroupAccountApp.
  ///
  /// In en, this message translates to:
  /// **'Account & app'**
  String get settingsGroupAccountApp;

  /// No description provided for @settingsGroupListening.
  ///
  /// In en, this message translates to:
  /// **'Listening & offline'**
  String get settingsGroupListening;

  /// No description provided for @settingsGroupData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get settingsGroupData;

  /// No description provided for @androidOnly.
  ///
  /// In en, this message translates to:
  /// **'Android only'**
  String get androidOnly;

  /// No description provided for @settingsAppearanceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Theme, AMOLED, colors and vinyl style'**
  String get settingsAppearanceSubtitle;

  /// No description provided for @settingsPlaybackSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Crossfade, Up Next, country and language'**
  String get settingsPlaybackSubtitle;

  /// No description provided for @settingsDownloadsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Folder, Wi-Fi and disk space'**
  String get settingsDownloadsSubtitle;

  /// No description provided for @settingsBackgroundSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Battery optimization for background playback'**
  String get settingsBackgroundSubtitle;

  /// No description provided for @settingsPrivacySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Listening and search history'**
  String get settingsPrivacySubtitle;

  /// No description provided for @settingsBackupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Export, import and local synchronization'**
  String get settingsBackupSubtitle;

  /// No description provided for @settingsAboutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Version, licenses, updates and donations'**
  String get settingsAboutSubtitle;

  /// No description provided for @aiSettings.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get aiSettings;

  /// No description provided for @aiSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Engine for Search, Mix, curiosities, and lyrics translation'**
  String get aiSettingsSubtitle;

  /// No description provided for @aiAskModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Engine'**
  String get aiAskModeTitle;

  /// No description provided for @aiAskModeOnDevice.
  ///
  /// In en, this message translates to:
  /// **'On-device'**
  String get aiAskModeOnDevice;

  /// No description provided for @aiAskModeCloud.
  ///
  /// In en, this message translates to:
  /// **'Cloud (Gemini)'**
  String get aiAskModeCloud;

  /// No description provided for @aiAskModeAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get aiAskModeAuto;

  /// No description provided for @aiAskModeHint.
  ///
  /// In en, this message translates to:
  /// **'Auto uses Gemini when a key is set and you are online; otherwise the on-device model.'**
  String get aiAskModeHint;

  /// No description provided for @aiGeminiApiKeyTitle.
  ///
  /// In en, this message translates to:
  /// **'Gemini API key'**
  String get aiGeminiApiKeyTitle;

  /// No description provided for @aiGeminiApiKeyHint.
  ///
  /// In en, this message translates to:
  /// **'From Google AI Studio. Stored only on this device; prompts go to Google.'**
  String get aiGeminiApiKeyHint;

  /// No description provided for @aiGeminiApiKeySave.
  ///
  /// In en, this message translates to:
  /// **'Save key'**
  String get aiGeminiApiKeySave;

  /// No description provided for @aiGeminiApiKeyClear.
  ///
  /// In en, this message translates to:
  /// **'Clear key'**
  String get aiGeminiApiKeyClear;

  /// No description provided for @aiGeminiApiKeySaved.
  ///
  /// In en, this message translates to:
  /// **'API key saved'**
  String get aiGeminiApiKeySaved;

  /// No description provided for @aiGeminiApiKeyCleared.
  ///
  /// In en, this message translates to:
  /// **'API key cleared'**
  String get aiGeminiApiKeyCleared;

  /// No description provided for @aiGeminiApiKeyMissing.
  ///
  /// In en, this message translates to:
  /// **'Add a Gemini API key for Cloud Ask'**
  String get aiGeminiApiKeyMissing;

  /// No description provided for @aiAskModelTitle.
  ///
  /// In en, this message translates to:
  /// **'On-device model (Qwen3 0.6B)'**
  String get aiAskModelTitle;

  /// No description provided for @aiAskModelHint.
  ///
  /// In en, this message translates to:
  /// **'Optional pack (~{sizeMb} MB) for On-device and Auto when offline.'**
  String aiAskModelHint(int sizeMb);

  /// No description provided for @aiAskModelDownload.
  ///
  /// In en, this message translates to:
  /// **'Download model'**
  String get aiAskModelDownload;

  /// No description provided for @aiAskModelDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading… {percent}%'**
  String aiAskModelDownloading(int percent);

  /// No description provided for @aiAskModelReady.
  ///
  /// In en, this message translates to:
  /// **'Model ready'**
  String get aiAskModelReady;

  /// No description provided for @aiAskModelRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove model'**
  String get aiAskModelRemove;

  /// No description provided for @aiAskModelFailed.
  ///
  /// In en, this message translates to:
  /// **'Model download failed'**
  String get aiAskModelFailed;

  /// No description provided for @wrappedInsightAiBadge.
  ///
  /// In en, this message translates to:
  /// **'Crafted with Ask'**
  String get wrappedInsightAiBadge;

  /// No description provided for @wrappedPreparingTitle.
  ///
  /// In en, this message translates to:
  /// **'Preparing your Wrapped'**
  String get wrappedPreparingTitle;

  /// No description provided for @wrappedPreparingBody.
  ///
  /// In en, this message translates to:
  /// **'Ask is crafting your listening story. This can take a moment.'**
  String get wrappedPreparingBody;

  /// No description provided for @wrappedPreparingSkip.
  ///
  /// In en, this message translates to:
  /// **'Start anyway'**
  String get wrappedPreparingSkip;

  /// No description provided for @statsInsightTitle.
  ///
  /// In en, this message translates to:
  /// **'Listening insight'**
  String get statsInsightTitle;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @amoledDarkMode.
  ///
  /// In en, this message translates to:
  /// **'AMOLED dark mode'**
  String get amoledDarkMode;

  /// No description provided for @amoledDarkModeHint.
  ///
  /// In en, this message translates to:
  /// **'Use true black background'**
  String get amoledDarkModeHint;

  /// No description provided for @content.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get content;

  /// No description provided for @countryGl.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get countryGl;

  /// No description provided for @languageHl.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageHl;

  /// No description provided for @playback.
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get playback;

  /// No description provided for @crossfade.
  ///
  /// In en, this message translates to:
  /// **'Crossfade'**
  String get crossfade;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @restoreQueueOnStartup.
  ///
  /// In en, this message translates to:
  /// **'Restore queue on startup'**
  String get restoreQueueOnStartup;

  /// No description provided for @autoPlayUpNext.
  ///
  /// In en, this message translates to:
  /// **'Auto-play Up Next'**
  String get autoPlayUpNext;

  /// No description provided for @autoPlayUpNextHint.
  ///
  /// In en, this message translates to:
  /// **'Automatically play related content when queue ends'**
  String get autoPlayUpNextHint;

  /// No description provided for @streamAudioQuality.
  ///
  /// In en, this message translates to:
  /// **'Streaming audio quality'**
  String get streamAudioQuality;

  /// No description provided for @mediaCacheSize.
  ///
  /// In en, this message translates to:
  /// **'Media cache size'**
  String get mediaCacheSize;

  /// No description provided for @mediaCacheSizeHint.
  ///
  /// In en, this message translates to:
  /// **'Temporary cache for playback lookahead. Library downloads are not affected.'**
  String get mediaCacheSizeHint;

  /// No description provided for @downloadQuality.
  ///
  /// In en, this message translates to:
  /// **'Download quality'**
  String get downloadQuality;

  /// No description provided for @qualityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get qualityHigh;

  /// No description provided for @qualityMid.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get qualityMid;

  /// No description provided for @qualityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get qualityLow;

  /// No description provided for @downloadsSettings.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get downloadsSettings;

  /// No description provided for @downloadFolder.
  ///
  /// In en, this message translates to:
  /// **'Download folder'**
  String get downloadFolder;

  /// No description provided for @defaultLocation.
  ///
  /// In en, this message translates to:
  /// **'Default location'**
  String get defaultLocation;

  /// No description provided for @downloadOnlyOnWifi.
  ///
  /// In en, this message translates to:
  /// **'Download only on Wi-Fi'**
  String get downloadOnlyOnWifi;

  /// No description provided for @backgroundPlayback.
  ///
  /// In en, this message translates to:
  /// **'Background Playback'**
  String get backgroundPlayback;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @settingsAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with YouTube for personalized feeds'**
  String get settingsAccountSubtitle;

  /// No description provided for @accountSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get accountSignedIn;

  /// No description provided for @accountGuest.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get accountGuest;

  /// No description provided for @accountSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in with YouTube'**
  String get accountSignIn;

  /// No description provided for @accountSignInHint.
  ///
  /// In en, this message translates to:
  /// **'Unlock your library feed and age-gated tracks'**
  String get accountSignInHint;

  /// No description provided for @accountSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get accountSignOut;

  /// No description provided for @accountSignOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove the saved YouTube sign-in from this device?'**
  String get accountSignOutConfirm;

  /// No description provided for @accountLinkDevice.
  ///
  /// In en, this message translates to:
  /// **'Link a device'**
  String get accountLinkDevice;

  /// No description provided for @accountLinkDeviceHint.
  ///
  /// In en, this message translates to:
  /// **'Scan a QR code shown on TV or Linux to send your sign-in'**
  String get accountLinkDeviceHint;

  /// No description provided for @accountSignInUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Sign-in isn’t available on this device'**
  String get accountSignInUnavailable;

  /// No description provided for @accountSignInFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t finish signing in. Please try again.'**
  String get accountSignInFailed;

  /// No description provided for @accountLoginDesktopStarting.
  ///
  /// In en, this message translates to:
  /// **'Opening the YouTube sign-in window…'**
  String get accountLoginDesktopStarting;

  /// No description provided for @accountLoginDesktopHint.
  ///
  /// In en, this message translates to:
  /// **'Finish signing in inside the YouTube window that just opened. It closes by itself when the session is ready.'**
  String get accountLoginDesktopHint;

  /// No description provided for @accountLoginDesktopFinishing.
  ///
  /// In en, this message translates to:
  /// **'Signed in, syncing your library…'**
  String get accountLoginDesktopFinishing;

  /// No description provided for @accountLoginDesktopFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t finish the Google sign-in. Try again, or link this device from your phone.'**
  String get accountLoginDesktopFailed;

  /// No description provided for @accountLoginUseQr.
  ///
  /// In en, this message translates to:
  /// **'Link with my phone'**
  String get accountLoginUseQr;

  /// No description provided for @accountLoginMethodWebview.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google'**
  String get accountLoginMethodWebview;

  /// No description provided for @accountLoginMethodWebviewHint.
  ///
  /// In en, this message translates to:
  /// **'Open a YouTube sign-in window on this computer'**
  String get accountLoginMethodWebviewHint;

  /// No description provided for @accountLoginMethodQrHint.
  ///
  /// In en, this message translates to:
  /// **'Scan a QR code from a signed-in Android phone on the same Wi-Fi'**
  String get accountLoginMethodQrHint;

  /// No description provided for @deviceLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Link devices'**
  String get deviceLinkTitle;

  /// No description provided for @deviceLinkIntro.
  ///
  /// In en, this message translates to:
  /// **'Scan the QR code shown in Sonora on your TV or computer. This phone must already be signed in.'**
  String get deviceLinkIntro;

  /// No description provided for @deviceLinkOpenCamera.
  ///
  /// In en, this message translates to:
  /// **'Open camera'**
  String get deviceLinkOpenCamera;

  /// No description provided for @deviceLinkScanHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the device’s QR code'**
  String get deviceLinkScanHint;

  /// No description provided for @deviceLinkSasHint.
  ///
  /// In en, this message translates to:
  /// **'This code must match the other device. If it doesn’t, tap Cancel.'**
  String get deviceLinkSasHint;

  /// No description provided for @deviceLinkSend.
  ///
  /// In en, this message translates to:
  /// **'Send sign-in'**
  String get deviceLinkSend;

  /// No description provided for @deviceLinkSending.
  ///
  /// In en, this message translates to:
  /// **'Sending sign-in…'**
  String get deviceLinkSending;

  /// No description provided for @deviceLinkDone.
  ///
  /// In en, this message translates to:
  /// **'Sent — finish on the other device'**
  String get deviceLinkDone;

  /// No description provided for @deviceLinkNeedLogin.
  ///
  /// In en, this message translates to:
  /// **'Sign in on this phone first, then scan the QR code.'**
  String get deviceLinkNeedLogin;

  /// No description provided for @deviceLinkQrTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan with the Sonora app'**
  String get deviceLinkQrTitle;

  /// No description provided for @deviceLinkQrHint.
  ///
  /// In en, this message translates to:
  /// **'On your phone, open Sonora → Settings → Account → Link a device, then scan this code. Both devices must be on the same Wi-Fi.'**
  String get deviceLinkQrHint;

  /// No description provided for @deviceLinkQrWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the phone…'**
  String get deviceLinkQrWaiting;

  /// No description provided for @deviceLinkQrSasHint.
  ///
  /// In en, this message translates to:
  /// **'Your phone will show this same code. Send only if they match.'**
  String get deviceLinkQrSasHint;

  /// No description provided for @deviceLinkErrorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t reach this device. Check Wi-Fi and try again.'**
  String get deviceLinkErrorNetwork;

  /// No description provided for @deviceLinkErrorTimeout.
  ///
  /// In en, this message translates to:
  /// **'Timed out. Generate a new QR code and scan again.'**
  String get deviceLinkErrorTimeout;

  /// No description provided for @deviceLinkErrorPayload.
  ///
  /// In en, this message translates to:
  /// **'That QR code isn’t valid. Generate a new one and scan again.'**
  String get deviceLinkErrorPayload;

  /// No description provided for @deviceLinkErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get deviceLinkErrorGeneric;

  /// No description provided for @deviceLinkNoLanIp.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t find a Wi-Fi address. Connect to a network and try again.'**
  String get deviceLinkNoLanIp;

  /// No description provided for @deviceLinkRegenerate.
  ///
  /// In en, this message translates to:
  /// **'New QR code'**
  String get deviceLinkRegenerate;

  /// No description provided for @trackListeningHistory.
  ///
  /// In en, this message translates to:
  /// **'Track listening history'**
  String get trackListeningHistory;

  /// No description provided for @clearSearchHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear search history'**
  String get clearSearchHistory;

  /// No description provided for @clearListeningHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear listening history'**
  String get clearListeningHistory;

  /// No description provided for @clearSearchHistoryConfirm.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone.'**
  String get clearSearchHistoryConfirm;

  /// No description provided for @searchHistoryCleared.
  ///
  /// In en, this message translates to:
  /// **'Search history cleared'**
  String get searchHistoryCleared;

  /// No description provided for @listeningHistoryCleared.
  ///
  /// In en, this message translates to:
  /// **'Listening history cleared'**
  String get listeningHistoryCleared;

  /// No description provided for @backupRestore.
  ///
  /// In en, this message translates to:
  /// **'Backup & Restore'**
  String get backupRestore;

  /// No description provided for @exportData.
  ///
  /// In en, this message translates to:
  /// **'Export data'**
  String get exportData;

  /// No description provided for @exportDataHint.
  ///
  /// In en, this message translates to:
  /// **'Save playlists, likes, and settings'**
  String get exportDataHint;

  /// No description provided for @importData.
  ///
  /// In en, this message translates to:
  /// **'Import data'**
  String get importData;

  /// No description provided for @importDataHint.
  ///
  /// In en, this message translates to:
  /// **'Restore from a backup file'**
  String get importDataHint;

  /// No description provided for @backupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved to {path}'**
  String backupSaved(String path);

  /// No description provided for @backupExportedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Backup exported successfully'**
  String get backupExportedSuccessfully;

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed'**
  String get exportFailed;

  /// No description provided for @importBackup.
  ///
  /// In en, this message translates to:
  /// **'Import backup'**
  String get importBackup;

  /// No description provided for @importBackupConfirm.
  ///
  /// In en, this message translates to:
  /// **'This will add backed-up songs, artists, and playlists to your existing library. No data will be overwritten.'**
  String get importBackupConfirm;

  /// No description provided for @import.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get import;

  /// No description provided for @backupImportedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Backup imported successfully'**
  String get backupImportedSuccessfully;

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed'**
  String get importFailed;

  /// No description provided for @networkPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Network permission denied. Please check app permissions.'**
  String get networkPermissionDenied;

  /// No description provided for @localSync.
  ///
  /// In en, this message translates to:
  /// **'Local Synchronization (Wi-Fi)'**
  String get localSync;

  /// No description provided for @localSyncEnabled.
  ///
  /// In en, this message translates to:
  /// **'Local Visibility'**
  String get localSyncEnabled;

  /// No description provided for @localSyncEnabledHint.
  ///
  /// In en, this message translates to:
  /// **'Allow other Sonora devices on the local Wi-Fi to sync library data. Settings remain local.'**
  String get localSyncEnabledHint;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync Library'**
  String get syncNow;

  /// No description provided for @syncNowHint.
  ///
  /// In en, this message translates to:
  /// **'Find other Sonora devices on the Wi-Fi to merge library data (likes, playlists, history). Settings are not synced.'**
  String get syncNowHint;

  /// No description provided for @searchingDevices.
  ///
  /// In en, this message translates to:
  /// **'Searching for devices…'**
  String get searchingDevices;

  /// No description provided for @noDevicesFound.
  ///
  /// In en, this message translates to:
  /// **'No Sonora devices found on local network'**
  String get noDevicesFound;

  /// No description provided for @pairingRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Pairing Required'**
  String get pairingRequiredTitle;

  /// No description provided for @pairingRequiredDesc.
  ///
  /// In en, this message translates to:
  /// **'Enter the 4-digit PIN shown on the other device to authorize pairing.'**
  String get pairingRequiredDesc;

  /// No description provided for @incorrectPinError.
  ///
  /// In en, this message translates to:
  /// **'Incorrect pairing PIN. Please try again.'**
  String get incorrectPinError;

  /// No description provided for @devicePairingTitle.
  ///
  /// In en, this message translates to:
  /// **'Device Pairing'**
  String get devicePairingTitle;

  /// No description provided for @devicePairingDesc.
  ///
  /// In en, this message translates to:
  /// **'The device \"{name}\" wants to pair. Type this PIN on the other device to authorize:'**
  String devicePairingDesc(String name);

  /// No description provided for @resetPairedDevices.
  ///
  /// In en, this message translates to:
  /// **'Reset paired devices'**
  String get resetPairedDevices;

  /// No description provided for @resetPairedDevicesSuccess.
  ///
  /// In en, this message translates to:
  /// **'Associations successfully reset'**
  String get resetPairedDevicesSuccess;

  /// No description provided for @resetPairedDevicesDesc.
  ///
  /// In en, this message translates to:
  /// **'Remove pairing association with all devices'**
  String get resetPairedDevicesDesc;

  /// No description provided for @pairingRemovedError.
  ///
  /// In en, this message translates to:
  /// **'The remote device has removed the pairing. Please pair the devices again.'**
  String get pairingRemovedError;

  /// No description provided for @paired.
  ///
  /// In en, this message translates to:
  /// **'Paired'**
  String get paired;

  /// No description provided for @pairedDevicesSection.
  ///
  /// In en, this message translates to:
  /// **'My Devices'**
  String get pairedDevicesSection;

  /// No description provided for @otherDevicesSection.
  ///
  /// In en, this message translates to:
  /// **'Discovered Devices'**
  String get otherDevicesSection;

  /// No description provided for @online.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get online;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offline;

  /// No description provided for @resetPairedDevicesConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Paired Devices'**
  String get resetPairedDevicesConfirmTitle;

  /// No description provided for @resetPairedDevicesConfirmMsg.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to remove the pairing association with all devices? Future syncs will require pairing again.'**
  String get resetPairedDevicesConfirmMsg;

  /// No description provided for @pairingSuccess.
  ///
  /// In en, this message translates to:
  /// **'Device paired successfully!'**
  String get pairingSuccess;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @syncStageExporting.
  ///
  /// In en, this message translates to:
  /// **'Exporting local library...'**
  String get syncStageExporting;

  /// No description provided for @syncStageExchanging.
  ///
  /// In en, this message translates to:
  /// **'Exchanging data with remote device...'**
  String get syncStageExchanging;

  /// No description provided for @syncStageMerging.
  ///
  /// In en, this message translates to:
  /// **'Merging remote library...'**
  String get syncStageMerging;

  /// No description provided for @syncStageFinalizing.
  ///
  /// In en, this message translates to:
  /// **'Finalizing...'**
  String get syncStageFinalizing;

  /// No description provided for @syncSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync Summary'**
  String get syncSummaryTitle;

  /// No description provided for @syncSummarySuccess.
  ///
  /// In en, this message translates to:
  /// **'Library synchronized successfully!'**
  String get syncSummarySuccess;

  /// No description provided for @syncSummaryAddedSongs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 favorite song added} other{{count} favorite songs added}}'**
  String syncSummaryAddedSongs(num count);

  /// No description provided for @syncSummaryAddedPlaylists.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 playlist added} other{{count} playlists added}}'**
  String syncSummaryAddedPlaylists(num count);

  /// No description provided for @syncSummaryAddedAlbums.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 album added} other{{count} albums added}}'**
  String syncSummaryAddedAlbums(num count);

  /// No description provided for @syncSummaryAddedArtists.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 artist added} other{{count} artists added}}'**
  String syncSummaryAddedArtists(num count);

  /// No description provided for @syncSummaryAddedHistory.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 listening history item added} other{{count} listening history items added}}'**
  String syncSummaryAddedHistory(num count);

  /// No description provided for @syncSummaryNoChanges.
  ///
  /// In en, this message translates to:
  /// **'Your library is already up to date!'**
  String get syncSummaryNoChanges;

  /// No description provided for @localSyncAutoEnabled.
  ///
  /// In en, this message translates to:
  /// **'Automatic Sync'**
  String get localSyncAutoEnabled;

  /// No description provided for @localSyncAutoEnabledHint.
  ///
  /// In en, this message translates to:
  /// **'Sync occurs at app startup, whenever connected to a Wi-Fi network, and every 30 minutes in the background.'**
  String get localSyncAutoEnabledHint;

  /// No description provided for @playlistConflictStrategy.
  ///
  /// In en, this message translates to:
  /// **'Playlist Conflict Strategy'**
  String get playlistConflictStrategy;

  /// No description provided for @playlistConflictStrategyHint.
  ///
  /// In en, this message translates to:
  /// **'Choose how to handle conflicting duplicate playlist names'**
  String get playlistConflictStrategyHint;

  /// No description provided for @conflictStrategyMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge tracks'**
  String get conflictStrategyMerge;

  /// No description provided for @conflictStrategyKeepBoth.
  ///
  /// In en, this message translates to:
  /// **'Keep both (Rename)'**
  String get conflictStrategyKeepBoth;

  /// No description provided for @conflictStrategyOverwrite.
  ///
  /// In en, this message translates to:
  /// **'Overwrite local playlist'**
  String get conflictStrategyOverwrite;

  /// No description provided for @notificationSyncTitle.
  ///
  /// In en, this message translates to:
  /// **'Sonora Sync Complete'**
  String get notificationSyncTitle;

  /// No description provided for @notificationSyncBody.
  ///
  /// In en, this message translates to:
  /// **'Added {count, plural, =1{1 new item} other{{count} new items}} to your library'**
  String notificationSyncBody(num count);

  /// No description provided for @syncSuccess.
  ///
  /// In en, this message translates to:
  /// **'Library synchronized successfully!'**
  String get syncSuccess;

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'Synchronization failed: {error}'**
  String syncFailed(String error);

  /// No description provided for @syncingData.
  ///
  /// In en, this message translates to:
  /// **'Syncing library...'**
  String get syncingData;

  /// No description provided for @devicesFound.
  ///
  /// In en, this message translates to:
  /// **'Devices found:'**
  String get devicesFound;

  /// No description provided for @syncRejected.
  ///
  /// In en, this message translates to:
  /// **'The synchronization request was rejected by the remote device.'**
  String get syncRejected;

  /// No description provided for @connectionError.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to the remote device. Verify both devices are on the same Wi-Fi.'**
  String get connectionError;

  /// No description provided for @updates.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get updates;

  /// No description provided for @checkOnStartup.
  ///
  /// In en, this message translates to:
  /// **'Check on startup'**
  String get checkOnStartup;

  /// No description provided for @checkOnStartupHint.
  ///
  /// In en, this message translates to:
  /// **'Auto-check for updates (max once per 24h)'**
  String get checkOnStartupHint;

  /// No description provided for @checkNow.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get checkNow;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Update Available'**
  String get updateAvailable;

  /// No description provided for @upToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to Date'**
  String get upToDate;

  /// No description provided for @currentVersion.
  ///
  /// In en, this message translates to:
  /// **'Current version: {version}'**
  String currentVersion(String version);

  /// No description provided for @latestVersion.
  ///
  /// In en, this message translates to:
  /// **'Latest version: {version}'**
  String latestVersion(String version);

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @downloadUpdate.
  ///
  /// In en, this message translates to:
  /// **'Download Update'**
  String get downloadUpdate;

  /// No description provided for @updateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Update check failed: {error}'**
  String updateCheckFailed(String error);

  /// No description provided for @checkingForUpdates.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates…'**
  String get checkingForUpdates;

  /// No description provided for @downloadingUpdate.
  ///
  /// In en, this message translates to:
  /// **'Downloading update…'**
  String get downloadingUpdate;

  /// No description provided for @verifyingUpdate.
  ///
  /// In en, this message translates to:
  /// **'Verifying update…'**
  String get verifyingUpdate;

  /// No description provided for @installingUpdate.
  ///
  /// In en, this message translates to:
  /// **'Installing update…'**
  String get installingUpdate;

  /// No description provided for @installingUpdateAuthHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your administrator password if prompted.'**
  String get installingUpdateAuthHint;

  /// No description provided for @restartingApp.
  ///
  /// In en, this message translates to:
  /// **'Restarting Sonora…'**
  String get restartingApp;

  /// No description provided for @downloadComplete.
  ///
  /// In en, this message translates to:
  /// **'Download complete'**
  String get downloadComplete;

  /// No description provided for @installUpdate.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get installUpdate;

  /// No description provided for @updateChecksumFailed.
  ///
  /// In en, this message translates to:
  /// **'The downloaded update file could not be verified. Please try again.'**
  String get updateChecksumFailed;

  /// No description provided for @updateNoAuthAgent.
  ///
  /// In en, this message translates to:
  /// **'No system authentication dialog is available. Download the update manually from GitHub.'**
  String get updateNoAuthAgent;

  /// No description provided for @updateInstallFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not install the update package. You can retry or download it manually from GitHub.'**
  String get updateInstallFailed;

  /// No description provided for @openGitHubReleases.
  ///
  /// In en, this message translates to:
  /// **'Open GitHub Releases'**
  String get openGitHubReleases;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @unknownError.
  ///
  /// In en, this message translates to:
  /// **'Unknown error'**
  String get unknownError;

  /// No description provided for @support.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get support;

  /// No description provided for @donate.
  ///
  /// In en, this message translates to:
  /// **'Donate'**
  String get donate;

  /// No description provided for @donateHint.
  ///
  /// In en, this message translates to:
  /// **'Support the development with a donation'**
  String get donateHint;

  /// No description provided for @supportSonoraTitle.
  ///
  /// In en, this message translates to:
  /// **'Support Sonora'**
  String get supportSonoraTitle;

  /// No description provided for @supportSonoraBody.
  ///
  /// In en, this message translates to:
  /// **'Sonora is free and open-source. A small donation helps cover development and Ask proxy costs.'**
  String get supportSonoraBody;

  /// No description provided for @supportSonoraCompactHint.
  ///
  /// In en, this message translates to:
  /// **'Buy a coffee to support development & Ask'**
  String get supportSonoraCompactHint;

  /// No description provided for @aiCommunitySupportNote.
  ///
  /// In en, this message translates to:
  /// **'The free proxy is community-supported.'**
  String get aiCommunitySupportNote;

  /// No description provided for @aiCommunitySupportAction.
  ///
  /// In en, this message translates to:
  /// **'Buy a coffee'**
  String get aiCommunitySupportAction;

  /// No description provided for @settingsBackgroundOptimizedBadge.
  ///
  /// In en, this message translates to:
  /// **'Unrestricted'**
  String get settingsBackgroundOptimizedBadge;

  /// No description provided for @settingsBackgroundRestrictedBadge.
  ///
  /// In en, this message translates to:
  /// **'Check battery'**
  String get settingsBackgroundRestrictedBadge;

  /// No description provided for @settingsAiPulseActiveHint.
  ///
  /// In en, this message translates to:
  /// **'Pulse notifications on'**
  String get settingsAiPulseActiveHint;

  /// No description provided for @settingsAccountTapToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to sync playlists, taste and library'**
  String get settingsAccountTapToSignIn;

  /// No description provided for @settingsAccountManageHint.
  ///
  /// In en, this message translates to:
  /// **'Manage YouTube Music session'**
  String get settingsAccountManageHint;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get appVersion;

  /// No description provided for @licenses.
  ///
  /// In en, this message translates to:
  /// **'Licenses'**
  String get licenses;

  /// No description provided for @gitHubRepository.
  ///
  /// In en, this message translates to:
  /// **'GitHub repository'**
  String get gitHubRepository;

  /// No description provided for @batteryOptimization.
  ///
  /// In en, this message translates to:
  /// **'Battery Optimization'**
  String get batteryOptimization;

  /// No description provided for @batteryOptimizationHint.
  ///
  /// In en, this message translates to:
  /// **'Allow the app to run uninterrupted in the background'**
  String get batteryOptimizationHint;

  /// No description provided for @disableBatteryOptimization.
  ///
  /// In en, this message translates to:
  /// **'Disable battery optimization'**
  String get disableBatteryOptimization;

  /// No description provided for @disableBatteryOptimizationHint.
  ///
  /// In en, this message translates to:
  /// **'Prevents Android from stopping playback when the app is in the background'**
  String get disableBatteryOptimizationHint;

  /// No description provided for @manufacturerBatteryOptimization.
  ///
  /// In en, this message translates to:
  /// **'Manufacturer battery optimization'**
  String get manufacturerBatteryOptimization;

  /// No description provided for @manufacturerBatteryOptimizationHint.
  ///
  /// In en, this message translates to:
  /// **'Additional battery saving features from your device manufacturer'**
  String get manufacturerBatteryOptimizationHint;

  /// No description provided for @backgroundPlaybackPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Background playback'**
  String get backgroundPlaybackPromptTitle;

  /// No description provided for @backgroundPlaybackPromptMessage.
  ///
  /// In en, this message translates to:
  /// **'Android may interrupt music when Sonora is in the background. Disable battery optimization to keep playback running smoothly.'**
  String get backgroundPlaybackPromptMessage;

  /// No description provided for @disableNow.
  ///
  /// In en, this message translates to:
  /// **'Disable now'**
  String get disableNow;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @dontShowAgain.
  ///
  /// In en, this message translates to:
  /// **'Don\'t show again'**
  String get dontShowAgain;

  /// No description provided for @batteryPromptDismissedHint.
  ///
  /// In en, this message translates to:
  /// **'You can still disable battery optimization anytime in Settings → Background Playback if background playback gets interrupted.'**
  String get batteryPromptDismissedHint;

  /// No description provided for @playingFrom.
  ///
  /// In en, this message translates to:
  /// **'PLAYING FROM'**
  String get playingFrom;

  /// No description provided for @nowPlaying.
  ///
  /// In en, this message translates to:
  /// **'NOW PLAYING'**
  String get nowPlaying;

  /// No description provided for @openPlayer.
  ///
  /// In en, this message translates to:
  /// **'Open player'**
  String get openPlayer;

  /// No description provided for @fromTheAlbum.
  ///
  /// In en, this message translates to:
  /// **'From the album'**
  String get fromTheAlbum;

  /// No description provided for @aboutTheArtist.
  ///
  /// In en, this message translates to:
  /// **'About the artist'**
  String get aboutTheArtist;

  /// No description provided for @fromThePodcast.
  ///
  /// In en, this message translates to:
  /// **'From the podcast'**
  String get fromThePodcast;

  /// No description provided for @catalogSongCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} song} other{{count} songs}}'**
  String catalogSongCount(int count);

  /// No description provided for @previousTrack.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previousTrack;

  /// No description provided for @nextTrack.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextTrack;

  /// Accessibility label for the previous-track cover in the full player.
  ///
  /// In en, this message translates to:
  /// **'Previous, {title}'**
  String previousTrackNamed(String title);

  /// Accessibility label for the next-track cover in the full player.
  ///
  /// In en, this message translates to:
  /// **'Next, {title}'**
  String nextTrackNamed(String title);

  /// No description provided for @mv.
  ///
  /// In en, this message translates to:
  /// **'MV'**
  String get mv;

  /// No description provided for @unknownArtist.
  ///
  /// In en, this message translates to:
  /// **'Unknown Artist'**
  String get unknownArtist;

  /// No description provided for @lyrics.
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get lyrics;

  /// No description provided for @playerAskCuriosities.
  ///
  /// In en, this message translates to:
  /// **'Curiosities'**
  String get playerAskCuriosities;

  /// No description provided for @playerAskOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get playerAskOriginal;

  /// No description provided for @playerAskTranslate.
  ///
  /// In en, this message translates to:
  /// **'Translate'**
  String get playerAskTranslate;

  /// No description provided for @playerAskTranslateLyrics.
  ///
  /// In en, this message translates to:
  /// **'Translate lyrics'**
  String get playerAskTranslateLyrics;

  /// No description provided for @playerAskAiDisclaimerTitle.
  ///
  /// In en, this message translates to:
  /// **'AI elaboration'**
  String get playerAskAiDisclaimerTitle;

  /// No description provided for @playerAskAiDisclaimerBody.
  ///
  /// In en, this message translates to:
  /// **'Generated by Ask from web sources or your lyrics — not official YouTube Music or Wikipedia content. Verify important facts.'**
  String get playerAskAiDisclaimerBody;

  /// No description provided for @playerAskSources.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get playerAskSources;

  /// No description provided for @playerAskClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get playerAskClose;

  /// No description provided for @playerAskCloudRequired.
  ///
  /// In en, this message translates to:
  /// **'Cloud Ask with a Gemini API key is required'**
  String get playerAskCloudRequired;

  /// No description provided for @playerAskNoSources.
  ///
  /// In en, this message translates to:
  /// **'Could not find reliable sources for this track'**
  String get playerAskNoSources;

  /// No description provided for @playerAskNoLyrics.
  ///
  /// In en, this message translates to:
  /// **'No lyrics available to translate'**
  String get playerAskNoLyrics;

  /// No description provided for @playerAskEmpty.
  ///
  /// In en, this message translates to:
  /// **'Ask returned an empty result'**
  String get playerAskEmpty;

  /// No description provided for @playerAskFailed.
  ///
  /// In en, this message translates to:
  /// **'Ask failed. Try again'**
  String get playerAskFailed;

  /// No description provided for @related.
  ///
  /// In en, this message translates to:
  /// **'Related'**
  String get related;

  /// No description provided for @failedToLoadRelated.
  ///
  /// In en, this message translates to:
  /// **'Failed to load related content'**
  String get failedToLoadRelated;

  /// No description provided for @noRelatedContent.
  ///
  /// In en, this message translates to:
  /// **'No related content available'**
  String get noRelatedContent;

  /// No description provided for @showAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get showAll;

  /// No description provided for @queue.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get queue;

  /// No description provided for @sleepTimerActive.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer active'**
  String get sleepTimerActive;

  /// No description provided for @sleepTimer.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get sleepTimer;

  /// No description provided for @hours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} hour} other{{count} hours}}'**
  String hours(int count);

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} minute} other{{count} minutes}}'**
  String minutes(int count);

  /// No description provided for @cancelTimer.
  ///
  /// In en, this message translates to:
  /// **'Cancel Timer'**
  String get cancelTimer;

  /// No description provided for @devices.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get devices;

  /// No description provided for @shuffleOn.
  ///
  /// In en, this message translates to:
  /// **'Shuffle on'**
  String get shuffleOn;

  /// No description provided for @shuffleOff.
  ///
  /// In en, this message translates to:
  /// **'Shuffle off'**
  String get shuffleOff;

  /// No description provided for @repeatAll.
  ///
  /// In en, this message translates to:
  /// **'Repeat all'**
  String get repeatAll;

  /// No description provided for @repeatOne.
  ///
  /// In en, this message translates to:
  /// **'Repeat one'**
  String get repeatOne;

  /// No description provided for @repeatOff.
  ///
  /// In en, this message translates to:
  /// **'Repeat off'**
  String get repeatOff;

  /// No description provided for @queueIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Queue is empty'**
  String get queueIsEmpty;

  /// No description provided for @lyricsNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Lyrics not available'**
  String get lyricsNotAvailable;

  /// No description provided for @upNext.
  ///
  /// In en, this message translates to:
  /// **'Up Next'**
  String get upNext;

  /// No description provided for @noUpcomingSongs.
  ///
  /// In en, this message translates to:
  /// **'No upcoming songs'**
  String get noUpcomingSongs;

  /// No description provided for @playingNext.
  ///
  /// In en, this message translates to:
  /// **'Playing Next'**
  String get playingNext;

  /// No description provided for @userQueueEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tracks queued. Add songs from the menu or use Play all.'**
  String get userQueueEmpty;

  /// No description provided for @upNextWillPopulate.
  ///
  /// In en, this message translates to:
  /// **'Up Next will populate automatically when the queue ends.'**
  String get upNextWillPopulate;

  /// No description provided for @autoplayDisabled.
  ///
  /// In en, this message translates to:
  /// **'Autoplay is off. Enable it to get related tracks when the queue ends.'**
  String get autoplayDisabled;

  /// No description provided for @autoplayEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get autoplayEnable;

  /// No description provided for @autoplayDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable autoplay'**
  String get autoplayDisable;

  /// No description provided for @queueNowPlayingChip.
  ///
  /// In en, this message translates to:
  /// **'Now playing'**
  String get queueNowPlayingChip;

  /// No description provided for @clearQueue.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearQueue;

  /// No description provided for @clearQueueConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear queue?'**
  String get clearQueueConfirmTitle;

  /// No description provided for @clearQueueConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Queued tracks will be removed. The current track and Up Next stay.'**
  String get clearQueueConfirmMessage;

  /// No description provided for @playNow.
  ///
  /// In en, this message translates to:
  /// **'Play Now'**
  String get playNow;

  /// No description provided for @playNext.
  ///
  /// In en, this message translates to:
  /// **'Play Next'**
  String get playNext;

  /// No description provided for @quickActionPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get quickActionPlay;

  /// No description provided for @quickActionNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get quickActionNext;

  /// No description provided for @quickActionQueue.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get quickActionQueue;

  /// No description provided for @quickActionRadio.
  ///
  /// In en, this message translates to:
  /// **'Radio'**
  String get quickActionRadio;

  /// No description provided for @quickActionPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Playlist'**
  String get quickActionPlaylist;

  /// No description provided for @quickActionTimer.
  ///
  /// In en, this message translates to:
  /// **'Timer'**
  String get quickActionTimer;

  /// No description provided for @playerTabNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get playerTabNotes;

  /// No description provided for @playerTabRelated.
  ///
  /// In en, this message translates to:
  /// **'Related'**
  String get playerTabRelated;

  /// No description provided for @playerTabAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get playerTabAsk;

  /// No description provided for @goToArtist.
  ///
  /// In en, this message translates to:
  /// **'Go to Artist'**
  String get goToArtist;

  /// No description provided for @goToArtists.
  ///
  /// In en, this message translates to:
  /// **'Go to Artists'**
  String get goToArtists;

  /// No description provided for @goToAlbum.
  ///
  /// In en, this message translates to:
  /// **'Go to Album'**
  String get goToAlbum;

  /// No description provided for @goToPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Go to Playlist'**
  String get goToPlaylist;

  /// No description provided for @startRadio.
  ///
  /// In en, this message translates to:
  /// **'Start Radio'**
  String get startRadio;

  /// No description provided for @failedToStartRadio.
  ///
  /// In en, this message translates to:
  /// **'Failed to start radio'**
  String get failedToStartRadio;

  /// No description provided for @queueTuneLabel.
  ///
  /// In en, this message translates to:
  /// **'Tune Up Next'**
  String get queueTuneLabel;

  /// No description provided for @failedToTuneQueue.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update Up Next'**
  String get failedToTuneQueue;

  /// No description provided for @addToPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Add to Playlist'**
  String get addToPlaylist;

  /// No description provided for @downloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get downloaded;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @alreadyDownloadedConfirm.
  ///
  /// In en, this message translates to:
  /// **'This song is already downloaded. Downloading again will overwrite the existing file. Continue?'**
  String get alreadyDownloadedConfirm;

  /// No description provided for @downloadStarted.
  ///
  /// In en, this message translates to:
  /// **'Download started'**
  String get downloadStarted;

  /// No description provided for @like.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get like;

  /// No description provided for @liked.
  ///
  /// In en, this message translates to:
  /// **'Liked'**
  String get liked;

  /// No description provided for @unlike.
  ///
  /// In en, this message translates to:
  /// **'Unlike'**
  String get unlike;

  /// No description provided for @createNewPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Create New Playlist'**
  String get createNewPlaylist;

  /// No description provided for @addedTo.
  ///
  /// In en, this message translates to:
  /// **'Added to \"{name}\"'**
  String addedTo(String name);

  /// No description provided for @addedToPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Added to \"{playlistName}\"'**
  String addedToPlaylist(String playlistName);

  /// No description provided for @continueListening.
  ///
  /// In en, this message translates to:
  /// **'Continue Listening'**
  String get continueListening;

  /// No description provided for @yourMusicZone.
  ///
  /// In en, this message translates to:
  /// **'Your music'**
  String get yourMusicZone;

  /// No description provided for @discoverZone.
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get discoverZone;

  /// No description provided for @forYouZone.
  ///
  /// In en, this message translates to:
  /// **'For you'**
  String get forYouZone;

  /// No description provided for @pickedForYou.
  ///
  /// In en, this message translates to:
  /// **'Picked for you'**
  String get pickedForYou;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @failedToLoadHomeFeed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load home feed'**
  String get failedToLoadHomeFeed;

  /// No description provided for @yourPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Your playlists'**
  String get yourPlaylists;

  /// No description provided for @yourArtists.
  ///
  /// In en, this message translates to:
  /// **'Your artists'**
  String get yourArtists;

  /// No description provided for @likedAlbumsHome.
  ///
  /// In en, this message translates to:
  /// **'Liked albums'**
  String get likedAlbumsHome;

  /// No description provided for @newReleases.
  ///
  /// In en, this message translates to:
  /// **'New releases'**
  String get newReleases;

  /// No description provided for @trending.
  ///
  /// In en, this message translates to:
  /// **'Trending'**
  String get trending;

  /// No description provided for @discover.
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get discover;

  /// No description provided for @similarArtistsHome.
  ///
  /// In en, this message translates to:
  /// **'Similar artists'**
  String get similarArtistsHome;

  /// No description provided for @explore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get explore;

  /// No description provided for @charts.
  ///
  /// In en, this message translates to:
  /// **'Charts'**
  String get charts;

  /// No description provided for @moodsAndGenres.
  ///
  /// In en, this message translates to:
  /// **'Moods & genres'**
  String get moodsAndGenres;

  /// No description provided for @topArtists.
  ///
  /// In en, this message translates to:
  /// **'Top Artists'**
  String get topArtists;

  /// No description provided for @chartVideos.
  ///
  /// In en, this message translates to:
  /// **'Top music videos'**
  String get chartVideos;

  /// No description provided for @chartDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get chartDaily;

  /// No description provided for @chartWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get chartWeekly;

  /// No description provided for @chartGenres.
  ///
  /// In en, this message translates to:
  /// **'Genres'**
  String get chartGenres;

  /// No description provided for @chartLanguages.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get chartLanguages;

  /// No description provided for @failedToLoadExplore.
  ///
  /// In en, this message translates to:
  /// **'Failed to load explore content'**
  String get failedToLoadExplore;

  /// No description provided for @noContentAvailable.
  ///
  /// In en, this message translates to:
  /// **'No content available'**
  String get noContentAvailable;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @newPlaylist.
  ///
  /// In en, this message translates to:
  /// **'New playlist'**
  String get newPlaylist;

  /// No description provided for @playlistName.
  ///
  /// In en, this message translates to:
  /// **'Playlist name'**
  String get playlistName;

  /// No description provided for @myPlaylist.
  ///
  /// In en, this message translates to:
  /// **'My playlist'**
  String get myPlaylist;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @onLabel.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get onLabel;

  /// No description provided for @offLabel.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get offLabel;

  /// No description provided for @reduceEffects.
  ///
  /// In en, this message translates to:
  /// **'Reduce visual effects'**
  String get reduceEffects;

  /// No description provided for @reduceEffectsHint.
  ///
  /// In en, this message translates to:
  /// **'Disable background blurs and shadows to improve performance on older devices'**
  String get reduceEffectsHint;

  /// No description provided for @goodMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get goodMorning;

  /// No description provided for @goodAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get goodAfternoon;

  /// No description provided for @goodEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get goodEvening;

  /// No description provided for @castToDevice.
  ///
  /// In en, this message translates to:
  /// **'Cast to a device'**
  String get castToDevice;

  /// No description provided for @castNoDevices.
  ///
  /// In en, this message translates to:
  /// **'No devices found'**
  String get castNoDevices;

  /// No description provided for @castNoDevicesHint.
  ///
  /// In en, this message translates to:
  /// **'Make sure your TV or speaker is on and on the same Wi‑Fi network, then try again.'**
  String get castNoDevicesHint;

  /// No description provided for @castScanAgain.
  ///
  /// In en, this message translates to:
  /// **'Scan again'**
  String get castScanAgain;

  /// No description provided for @castConnectedTo.
  ///
  /// In en, this message translates to:
  /// **'Connected to {name}'**
  String castConnectedTo(String name);

  /// No description provided for @disconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get disconnect;

  /// No description provided for @alexaBluetooth.
  ///
  /// In en, this message translates to:
  /// **'Amazon Alexa (Bluetooth)'**
  String get alexaBluetooth;

  /// No description provided for @alexaBluetoothInstructions.
  ///
  /// In en, this message translates to:
  /// **'Say \"Alexa, connect Bluetooth\" and pair from your device\'s panel.'**
  String get alexaBluetoothInstructions;

  /// No description provided for @openBluetoothSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Bluetooth Settings'**
  String get openBluetoothSettings;

  /// No description provided for @offlineNotification.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get offlineNotification;

  /// No description provided for @connectionRestored.
  ///
  /// In en, this message translates to:
  /// **'Connection restored'**
  String get connectionRestored;

  /// No description provided for @weakConnectionError.
  ///
  /// In en, this message translates to:
  /// **'Internet connection is weak or absent. Please check your network or play downloaded tracks.'**
  String get weakConnectionError;

  /// No description provided for @youtubeRateLimitedError.
  ///
  /// In en, this message translates to:
  /// **'YouTube temporarily limited this network. Wait a bit, try mobile data, or play downloaded tracks.'**
  String get youtubeRateLimitedError;

  /// No description provided for @trackUnplayable.
  ///
  /// In en, this message translates to:
  /// **'Can\'t play \"{title}\".'**
  String trackUnplayable(String title);

  /// No description provided for @trackUnplayableSkipped.
  ///
  /// In en, this message translates to:
  /// **'Can\'t play \"{title}\". Playing next.'**
  String trackUnplayableSkipped(String title);

  /// No description provided for @tracksUnavailable.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unavailable} other{{count} unavailable}}'**
  String tracksUnavailable(int count);

  /// No description provided for @connection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get connection;

  /// No description provided for @offlineMode.
  ///
  /// In en, this message translates to:
  /// **'Offline Mode'**
  String get offlineMode;

  /// No description provided for @offlineModeHint.
  ///
  /// In en, this message translates to:
  /// **'Play only downloaded tracks and disable network actions'**
  String get offlineModeHint;

  /// No description provided for @offlineModeActiveMessage.
  ///
  /// In en, this message translates to:
  /// **'Offline mode is on. Only downloaded tracks can play.'**
  String get offlineModeActiveMessage;

  /// No description provided for @offlineModeKeepCurrentHint.
  ///
  /// In en, this message translates to:
  /// **'Offline mode on. This track will finish; next plays only if downloaded.'**
  String get offlineModeKeepCurrentHint;

  /// No description provided for @noConnectionActiveMessage.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Streaming may fail — downloaded tracks still play.'**
  String get noConnectionActiveMessage;

  /// No description provided for @goToDownloads.
  ///
  /// In en, this message translates to:
  /// **'Go to Downloads'**
  String get goToDownloads;

  /// No description provided for @disableOfflineMode.
  ///
  /// In en, this message translates to:
  /// **'Turn off offline'**
  String get disableOfflineMode;

  /// No description provided for @offlineModeDisabled.
  ///
  /// In en, this message translates to:
  /// **'Offline mode disabled'**
  String get offlineModeDisabled;

  /// No description provided for @noConnectionMessage.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Check your network.'**
  String get noConnectionMessage;

  /// No description provided for @importPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Import Playlist'**
  String get importPlaylist;

  /// No description provided for @importPlaylistHint.
  ///
  /// In en, this message translates to:
  /// **'Paste a YouTube Music or Spotify playlist link.'**
  String get importPlaylistHint;

  /// No description provided for @youtubePlaylistUrl.
  ///
  /// In en, this message translates to:
  /// **'YouTube or Spotify playlist URL'**
  String get youtubePlaylistUrl;

  /// No description provided for @playlistUrlRequired.
  ///
  /// In en, this message translates to:
  /// **'A playlist URL or ID is required'**
  String get playlistUrlRequired;

  /// No description provided for @playlistImported.
  ///
  /// In en, this message translates to:
  /// **'Playlist imported successfully'**
  String get playlistImported;

  /// No description provided for @playlistImportedPartial.
  ///
  /// In en, this message translates to:
  /// **'Imported {imported} of {total} tracks'**
  String playlistImportedPartial(int imported, int total);

  /// No description provided for @importing.
  ///
  /// In en, this message translates to:
  /// **'Importing...'**
  String get importing;

  /// No description provided for @importingProgress.
  ///
  /// In en, this message translates to:
  /// **'Importing {current}/{total}…'**
  String importingProgress(int current, int total);

  /// No description provided for @importMatchReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the right track'**
  String get importMatchReviewTitle;

  /// No description provided for @importMatchReviewProgress.
  ///
  /// In en, this message translates to:
  /// **'Track {current}/{total}'**
  String importMatchReviewProgress(int current, int total);

  /// No description provided for @importMatchReviewSpotifyLabel.
  ///
  /// In en, this message translates to:
  /// **'From Spotify'**
  String get importMatchReviewSpotifyLabel;

  /// No description provided for @importMatchSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get importMatchSkip;

  /// No description provided for @importMatchSkipAll.
  ///
  /// In en, this message translates to:
  /// **'Skip all remaining'**
  String get importMatchSkipAll;

  /// No description provided for @importMatchReviewing.
  ///
  /// In en, this message translates to:
  /// **'Reviewing matches…'**
  String get importMatchReviewing;

  /// No description provided for @importProgressMatching.
  ///
  /// In en, this message translates to:
  /// **'Matching on YouTube Music'**
  String get importProgressMatching;

  /// No description provided for @importProgressSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving playlist…'**
  String get importProgressSaving;

  /// No description provided for @importAiAssistReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask assist available'**
  String get importAiAssistReadyTitle;

  /// No description provided for @importAiAssistReadyBody.
  ///
  /// In en, this message translates to:
  /// **'If a match is uncertain, Ask can rewrite the search — you confirm before anything is saved.'**
  String get importAiAssistReadyBody;

  /// No description provided for @importAiAssistDisabledTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask assist is off'**
  String get importAiAssistDisabledTitle;

  /// No description provided for @importAiAssistDisabledBody.
  ///
  /// In en, this message translates to:
  /// **'Download the Ask model in Settings → Ask to improve uncertain Spotify matches.'**
  String get importAiAssistDisabledBody;

  /// No description provided for @importAiAssistOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Ask settings'**
  String get importAiAssistOpenSettings;

  /// No description provided for @importJobMinimize.
  ///
  /// In en, this message translates to:
  /// **'Run in background'**
  String get importJobMinimize;

  /// No description provided for @importJobTapToExpand.
  ///
  /// In en, this message translates to:
  /// **'Tap to expand'**
  String get importJobTapToExpand;

  /// No description provided for @importJobTapToReview.
  ///
  /// In en, this message translates to:
  /// **'Tap to choose matches'**
  String get importJobTapToReview;

  /// No description provided for @importJobAlreadyRunning.
  ///
  /// In en, this message translates to:
  /// **'An import is already in progress'**
  String get importJobAlreadyRunning;

  /// No description provided for @invalidPlaylistUrlOrId.
  ///
  /// In en, this message translates to:
  /// **'Invalid YouTube or Spotify playlist URL'**
  String get invalidPlaylistUrlOrId;

  /// No description provided for @playlistEmptyError.
  ///
  /// In en, this message translates to:
  /// **'The playlist is empty or could not be retrieved'**
  String get playlistEmptyError;

  /// No description provided for @playlistNoMatchesError.
  ///
  /// In en, this message translates to:
  /// **'No tracks from this Spotify playlist could be matched on YouTube Music'**
  String get playlistNoMatchesError;

  /// No description provided for @playlistSyncError.
  ///
  /// In en, this message translates to:
  /// **'An error occurred while syncing. Please check your internet connection.'**
  String get playlistSyncError;

  /// No description provided for @linkedBadge.
  ///
  /// In en, this message translates to:
  /// **'Linked'**
  String get linkedBadge;

  /// No description provided for @linkedToSpotify.
  ///
  /// In en, this message translates to:
  /// **'Linked to Spotify'**
  String get linkedToSpotify;

  /// No description provided for @linkedToYouTube.
  ///
  /// In en, this message translates to:
  /// **'Linked to YouTube'**
  String get linkedToYouTube;

  /// No description provided for @syncFromSpotify.
  ///
  /// In en, this message translates to:
  /// **'Sync from Spotify'**
  String get syncFromSpotify;

  /// No description provided for @syncFromYouTube.
  ///
  /// In en, this message translates to:
  /// **'Sync from YouTube'**
  String get syncFromYouTube;

  /// No description provided for @syncFromRemote.
  ///
  /// In en, this message translates to:
  /// **'Sync from remote'**
  String get syncFromRemote;

  /// No description provided for @syncingPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncingPlaylist;

  /// No description provided for @unlinkPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Unlink'**
  String get unlinkPlaylist;

  /// No description provided for @unlinkPlaylistConfirm.
  ///
  /// In en, this message translates to:
  /// **'Unlink \"{name}\"? It stays as a local playlist and will no longer sync.'**
  String unlinkPlaylistConfirm(String name);

  /// No description provided for @playlistSyncConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sync \"{name}\" from {source}? Local track and order changes will be replaced by the remote playlist. A custom name is kept.'**
  String playlistSyncConfirm(String name, String source);

  /// No description provided for @playlistUnlinked.
  ///
  /// In en, this message translates to:
  /// **'Playlist unlinked'**
  String get playlistUnlinked;

  /// No description provided for @playlistAlreadyImported.
  ///
  /// In en, this message translates to:
  /// **'Already imported as \"{name}\". Sync and replace the local track list with the remote playlist?'**
  String playlistAlreadyImported(String name);

  /// No description provided for @syncInstead.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get syncInstead;

  /// No description provided for @playlistSyncNoChanges.
  ///
  /// In en, this message translates to:
  /// **'Already up to date'**
  String get playlistSyncNoChanges;

  /// No description provided for @playlistSyncSpotifyLagHint.
  ///
  /// In en, this message translates to:
  /// **'Spotify does not publish playlist changes to public links immediately — updates can take hours'**
  String get playlistSyncSpotifyLagHint;

  /// No description provided for @playlistSyncSpotifyUnstable.
  ///
  /// In en, this message translates to:
  /// **'Spotify is still updating this playlist. Try again later — local tracks were left unchanged.'**
  String get playlistSyncSpotifyUnstable;

  /// No description provided for @playlistSyncSpotifyCooldown.
  ///
  /// In en, this message translates to:
  /// **'Spotify sync is limited to once every 12 hours (public links update slowly)'**
  String get playlistSyncSpotifyCooldown;

  /// No description provided for @playlistSyncSpotifyRateLimitHint.
  ///
  /// In en, this message translates to:
  /// **'Spotify public links update slowly. Sync is available at most once every 12 hours.'**
  String get playlistSyncSpotifyRateLimitHint;

  /// No description provided for @playlistSyncResult.
  ///
  /// In en, this message translates to:
  /// **'{added} added · {removed} removed{reorderPart}{skipPart}'**
  String playlistSyncResult(
    int added,
    int removed,
    String reorderPart,
    String skipPart,
  );

  /// No description provided for @playlistSyncReorderPart.
  ///
  /// In en, this message translates to:
  /// **' · order updated'**
  String get playlistSyncReorderPart;

  /// No description provided for @playlistSyncSkipPart.
  ///
  /// In en, this message translates to:
  /// **' · {count} skipped'**
  String playlistSyncSkipPart(int count);

  /// No description provided for @mixes.
  ///
  /// In en, this message translates to:
  /// **'Mixes'**
  String get mixes;

  /// No description provided for @mostPlayed.
  ///
  /// In en, this message translates to:
  /// **'Most Played'**
  String get mostPlayed;

  /// No description provided for @mostPlayedDesc.
  ///
  /// In en, this message translates to:
  /// **'Your most played tracks'**
  String get mostPlayedDesc;

  /// No description provided for @recentlyPlayed.
  ///
  /// In en, this message translates to:
  /// **'Recently Played'**
  String get recentlyPlayed;

  /// No description provided for @recentlyPlayedDesc.
  ///
  /// In en, this message translates to:
  /// **'Tracks you listened to recently'**
  String get recentlyPlayedDesc;

  /// No description provided for @forgottenFavorites.
  ///
  /// In en, this message translates to:
  /// **'Forgotten Favorites'**
  String get forgottenFavorites;

  /// No description provided for @forgottenFavoritesDesc.
  ///
  /// In en, this message translates to:
  /// **'Liked tracks you haven\'t heard in a while'**
  String get forgottenFavoritesDesc;

  /// No description provided for @yourMixes.
  ///
  /// In en, this message translates to:
  /// **'Your Mixes'**
  String get yourMixes;

  /// No description provided for @mixForThisMoment.
  ///
  /// In en, this message translates to:
  /// **'Mix for this moment'**
  String get mixForThisMoment;

  /// No description provided for @mixForThisMomentHint.
  ///
  /// In en, this message translates to:
  /// **'Describe a vibe — Sonora builds a queue from your library and catalog'**
  String get mixForThisMomentHint;

  /// No description provided for @savePlaylist.
  ///
  /// In en, this message translates to:
  /// **'Save playlist'**
  String get savePlaylist;

  /// No description provided for @momentMixSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved as \"{playlistName}\"'**
  String momentMixSaved(String playlistName);

  /// No description provided for @mixMoodCalm.
  ///
  /// In en, this message translates to:
  /// **'Calm'**
  String get mixMoodCalm;

  /// No description provided for @mixMoodEnergetic.
  ///
  /// In en, this message translates to:
  /// **'Energetic'**
  String get mixMoodEnergetic;

  /// No description provided for @mixMoodFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get mixMoodFocus;

  /// No description provided for @mixMoodHappy.
  ///
  /// In en, this message translates to:
  /// **'Happy'**
  String get mixMoodHappy;

  /// No description provided for @mixMoodMelancholic.
  ///
  /// In en, this message translates to:
  /// **'Melancholic'**
  String get mixMoodMelancholic;

  /// No description provided for @mixMoodRomantic.
  ///
  /// In en, this message translates to:
  /// **'Romantic'**
  String get mixMoodRomantic;

  /// No description provided for @mixMoodWorkout.
  ///
  /// In en, this message translates to:
  /// **'Workout'**
  String get mixMoodWorkout;

  /// No description provided for @mixMoodParty.
  ///
  /// In en, this message translates to:
  /// **'Party'**
  String get mixMoodParty;

  /// No description provided for @mixMoodChill.
  ///
  /// In en, this message translates to:
  /// **'Chill'**
  String get mixMoodChill;

  /// No description provided for @mixEnergyLow.
  ///
  /// In en, this message translates to:
  /// **'Low energy'**
  String get mixEnergyLow;

  /// No description provided for @mixEnergyMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium energy'**
  String get mixEnergyMedium;

  /// No description provided for @mixEnergyHigh.
  ///
  /// In en, this message translates to:
  /// **'High energy'**
  String get mixEnergyHigh;

  /// No description provided for @artworkStyle.
  ///
  /// In en, this message translates to:
  /// **'Player artwork'**
  String get artworkStyle;

  /// No description provided for @artworkStyleHint.
  ///
  /// In en, this message translates to:
  /// **'Vinyl with a tonearm, a pulse ring, animated bars, or the plain cover'**
  String get artworkStyleHint;

  /// No description provided for @artworkStyleVinyl.
  ///
  /// In en, this message translates to:
  /// **'Vinyl'**
  String get artworkStyleVinyl;

  /// No description provided for @artworkStylePulse.
  ///
  /// In en, this message translates to:
  /// **'Pulse'**
  String get artworkStylePulse;

  /// No description provided for @artworkStyleBars.
  ///
  /// In en, this message translates to:
  /// **'Bars'**
  String get artworkStyleBars;

  /// No description provided for @artworkStylePlain.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get artworkStylePlain;

  /// No description provided for @brandAccent.
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get brandAccent;

  /// No description provided for @brandAccentHint.
  ///
  /// In en, this message translates to:
  /// **'Recolors playback, selection, and brand fills. Surfaces stay the same.'**
  String get brandAccentHint;

  /// No description provided for @brandAccentCyan.
  ///
  /// In en, this message translates to:
  /// **'Cyan'**
  String get brandAccentCyan;

  /// No description provided for @brandAccentAzure.
  ///
  /// In en, this message translates to:
  /// **'Azure'**
  String get brandAccentAzure;

  /// No description provided for @brandAccentIndigo.
  ///
  /// In en, this message translates to:
  /// **'Indigo'**
  String get brandAccentIndigo;

  /// No description provided for @brandAccentViolet.
  ///
  /// In en, this message translates to:
  /// **'Violet'**
  String get brandAccentViolet;

  /// No description provided for @brandAccentFuchsia.
  ///
  /// In en, this message translates to:
  /// **'Fuchsia'**
  String get brandAccentFuchsia;

  /// No description provided for @brandAccentRose.
  ///
  /// In en, this message translates to:
  /// **'Rose'**
  String get brandAccentRose;

  /// No description provided for @brandAccentRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get brandAccentRed;

  /// No description provided for @brandAccentOrange.
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get brandAccentOrange;

  /// No description provided for @brandAccentAmber.
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get brandAccentAmber;

  /// No description provided for @brandAccentLime.
  ///
  /// In en, this message translates to:
  /// **'Lime'**
  String get brandAccentLime;

  /// No description provided for @brandAccentGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get brandAccentGreen;

  /// No description provided for @brandAccentMint.
  ///
  /// In en, this message translates to:
  /// **'Mint'**
  String get brandAccentMint;

  /// No description provided for @equalizer.
  ///
  /// In en, this message translates to:
  /// **'Equalizer'**
  String get equalizer;

  /// No description provided for @equalizerEnabled.
  ///
  /// In en, this message translates to:
  /// **'Equalizer enabled'**
  String get equalizerEnabled;

  /// No description provided for @linuxEqualizerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Use system equalizer'**
  String get linuxEqualizerUnavailable;

  /// No description provided for @linuxEqualizerHint.
  ///
  /// In en, this message translates to:
  /// **'Sonora does not apply in-app EQ on Linux. Use EasyEffects or your PipeWire / PulseAudio equalizer instead.'**
  String get linuxEqualizerHint;

  /// No description provided for @presetCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get presetCustom;

  /// No description provided for @presetFlat.
  ///
  /// In en, this message translates to:
  /// **'Flat'**
  String get presetFlat;

  /// No description provided for @presetBassBoost.
  ///
  /// In en, this message translates to:
  /// **'Bass Boost'**
  String get presetBassBoost;

  /// No description provided for @presetRock.
  ///
  /// In en, this message translates to:
  /// **'Rock'**
  String get presetRock;

  /// No description provided for @presetPop.
  ///
  /// In en, this message translates to:
  /// **'Pop'**
  String get presetPop;

  /// No description provided for @presetClassical.
  ///
  /// In en, this message translates to:
  /// **'Classical'**
  String get presetClassical;

  /// No description provided for @presetVocal.
  ///
  /// In en, this message translates to:
  /// **'Vocal'**
  String get presetVocal;

  /// No description provided for @stats.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get stats;

  /// No description provided for @listeningTime.
  ///
  /// In en, this message translates to:
  /// **'Listening Time'**
  String get listeningTime;

  /// No description provided for @insufficientData.
  ///
  /// In en, this message translates to:
  /// **'Listen to more tracks to unlock your stats!'**
  String get insufficientData;

  /// No description provided for @wrappedTitle.
  ///
  /// In en, this message translates to:
  /// **'Sonora Wrapped'**
  String get wrappedTitle;

  /// No description provided for @minutesLabel.
  ///
  /// In en, this message translates to:
  /// **'minutes'**
  String get minutesLabel;

  /// No description provided for @startWrapped.
  ///
  /// In en, this message translates to:
  /// **'Launch your Wrapped'**
  String get startWrapped;

  /// No description provided for @wrappedIntro.
  ///
  /// In en, this message translates to:
  /// **'Your listening on Sonora'**
  String get wrappedIntro;

  /// No description provided for @wrappedReplay.
  ///
  /// In en, this message translates to:
  /// **'Replay your Wrapped'**
  String get wrappedReplay;

  /// No description provided for @wrappedTimeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You spent a lot of time with music!'**
  String get wrappedTimeSubtitle;

  /// No description provided for @wrappedTopArtistSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your number one artist!'**
  String get wrappedTopArtistSubtitle;

  /// No description provided for @wrappedTopSongsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The soundtrack of your days'**
  String get wrappedTopSongsSubtitle;

  /// No description provided for @wrappedSummary.
  ///
  /// In en, this message translates to:
  /// **'Your music profile'**
  String get wrappedSummary;

  /// No description provided for @wrappedTitleForYear.
  ///
  /// In en, this message translates to:
  /// **'Sonora Wrapped {year}'**
  String wrappedTitleForYear(int year);

  /// No description provided for @wrappedIntroForYear.
  ///
  /// In en, this message translates to:
  /// **'Your {year} on Sonora'**
  String wrappedIntroForYear(int year);

  /// No description provided for @wrappedReplayForYear.
  ///
  /// In en, this message translates to:
  /// **'Replay your {year} Wrapped'**
  String wrappedReplayForYear(int year);

  /// No description provided for @wrappedRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get wrappedRestart;

  /// No description provided for @wrappedShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get wrappedShare;

  /// No description provided for @wrappedShareHeader.
  ///
  /// In en, this message translates to:
  /// **'My {year} Sonora Wrapped!'**
  String wrappedShareHeader(int year);

  /// No description provided for @wrappedShareHeaderGeneric.
  ///
  /// In en, this message translates to:
  /// **'My music profile on Sonora!'**
  String get wrappedShareHeaderGeneric;

  /// No description provided for @wrappedShareListeningTime.
  ///
  /// In en, this message translates to:
  /// **'Listening time: {minutes} minutes'**
  String wrappedShareListeningTime(int minutes);

  /// No description provided for @wrappedShareTopArtist.
  ///
  /// In en, this message translates to:
  /// **'Top Artist: {artist}'**
  String wrappedShareTopArtist(String artist);

  /// No description provided for @wrappedShareTopSong.
  ///
  /// In en, this message translates to:
  /// **'Top Song: {song}'**
  String wrappedShareTopSong(String song);

  /// No description provided for @wrappedShareTopPodcast.
  ///
  /// In en, this message translates to:
  /// **'Top Podcast: {podcast}'**
  String wrappedShareTopPodcast(String podcast);

  /// No description provided for @wrappedShareFooter.
  ///
  /// In en, this message translates to:
  /// **'Listened on Sonora Player 🎧'**
  String get wrappedShareFooter;

  /// No description provided for @plays.
  ///
  /// In en, this message translates to:
  /// **'plays'**
  String get plays;

  /// No description provided for @noLikedPodcasts.
  ///
  /// In en, this message translates to:
  /// **'No subscribed podcasts'**
  String get noLikedPodcasts;

  /// No description provided for @noLikedPodcastsHint.
  ///
  /// In en, this message translates to:
  /// **'Subscribe to a podcast from its page to see it here.'**
  String get noLikedPodcastsHint;

  /// No description provided for @subscribe.
  ///
  /// In en, this message translates to:
  /// **'Subscribe'**
  String get subscribe;

  /// No description provided for @subscribed.
  ///
  /// In en, this message translates to:
  /// **'Subscribed'**
  String get subscribed;

  /// No description provided for @unsubscribe.
  ///
  /// In en, this message translates to:
  /// **'Unsubscribe'**
  String get unsubscribe;

  /// No description provided for @saveEpisode.
  ///
  /// In en, this message translates to:
  /// **'Save Episode'**
  String get saveEpisode;

  /// No description provided for @episodeSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get episodeSaved;

  /// No description provided for @unsaveEpisode.
  ///
  /// In en, this message translates to:
  /// **'Unsave Episode'**
  String get unsaveEpisode;

  /// No description provided for @downloadPodcast.
  ///
  /// In en, this message translates to:
  /// **'Download Podcast'**
  String get downloadPodcast;

  /// No description provided for @topPodcasts.
  ///
  /// In en, this message translates to:
  /// **'Top Podcasts'**
  String get topPodcasts;

  /// No description provided for @topEpisodes.
  ///
  /// In en, this message translates to:
  /// **'Top Episodes'**
  String get topEpisodes;

  /// No description provided for @episode.
  ///
  /// In en, this message translates to:
  /// **'Episode'**
  String get episode;

  /// No description provided for @goToPodcast.
  ///
  /// In en, this message translates to:
  /// **'Go to Podcast'**
  String get goToPodcast;

  /// No description provided for @loadMoreEpisodes.
  ///
  /// In en, this message translates to:
  /// **'Load more episodes'**
  String get loadMoreEpisodes;

  /// No description provided for @failedToLoadEpisode.
  ///
  /// In en, this message translates to:
  /// **'Failed to load episode'**
  String get failedToLoadEpisode;

  /// No description provided for @podcastListeningTime.
  ///
  /// In en, this message translates to:
  /// **'Podcast Listening Time'**
  String get podcastListeningTime;

  /// No description provided for @sleepEndOfEpisode.
  ///
  /// In en, this message translates to:
  /// **'End of episode'**
  String get sleepEndOfEpisode;

  /// No description provided for @showNotes.
  ///
  /// In en, this message translates to:
  /// **'Show notes'**
  String get showNotes;

  /// No description provided for @noShowNotes.
  ///
  /// In en, this message translates to:
  /// **'No show notes available'**
  String get noShowNotes;

  /// No description provided for @seekBack15.
  ///
  /// In en, this message translates to:
  /// **'Seek back 15 seconds'**
  String get seekBack15;

  /// No description provided for @seekForward30.
  ///
  /// In en, this message translates to:
  /// **'Seek forward 30 seconds'**
  String get seekForward30;

  /// No description provided for @autoplayLabel.
  ///
  /// In en, this message translates to:
  /// **'AUTOPLAY'**
  String get autoplayLabel;

  /// No description provided for @queueEndLabel.
  ///
  /// In en, this message translates to:
  /// **'QUEUE END'**
  String get queueEndLabel;

  /// No description provided for @autoplayActive.
  ///
  /// In en, this message translates to:
  /// **'Autoplay is on'**
  String get autoplayActive;

  /// No description provided for @nextEpisode.
  ///
  /// In en, this message translates to:
  /// **'Next episode'**
  String get nextEpisode;

  /// No description provided for @noUpcomingEpisodes.
  ///
  /// In en, this message translates to:
  /// **'No upcoming episodes'**
  String get noUpcomingEpisodes;

  /// No description provided for @moreFromPodcast.
  ///
  /// In en, this message translates to:
  /// **'More from this podcast'**
  String get moreFromPodcast;

  /// No description provided for @episodeShort.
  ///
  /// In en, this message translates to:
  /// **'EP'**
  String get episodeShort;

  /// No description provided for @entityKindAlbum.
  ///
  /// In en, this message translates to:
  /// **'Album'**
  String get entityKindAlbum;

  /// No description provided for @entityKindPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Playlist'**
  String get entityKindPlaylist;

  /// No description provided for @entityKindPodcast.
  ///
  /// In en, this message translates to:
  /// **'Podcast'**
  String get entityKindPodcast;

  /// No description provided for @entityKindEpisode.
  ///
  /// In en, this message translates to:
  /// **'Episode'**
  String get entityKindEpisode;

  /// No description provided for @entityKindProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get entityKindProfile;

  /// No description provided for @tvStageArtwork.
  ///
  /// In en, this message translates to:
  /// **'Artwork'**
  String get tvStageArtwork;

  /// No description provided for @tvExitAppTitle.
  ///
  /// In en, this message translates to:
  /// **'Exit Sonora?'**
  String get tvExitAppTitle;

  /// No description provided for @tvExitAppMessage.
  ///
  /// In en, this message translates to:
  /// **'Playback will stop if you exit.'**
  String get tvExitAppMessage;

  /// No description provided for @tvExitAppAction.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get tvExitAppAction;

  /// No description provided for @aiDeepSeekStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask Engine (DeepSeek)'**
  String get aiDeepSeekStatusTitle;

  /// No description provided for @aiDeepSeekStatusProxy.
  ///
  /// In en, this message translates to:
  /// **'Sonora Cloud ({remaining}/{limit} credits today)'**
  String aiDeepSeekStatusProxy(int remaining, int limit);

  /// No description provided for @aiDeepSeekStatusByok.
  ///
  /// In en, this message translates to:
  /// **'Personal DeepSeek key (Unlimited)'**
  String get aiDeepSeekStatusByok;

  /// No description provided for @aiDeepSeekStatusUnconfigured.
  ///
  /// In en, this message translates to:
  /// **'Proxy URL not configured — add a personal key or proxy URL below'**
  String get aiDeepSeekStatusUnconfigured;

  /// No description provided for @aiUseTasteContextTitle.
  ///
  /// In en, this message translates to:
  /// **'Use listening history'**
  String get aiUseTasteContextTitle;

  /// No description provided for @aiUseTasteContextHint.
  ///
  /// In en, this message translates to:
  /// **'Allow Ask to read top artists, playlists, and recent plays for tailored mixes'**
  String get aiUseTasteContextHint;

  /// No description provided for @aiDropsEnabledTitle.
  ///
  /// In en, this message translates to:
  /// **'Proactive Pulse Drops'**
  String get aiDropsEnabledTitle;

  /// No description provided for @aiDropsEnabledHint.
  ///
  /// In en, this message translates to:
  /// **'Show music discovery cards based on listening trends'**
  String get aiDropsEnabledHint;

  /// No description provided for @aiNotificationsEnabledTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask local notifications'**
  String get aiNotificationsEnabledTitle;

  /// No description provided for @aiNotificationsEnabledHint.
  ///
  /// In en, this message translates to:
  /// **'Get periodic music highlights even when Sonora is closed (respects quiet hours)'**
  String get aiNotificationsEnabledHint;

  /// No description provided for @aiDeepSeekApiKeyTitle.
  ///
  /// In en, this message translates to:
  /// **'Personal DeepSeek API key (optional)'**
  String get aiDeepSeekApiKeyTitle;

  /// No description provided for @aiDeepSeekApiKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Bypass daily credit limit. Stored locally on this device.'**
  String get aiDeepSeekApiKeyHint;

  /// No description provided for @aiDeepSeekApiKeySave.
  ///
  /// In en, this message translates to:
  /// **'Save key'**
  String get aiDeepSeekApiKeySave;

  /// No description provided for @aiDeepSeekApiKeyClear.
  ///
  /// In en, this message translates to:
  /// **'Clear key'**
  String get aiDeepSeekApiKeyClear;

  /// No description provided for @aiDeepSeekApiKeySaved.
  ///
  /// In en, this message translates to:
  /// **'DeepSeek API key saved'**
  String get aiDeepSeekApiKeySaved;

  /// No description provided for @aiDeepSeekApiKeyCleared.
  ///
  /// In en, this message translates to:
  /// **'DeepSeek API key cleared'**
  String get aiDeepSeekApiKeyCleared;

  /// No description provided for @aiAskProxyUrlTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask proxy URL (optional)'**
  String get aiAskProxyUrlTitle;

  /// No description provided for @aiAskProxyUrlHint.
  ///
  /// In en, this message translates to:
  /// **'Override the default Sonora proxy endpoint (advanced).'**
  String get aiAskProxyUrlHint;

  /// No description provided for @aiAskProxyUrlSave.
  ///
  /// In en, this message translates to:
  /// **'Save proxy URL'**
  String get aiAskProxyUrlSave;

  /// No description provided for @aiAskProxyUrlSaved.
  ///
  /// In en, this message translates to:
  /// **'Proxy URL updated'**
  String get aiAskProxyUrlSaved;

  /// No description provided for @askNavLabel.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get askNavLabel;

  /// No description provided for @askHubTitle.
  ///
  /// In en, this message translates to:
  /// **'Sonora Ask'**
  String get askHubTitle;

  /// No description provided for @askWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s the vibe today?'**
  String get askWelcomeTitle;

  /// No description provided for @askHubSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell me your mood, an artist stuck in your head, or let me dig through your library for mixes, hidden gems, and playlists.'**
  String get askHubSubtitle;

  /// No description provided for @askNewChat.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get askNewChat;

  /// No description provided for @askHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Conversations'**
  String get askHistoryTitle;

  /// No description provided for @askHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No conversations yet'**
  String get askHistoryEmpty;

  /// No description provided for @askDeleteChat.
  ///
  /// In en, this message translates to:
  /// **'Delete chat'**
  String get askDeleteChat;

  /// No description provided for @askClearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get askClearHistory;

  /// No description provided for @askComposerHint.
  ///
  /// In en, this message translates to:
  /// **'Ask for a late-night mix, similar artists, or playlist ideas…'**
  String get askComposerHint;

  /// No description provided for @askSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get askSend;

  /// No description provided for @askWebSearchChip.
  ///
  /// In en, this message translates to:
  /// **'Web search'**
  String get askWebSearchChip;

  /// No description provided for @askQuotaBadge.
  ///
  /// In en, this message translates to:
  /// **'{remaining}/{limit} left'**
  String askQuotaBadge(int remaining, int limit);

  /// No description provided for @askByokBadge.
  ///
  /// In en, this message translates to:
  /// **'BYOK · Unlimited'**
  String get askByokBadge;

  /// No description provided for @askDropsHeader.
  ///
  /// In en, this message translates to:
  /// **'Pulse Drops'**
  String get askDropsHeader;

  /// No description provided for @askDropsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Spin a few more tracks and I\'ll drop fresh music picks for you right here.'**
  String get askDropsEmpty;

  /// No description provided for @askGuidedHeader.
  ///
  /// In en, this message translates to:
  /// **'Quick actions'**
  String get askGuidedHeader;

  /// No description provided for @askGuidedMixTitle.
  ///
  /// In en, this message translates to:
  /// **'Mix for this vibe'**
  String get askGuidedMixTitle;

  /// No description provided for @askGuidedMixPrompt.
  ///
  /// In en, this message translates to:
  /// **'Put together a 15-track mix that matches my recent listening vibe right now.'**
  String get askGuidedMixPrompt;

  /// No description provided for @askGuidedDiscoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Find new artists'**
  String get askGuidedDiscoverTitle;

  /// No description provided for @askGuidedDiscoverPrompt.
  ///
  /// In en, this message translates to:
  /// **'Put me onto 5 artists I\'d probably love based on what I\'ve been spinning lately.'**
  String get askGuidedDiscoverPrompt;

  /// No description provided for @askGuidedPlaylistTitle.
  ///
  /// In en, this message translates to:
  /// **'Build a playlist'**
  String get askGuidedPlaylistTitle;

  /// No description provided for @askGuidedPlaylistPrompt.
  ///
  /// In en, this message translates to:
  /// **'Draft a cool playlist from my taste so I can review it and save it to my library.'**
  String get askGuidedPlaylistPrompt;

  /// No description provided for @askGuidedTasteTitle.
  ///
  /// In en, this message translates to:
  /// **'Read my listening vibe'**
  String get askGuidedTasteTitle;

  /// No description provided for @askGuidedTastePrompt.
  ///
  /// In en, this message translates to:
  /// **'Take a look at my recent plays and top artists and tell me what my listening vibe looks like.'**
  String get askGuidedTastePrompt;

  /// No description provided for @askActionPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get askActionPlay;

  /// No description provided for @askActionQueue.
  ///
  /// In en, this message translates to:
  /// **'Add to queue'**
  String get askActionQueue;

  /// No description provided for @askActionSavePlaylist.
  ///
  /// In en, this message translates to:
  /// **'Save playlist'**
  String get askActionSavePlaylist;

  /// No description provided for @askActionConfirmSave.
  ///
  /// In en, this message translates to:
  /// **'Confirm & save'**
  String get askActionConfirmSave;

  /// No description provided for @askActionDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get askActionDiscard;

  /// No description provided for @askActionOpenPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Open playlist'**
  String get askActionOpenPlaylist;

  /// No description provided for @askSavedStatus.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get askSavedStatus;

  /// No description provided for @askDiscardedStatus.
  ///
  /// In en, this message translates to:
  /// **'Discarded'**
  String get askDiscardedStatus;

  /// No description provided for @askShowAllTracks.
  ///
  /// In en, this message translates to:
  /// **'Show all {count} tracks'**
  String askShowAllTracks(int count);

  /// No description provided for @askShowLessTracks.
  ///
  /// In en, this message translates to:
  /// **'Show fewer'**
  String get askShowLessTracks;

  /// No description provided for @askSectionArtists.
  ///
  /// In en, this message translates to:
  /// **'Artists'**
  String get askSectionArtists;

  /// No description provided for @askSectionAlbums.
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get askSectionAlbums;

  /// No description provided for @askSectionPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get askSectionPlaylists;

  /// No description provided for @askSectionTracks.
  ///
  /// In en, this message translates to:
  /// **'Tracks'**
  String get askSectionTracks;

  /// No description provided for @askSectionPodcasts.
  ///
  /// In en, this message translates to:
  /// **'Podcasts'**
  String get askSectionPodcasts;

  /// No description provided for @askSectionEpisodes.
  ///
  /// In en, this message translates to:
  /// **'Episodes'**
  String get askSectionEpisodes;

  /// No description provided for @askPlaylistOpCreate.
  ///
  /// In en, this message translates to:
  /// **'New playlist proposal'**
  String get askPlaylistOpCreate;

  /// No description provided for @askPlaylistOpAppend.
  ///
  /// In en, this message translates to:
  /// **'Add tracks proposal'**
  String get askPlaylistOpAppend;

  /// No description provided for @askPlaylistOpRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove tracks proposal'**
  String get askPlaylistOpRemove;

  /// No description provided for @askSaveDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Save as playlist'**
  String get askSaveDialogTitle;

  /// No description provided for @askPlaylistNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Playlist name'**
  String get askPlaylistNameLabel;

  /// No description provided for @askTracksCount.
  ///
  /// In en, this message translates to:
  /// **'{count} tracks'**
  String askTracksCount(int count);

  /// No description provided for @askSourcesLabel.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get askSourcesLabel;

  /// No description provided for @askErrorOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Reconnect to chat with Ask.'**
  String get askErrorOffline;

  /// No description provided for @askErrorNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Ask is not configured yet. Check Settings → Ask.'**
  String get askErrorNotConfigured;

  /// No description provided for @askErrorQuotaExceeded.
  ///
  /// In en, this message translates to:
  /// **'Daily limit ({limit} credits) reached. Add a personal API key in Settings or come back tomorrow.'**
  String askErrorQuotaExceeded(int limit);

  /// No description provided for @askErrorFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t get a reply right now — try again in a moment.'**
  String get askErrorFailed;

  /// No description provided for @askOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Ask settings'**
  String get askOpenSettings;

  /// No description provided for @askOpenFromSearch.
  ///
  /// In en, this message translates to:
  /// **'Ask Sonora'**
  String get askOpenFromSearch;

  /// No description provided for @askThinkingStatus.
  ///
  /// In en, this message translates to:
  /// **'Digging through your library & catalog…'**
  String get askThinkingStatus;

  /// No description provided for @askStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get askStop;

  /// No description provided for @askCopyReply.
  ///
  /// In en, this message translates to:
  /// **'Copy reply'**
  String get askCopyReply;

  /// No description provided for @askCopied.
  ///
  /// In en, this message translates to:
  /// **'Reply copied'**
  String get askCopied;

  /// No description provided for @askRegenerate.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get askRegenerate;

  /// No description provided for @askJumpToLatest.
  ///
  /// In en, this message translates to:
  /// **'Jump to latest'**
  String get askJumpToLatest;

  /// No description provided for @askActionRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get askActionRetry;

  /// No description provided for @askProgressReadingProfile.
  ///
  /// In en, this message translates to:
  /// **'Checking your listening taste…'**
  String get askProgressReadingProfile;

  /// No description provided for @askProgressReadingPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Reading your playlist tracks…'**
  String get askProgressReadingPlaylist;

  /// No description provided for @askProgressSearchingCatalog.
  ///
  /// In en, this message translates to:
  /// **'Searching catalog & matches…'**
  String get askProgressSearchingCatalog;

  /// No description provided for @askProgressExploringSimilar.
  ///
  /// In en, this message translates to:
  /// **'Exploring related artists & sounds…'**
  String get askProgressExploringSimilar;

  /// No description provided for @askProgressBuildingProposal.
  ///
  /// In en, this message translates to:
  /// **'Putting your interactive cards together…'**
  String get askProgressBuildingProposal;

  /// No description provided for @askProgressFinalizing.
  ///
  /// In en, this message translates to:
  /// **'Wrapping up the reply…'**
  String get askProgressFinalizing;

  /// No description provided for @askGuidedExpandPlaylistTitle.
  ///
  /// In en, this message translates to:
  /// **'Expand a playlist'**
  String get askGuidedExpandPlaylistTitle;

  /// No description provided for @askGuidedExpandPlaylistPrompt.
  ///
  /// In en, this message translates to:
  /// **'Pick one of my local playlists and propose fresh matching tracks to expand it without duplicates.'**
  String get askGuidedExpandPlaylistPrompt;

  /// No description provided for @askExpandSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Expand a playlist'**
  String get askExpandSheetTitle;

  /// No description provided for @askExpandPickPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Playlist'**
  String get askExpandPickPlaylist;

  /// No description provided for @askExpandNoPlaylists.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have any local playlists yet.'**
  String get askExpandNoPlaylists;

  /// No description provided for @askExpandTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get askExpandTargetLabel;

  /// No description provided for @askExpandTargetAdd15.
  ///
  /// In en, this message translates to:
  /// **'+15 tracks'**
  String get askExpandTargetAdd15;

  /// No description provided for @askExpandTargetReach30.
  ///
  /// In en, this message translates to:
  /// **'Reach 30 tracks'**
  String get askExpandTargetReach30;

  /// No description provided for @askExpandTargetReach50.
  ///
  /// In en, this message translates to:
  /// **'Reach 50 tracks'**
  String get askExpandTargetReach50;

  /// No description provided for @askExpandMoodLabel.
  ///
  /// In en, this message translates to:
  /// **'Optional mood or direction'**
  String get askExpandMoodLabel;

  /// No description provided for @askExpandMoodHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. warmer late-night vibes, more upbeat…'**
  String get askExpandMoodHint;

  /// No description provided for @askExpandSubmit.
  ///
  /// In en, this message translates to:
  /// **'Propose new tracks'**
  String get askExpandSubmit;

  /// No description provided for @askExpandPromptAdd.
  ///
  /// In en, this message translates to:
  /// **'Expand my playlist \"{name}\" (id {id}) by adding {count} fitting new tracks without duplicates, and attach a playlist proposal card.'**
  String askExpandPromptAdd(String name, int id, int count);

  /// No description provided for @askExpandPromptReach.
  ///
  /// In en, this message translates to:
  /// **'Expand my playlist \"{name}\" (id {id}) up to {total} total tracks without duplicates, and attach a playlist proposal card.'**
  String askExpandPromptReach(String name, int id, int total);

  /// No description provided for @askExpandPromptMoodSuffix.
  ///
  /// In en, this message translates to:
  /// **' Direction: {mood}.'**
  String askExpandPromptMoodSuffix(String mood);

  /// No description provided for @askMixSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Build a tailored mix'**
  String get askMixSheetTitle;

  /// No description provided for @askMixVibeLabel.
  ///
  /// In en, this message translates to:
  /// **'Vibe'**
  String get askMixVibeLabel;

  /// No description provided for @askMixVibeChill.
  ///
  /// In en, this message translates to:
  /// **'Chill / Late-night'**
  String get askMixVibeChill;

  /// No description provided for @askMixVibeFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get askMixVibeFocus;

  /// No description provided for @askMixVibeEnergetic.
  ///
  /// In en, this message translates to:
  /// **'Energetic'**
  String get askMixVibeEnergetic;

  /// No description provided for @askMixVibeWorkout.
  ///
  /// In en, this message translates to:
  /// **'Workout'**
  String get askMixVibeWorkout;

  /// No description provided for @askMixVibeSurprise.
  ///
  /// In en, this message translates to:
  /// **'Surprise me'**
  String get askMixVibeSurprise;

  /// No description provided for @askMixLengthLabel.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get askMixLengthLabel;

  /// No description provided for @askMixSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Starting point'**
  String get askMixSourceLabel;

  /// No description provided for @askMixSourceTaste.
  ///
  /// In en, this message translates to:
  /// **'My listening'**
  String get askMixSourceTaste;

  /// No description provided for @askMixSourceNowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Now playing'**
  String get askMixSourceNowPlaying;

  /// No description provided for @askMixSourceDiscovery.
  ///
  /// In en, this message translates to:
  /// **'Fresh discoveries'**
  String get askMixSourceDiscovery;

  /// No description provided for @askMixSubmit.
  ///
  /// In en, this message translates to:
  /// **'Generate mix'**
  String get askMixSubmit;

  /// No description provided for @askTailoredMixPrompt.
  ///
  /// In en, this message translates to:
  /// **'Put together a {count}-track mix with a \"{vibe}\" vibe starting from \"{source}\", and attach the interactive mix card.'**
  String askTailoredMixPrompt(int count, String vibe, String source);

  /// No description provided for @askFollowUpExpand40.
  ///
  /// In en, this message translates to:
  /// **'Expand to 40 tracks'**
  String get askFollowUpExpand40;

  /// No description provided for @askFollowUpExpand40Prompt.
  ///
  /// In en, this message translates to:
  /// **'Expand the mix \"{title}\" up to 40 tracks while keeping the same vibe, and attach the updated mix card.'**
  String askFollowUpExpand40Prompt(String title);

  /// No description provided for @askFollowUpCalmer.
  ///
  /// In en, this message translates to:
  /// **'Make it calmer'**
  String get askFollowUpCalmer;

  /// No description provided for @askFollowUpCalmerPrompt.
  ///
  /// In en, this message translates to:
  /// **'Give me a calmer, warmer version of this mix as an interactive mix card.'**
  String get askFollowUpCalmerPrompt;

  /// No description provided for @askFollowUpEnergetic.
  ///
  /// In en, this message translates to:
  /// **'More energetic'**
  String get askFollowUpEnergetic;

  /// No description provided for @askFollowUpEnergeticPrompt.
  ///
  /// In en, this message translates to:
  /// **'Give me a higher-energy twist on these recommendations with an interactive mix card.'**
  String get askFollowUpEnergeticPrompt;

  /// No description provided for @askFollowUpAddMore15.
  ///
  /// In en, this message translates to:
  /// **'Add 15 more'**
  String get askFollowUpAddMore15;

  /// No description provided for @askFollowUpAddMore15Prompt.
  ///
  /// In en, this message translates to:
  /// **'Propose 15 more fitting tracks to add to \"{name}\" without duplicating the tracks already suggested.'**
  String askFollowUpAddMore15Prompt(String name);

  /// No description provided for @askFollowUpMixArtists.
  ///
  /// In en, this message translates to:
  /// **'Mix with these artists'**
  String get askFollowUpMixArtists;

  /// No description provided for @askFollowUpMixArtistsPrompt.
  ///
  /// In en, this message translates to:
  /// **'Create a 20-track mix blending the artists you just suggested and attach the interactive mix card.'**
  String get askFollowUpMixArtistsPrompt;

  /// No description provided for @askFollowUpBestAlbums.
  ///
  /// In en, this message translates to:
  /// **'Their best albums'**
  String get askFollowUpBestAlbums;

  /// No description provided for @askFollowUpBestAlbumsPrompt.
  ///
  /// In en, this message translates to:
  /// **'Show me the essential albums by the artists you just suggested in interactive album cards.'**
  String get askFollowUpBestAlbumsPrompt;

  /// No description provided for @askFollowUpSimilarArtists.
  ///
  /// In en, this message translates to:
  /// **'Similar artists'**
  String get askFollowUpSimilarArtists;

  /// No description provided for @askFollowUpSimilarArtistsPrompt.
  ///
  /// In en, this message translates to:
  /// **'Recommend 5 similar artists in interactive artist cards.'**
  String get askFollowUpSimilarArtistsPrompt;

  /// No description provided for @askFollowUpTurnIntoMix.
  ///
  /// In en, this message translates to:
  /// **'Turn into a mix'**
  String get askFollowUpTurnIntoMix;

  /// No description provided for @askFollowUpTurnIntoMixPrompt.
  ///
  /// In en, this message translates to:
  /// **'Turn these picks into a 20-track playable mix card with complementary songs.'**
  String get askFollowUpTurnIntoMixPrompt;

  /// No description provided for @askFollowUpMixThisMood.
  ///
  /// In en, this message translates to:
  /// **'Mix for this mood'**
  String get askFollowUpMixThisMood;

  /// No description provided for @askFollowUpMixThisMoodPrompt.
  ///
  /// In en, this message translates to:
  /// **'Build a 20-track interactive mix matching my listening profile described above.'**
  String get askFollowUpMixThisMoodPrompt;

  /// No description provided for @askFollowUpMorePodcasts.
  ///
  /// In en, this message translates to:
  /// **'More like this'**
  String get askFollowUpMorePodcasts;

  /// No description provided for @askFollowUpMorePodcastsPrompt.
  ///
  /// In en, this message translates to:
  /// **'Find more podcasts or episodes with a similar theme and present them as interactive cards.'**
  String get askFollowUpMorePodcastsPrompt;

  /// No description provided for @askClearHistoryConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear all conversations?'**
  String get askClearHistoryConfirmTitle;

  /// No description provided for @askClearHistoryConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This will permanently remove your Ask chat history on this device.'**
  String get askClearHistoryConfirmBody;

  /// No description provided for @askRemoveTrackFromCard.
  ///
  /// In en, this message translates to:
  /// **'Remove track'**
  String get askRemoveTrackFromCard;

  /// No description provided for @askContextExpandPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Expand with Ask'**
  String get askContextExpandPlaylist;

  /// No description provided for @askContextSimilarArtists.
  ///
  /// In en, this message translates to:
  /// **'Ask Sonora for similar'**
  String get askContextSimilarArtists;

  /// No description provided for @askContextSimilarArtistPrompt.
  ///
  /// In en, this message translates to:
  /// **'Recommend 5 artists similar to {artist} and build a 15-track mix in the same vibe, attaching interactive artist and mix cards.'**
  String askContextSimilarArtistPrompt(String artist);

  /// No description provided for @askContextSimilarSongs.
  ///
  /// In en, this message translates to:
  /// **'Ask Sonora for similar'**
  String get askContextSimilarSongs;

  /// No description provided for @askContextSimilarSongPrompt.
  ///
  /// In en, this message translates to:
  /// **'Build a 15-track mix inspired by \"{title}\" by {artist}, with tracks that match its mood and style, and attach the interactive mix card.'**
  String askContextSimilarSongPrompt(String title, String artist);

  /// No description provided for @askContextSimilarSongPromptNoArtist.
  ///
  /// In en, this message translates to:
  /// **'Build a 15-track mix inspired by \"{title}\" with songs that match its mood and style, and attach the interactive mix card.'**
  String askContextSimilarSongPromptNoArtist(String title);

  /// No description provided for @aaForYouSubtitle.
  ///
  /// In en, this message translates to:
  /// **'For you'**
  String get aaForYouSubtitle;

  /// No description provided for @aaYourMusicSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your music'**
  String get aaYourMusicSubtitle;

  /// No description provided for @aaExploreSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Discover new music'**
  String get aaExploreSubtitle;

  /// No description provided for @aaDownloadsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Offline music'**
  String get aaDownloadsSubtitle;

  /// No description provided for @aaContinueListening.
  ///
  /// In en, this message translates to:
  /// **'Continue listening'**
  String get aaContinueListening;

  /// No description provided for @aaPulseAndMixes.
  ///
  /// In en, this message translates to:
  /// **'Pulse Drops & Smart Mixes'**
  String get aaPulseAndMixes;

  /// No description provided for @aaMoodsForDrive.
  ///
  /// In en, this message translates to:
  /// **'Moods for your drive'**
  String get aaMoodsForDrive;

  /// No description provided for @aaSavedEpisodes.
  ///
  /// In en, this message translates to:
  /// **'Saved episodes'**
  String get aaSavedEpisodes;

  /// No description provided for @aaSavedEpisodesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your bookmarked episodes'**
  String get aaSavedEpisodesSubtitle;

  /// No description provided for @aaPodcastsAndEpisodes.
  ///
  /// In en, this message translates to:
  /// **'Podcasts & Episodes'**
  String get aaPodcastsAndEpisodes;

  /// No description provided for @aaSubscribedPodcasts.
  ///
  /// In en, this message translates to:
  /// **'Subscribed podcasts'**
  String get aaSubscribedPodcasts;

  /// No description provided for @aaDownloadedAlbums.
  ///
  /// In en, this message translates to:
  /// **'Downloaded albums'**
  String get aaDownloadedAlbums;

  /// No description provided for @aaDownloadedPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Downloaded playlists'**
  String get aaDownloadedPlaylists;

  /// No description provided for @aaDownloadedPodcasts.
  ///
  /// In en, this message translates to:
  /// **'Downloaded podcasts'**
  String get aaDownloadedPodcasts;

  /// No description provided for @aaDownloadedTracks.
  ///
  /// In en, this message translates to:
  /// **'Downloaded tracks'**
  String get aaDownloadedTracks;

  /// No description provided for @aaSingleTracks.
  ///
  /// In en, this message translates to:
  /// **'Singles'**
  String get aaSingleTracks;

  /// No description provided for @aaLocalLibraryMatches.
  ///
  /// In en, this message translates to:
  /// **'In your library'**
  String get aaLocalLibraryMatches;

  /// No description provided for @aaOfflineExploreTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get aaOfflineExploreTitle;

  /// No description provided for @aaOfflineExploreSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Open Downloads to play saved music'**
  String get aaOfflineExploreSubtitle;

  /// No description provided for @aaLinkedSourceSpotify.
  ///
  /// In en, this message translates to:
  /// **'Spotify'**
  String get aaLinkedSourceSpotify;

  /// No description provided for @aaLinkedSourceYoutube.
  ///
  /// In en, this message translates to:
  /// **'YouTube'**
  String get aaLinkedSourceYoutube;

  /// No description provided for @aaLocalPlaylistSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Local playlist'**
  String get aaLocalPlaylistSubtitle;

  /// No description provided for @aaLikedPlaylistSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Liked playlist'**
  String get aaLikedPlaylistSubtitle;

  /// No description provided for @aaPulseDropSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sonora Pulse Drop'**
  String get aaPulseDropSubtitle;

  /// No description provided for @aaAskMixSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sonora Ask Mix'**
  String get aaAskMixSubtitle;

  /// No description provided for @aaShuffleOn.
  ///
  /// In en, this message translates to:
  /// **'Shuffle on'**
  String get aaShuffleOn;

  /// No description provided for @aaRepeatAll.
  ///
  /// In en, this message translates to:
  /// **'Repeat all'**
  String get aaRepeatAll;

  /// No description provided for @aaRepeatOne.
  ///
  /// In en, this message translates to:
  /// **'Repeat one'**
  String get aaRepeatOne;

  /// No description provided for @aaLike.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get aaLike;

  /// No description provided for @aaUnlike.
  ///
  /// In en, this message translates to:
  /// **'Unlike'**
  String get aaUnlike;

  /// No description provided for @aaStartRadio.
  ///
  /// In en, this message translates to:
  /// **'Start radio'**
  String get aaStartRadio;

  /// No description provided for @aaRewind10.
  ///
  /// In en, this message translates to:
  /// **'Rewind 10s'**
  String get aaRewind10;

  /// No description provided for @aaForward30.
  ///
  /// In en, this message translates to:
  /// **'Forward 30s'**
  String get aaForward30;

  /// No description provided for @aaSaveEpisode.
  ///
  /// In en, this message translates to:
  /// **'Save episode'**
  String get aaSaveEpisode;

  /// No description provided for @aaUnsaveEpisode.
  ///
  /// In en, this message translates to:
  /// **'Remove saved episode'**
  String get aaUnsaveEpisode;

  /// No description provided for @aaPlaybackSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed {rate}x'**
  String aaPlaybackSpeed(String rate);

  /// No description provided for @aaErrorOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get aaErrorOffline;

  /// No description provided for @aaErrorPlaybackFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to play this track'**
  String get aaErrorPlaybackFailed;

  /// No description provided for @trayPlaying.
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get trayPlaying;

  /// No description provided for @trayPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get trayPaused;

  /// No description provided for @trayEpisode.
  ///
  /// In en, this message translates to:
  /// **'Episode'**
  String get trayEpisode;

  /// No description provided for @trayNothingPlaying.
  ///
  /// In en, this message translates to:
  /// **'Nothing playing'**
  String get trayNothingPlaying;

  /// No description provided for @trayPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get trayPlay;

  /// No description provided for @trayPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get trayPause;

  /// No description provided for @trayPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get trayPrevious;

  /// No description provided for @trayNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get trayNext;

  /// No description provided for @trayLikeTrack.
  ///
  /// In en, this message translates to:
  /// **'Like track'**
  String get trayLikeTrack;

  /// No description provided for @traySaveEpisode.
  ///
  /// In en, this message translates to:
  /// **'Save episode'**
  String get traySaveEpisode;

  /// No description provided for @trayRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get trayRepeat;

  /// No description provided for @trayUpNext.
  ///
  /// In en, this message translates to:
  /// **'Up Next'**
  String get trayUpNext;

  /// No description provided for @traySleepOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get traySleepOff;

  /// No description provided for @traySleepEndOfTrack.
  ///
  /// In en, this message translates to:
  /// **'End of track'**
  String get traySleepEndOfTrack;

  /// No description provided for @traySleepMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String traySleepMinutes(int minutes);

  /// No description provided for @trayVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get trayVolume;

  /// No description provided for @trayMute.
  ///
  /// In en, this message translates to:
  /// **'Mute audio'**
  String get trayMute;

  /// No description provided for @trayQuickOpen.
  ///
  /// In en, this message translates to:
  /// **'Go to'**
  String get trayQuickOpen;

  /// No description provided for @trayShowWindow.
  ///
  /// In en, this message translates to:
  /// **'Show Sonora'**
  String get trayShowWindow;

  /// No description provided for @trayHideWindow.
  ///
  /// In en, this message translates to:
  /// **'Hide to tray'**
  String get trayHideWindow;

  /// No description provided for @trayQuit.
  ///
  /// In en, this message translates to:
  /// **'Quit Sonora'**
  String get trayQuit;

  /// No description provided for @trayResumeLast.
  ///
  /// In en, this message translates to:
  /// **'Resume playback'**
  String get trayResumeLast;

  /// No description provided for @trayShuffleLiked.
  ///
  /// In en, this message translates to:
  /// **'Shuffle liked songs'**
  String get trayShuffleLiked;

  /// No description provided for @navYtMusic.
  ///
  /// In en, this message translates to:
  /// **'YT Music'**
  String get navYtMusic;

  /// No description provided for @ytmLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'YouTube Music'**
  String get ytmLibraryTitle;

  /// No description provided for @ytmSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect your YouTube Music library'**
  String get ytmSignInTitle;

  /// No description provided for @ytmSignInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your Google account to browse your playlists, liked songs, albums, followed artists, and podcasts, and sync changes back to YouTube Music.'**
  String get ytmSignInSubtitle;

  /// No description provided for @ytmAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get ytmAll;

  /// No description provided for @ytmFilterHint.
  ///
  /// In en, this message translates to:
  /// **'Filter library…'**
  String get ytmFilterHint;

  /// No description provided for @ytmSortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get ytmSortBy;

  /// No description provided for @ytmEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get ytmEmptyTitle;

  /// No description provided for @ytmEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Items you save or create on YouTube Music will appear here.'**
  String get ytmEmptySubtitle;

  /// No description provided for @ytmLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get ytmLoadMore;

  /// No description provided for @ytmRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get ytmRefresh;

  /// No description provided for @ytmNewPlaylist.
  ///
  /// In en, this message translates to:
  /// **'New playlist'**
  String get ytmNewPlaylist;

  /// No description provided for @ytmCreatePlaylistTitle.
  ///
  /// In en, this message translates to:
  /// **'New YouTube Music playlist'**
  String get ytmCreatePlaylistTitle;

  /// No description provided for @ytmPlaylistNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Playlist name'**
  String get ytmPlaylistNameLabel;

  /// No description provided for @ytmPlaylistDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get ytmPlaylistDescriptionLabel;

  /// No description provided for @ytmPlaylistPrivacyLabel.
  ///
  /// In en, this message translates to:
  /// **'Visibility'**
  String get ytmPlaylistPrivacyLabel;

  /// No description provided for @ytmPrivacyPrivate.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get ytmPrivacyPrivate;

  /// No description provided for @ytmPrivacyUnlisted.
  ///
  /// In en, this message translates to:
  /// **'Unlisted'**
  String get ytmPrivacyUnlisted;

  /// No description provided for @ytmPrivacyPublic.
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get ytmPrivacyPublic;

  /// No description provided for @ytmRenamePlaylist.
  ///
  /// In en, this message translates to:
  /// **'Rename YT Music playlist'**
  String get ytmRenamePlaylist;

  /// No description provided for @ytmEditPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Edit YT Music playlist'**
  String get ytmEditPlaylist;

  /// No description provided for @ytmDeletePlaylist.
  ///
  /// In en, this message translates to:
  /// **'Delete YT Music playlist'**
  String get ytmDeletePlaylist;

  /// No description provided for @ytmDeletePlaylistConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this playlist from YouTube Music? This cannot be undone.'**
  String get ytmDeletePlaylistConfirm;

  /// No description provided for @ytmAddToPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Add to YT Music playlist'**
  String get ytmAddToPlaylist;

  /// No description provided for @ytmRemoveFromPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Remove from YT Music playlist'**
  String get ytmRemoveFromPlaylist;

  /// No description provided for @ytmRemoveFromHistory.
  ///
  /// In en, this message translates to:
  /// **'Remove from YT Music history'**
  String get ytmRemoveFromHistory;

  /// No description provided for @ytmSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'YouTube Music'**
  String get ytmSectionTitle;

  /// No description provided for @ytmLikeSong.
  ///
  /// In en, this message translates to:
  /// **'Like on YT Music'**
  String get ytmLikeSong;

  /// No description provided for @ytmRemoveLike.
  ///
  /// In en, this message translates to:
  /// **'Remove like on YT Music'**
  String get ytmRemoveLike;

  /// No description provided for @ytmSubscribeArtist.
  ///
  /// In en, this message translates to:
  /// **'Subscribe on YT Music'**
  String get ytmSubscribeArtist;

  /// No description provided for @ytmUnsubscribeArtist.
  ///
  /// In en, this message translates to:
  /// **'Unsubscribe on YT Music'**
  String get ytmUnsubscribeArtist;

  /// No description provided for @ytmSaveAlbum.
  ///
  /// In en, this message translates to:
  /// **'Save album to YT Music library'**
  String get ytmSaveAlbum;

  /// No description provided for @ytmRemoveAlbum.
  ///
  /// In en, this message translates to:
  /// **'Remove album from YT Music library'**
  String get ytmRemoveAlbum;

  /// No description provided for @ytmSavePlaylist.
  ///
  /// In en, this message translates to:
  /// **'Save playlist to YT Music library'**
  String get ytmSavePlaylist;

  /// No description provided for @ytmRemovePlaylist.
  ///
  /// In en, this message translates to:
  /// **'Remove playlist from YT Music library'**
  String get ytmRemovePlaylist;

  /// No description provided for @ytmSavePodcast.
  ///
  /// In en, this message translates to:
  /// **'Save podcast to YT Music library'**
  String get ytmSavePodcast;

  /// No description provided for @ytmRemovePodcast.
  ///
  /// In en, this message translates to:
  /// **'Remove podcast from YT Music library'**
  String get ytmRemovePodcast;

  /// No description provided for @ytmActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to update YouTube Music library'**
  String get ytmActionFailed;

  /// No description provided for @ytmSongLiked.
  ///
  /// In en, this message translates to:
  /// **'Liked on YouTube Music'**
  String get ytmSongLiked;

  /// No description provided for @ytmSongUnliked.
  ///
  /// In en, this message translates to:
  /// **'Like removed from YouTube Music'**
  String get ytmSongUnliked;

  /// No description provided for @ytmArtistSubscribed.
  ///
  /// In en, this message translates to:
  /// **'Subscribed on YouTube Music'**
  String get ytmArtistSubscribed;

  /// No description provided for @ytmArtistUnsubscribed.
  ///
  /// In en, this message translates to:
  /// **'Unsubscribed from YouTube Music'**
  String get ytmArtistUnsubscribed;

  /// No description provided for @ytmSavedToLibrary.
  ///
  /// In en, this message translates to:
  /// **'Saved to YouTube Music library'**
  String get ytmSavedToLibrary;

  /// No description provided for @ytmRemovedFromLibrary.
  ///
  /// In en, this message translates to:
  /// **'Removed from YouTube Music library'**
  String get ytmRemovedFromLibrary;

  /// No description provided for @ytmPlaylistCreated.
  ///
  /// In en, this message translates to:
  /// **'YT Music playlist created'**
  String get ytmPlaylistCreated;

  /// No description provided for @ytmPlaylistRenamed.
  ///
  /// In en, this message translates to:
  /// **'YT Music playlist renamed'**
  String get ytmPlaylistRenamed;

  /// No description provided for @ytmPlaylistUpdated.
  ///
  /// In en, this message translates to:
  /// **'YT Music playlist updated'**
  String get ytmPlaylistUpdated;

  /// No description provided for @ytmPlaylistDeleted.
  ///
  /// In en, this message translates to:
  /// **'YT Music playlist deleted'**
  String get ytmPlaylistDeleted;

  /// No description provided for @ytmAddedToPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Added to YT Music playlist'**
  String get ytmAddedToPlaylist;

  /// No description provided for @ytmRemovedFromPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Removed from YT Music playlist'**
  String get ytmRemovedFromPlaylist;

  /// No description provided for @ytmRemovedFromHistory.
  ///
  /// In en, this message translates to:
  /// **'Removed from YT Music history'**
  String get ytmRemovedFromHistory;

  /// No description provided for @aaYtmLibrarySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your YouTube Music library'**
  String get aaYtmLibrarySubtitle;

  /// No description provided for @aaYtmLikedSongsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Liked on YouTube Music'**
  String get aaYtmLikedSongsSubtitle;

  /// No description provided for @suggestedSongs.
  ///
  /// In en, this message translates to:
  /// **'Suggested songs'**
  String get suggestedSongs;

  /// No description provided for @suggestedSongsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No suggestions available right now'**
  String get suggestedSongsEmpty;

  /// No description provided for @removeFromHistory.
  ///
  /// In en, this message translates to:
  /// **'Remove from history'**
  String get removeFromHistory;

  /// No description provided for @removedFromHistory.
  ///
  /// In en, this message translates to:
  /// **'Removed from history'**
  String get removedFromHistory;

  /// No description provided for @removedItemsFromHistory.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item removed from history} other{{count} items removed from history}}'**
  String removedItemsFromHistory(int count);

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @selectItems.
  ///
  /// In en, this message translates to:
  /// **'Select items'**
  String get selectItems;

  /// No description provided for @selectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String selectedCount(int count);

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @deselectAll.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get deselectAll;

  /// No description provided for @historyCountTotal.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{1 item in history} other{{total} items in history}}'**
  String historyCountTotal(int total);

  /// No description provided for @historyShowingOf.
  ///
  /// In en, this message translates to:
  /// **'Showing {shown} of {total}'**
  String historyShowingOf(int shown, int total);

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @historyToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get historyToday;

  /// No description provided for @historyYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get historyYesterday;

  /// No description provided for @historyLast7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get historyLast7Days;

  /// No description provided for @historyThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get historyThisMonth;

  /// No description provided for @clearHistoryLastHour.
  ///
  /// In en, this message translates to:
  /// **'Last hour'**
  String get clearHistoryLastHour;

  /// No description provided for @clearHistoryLast24Hours.
  ///
  /// In en, this message translates to:
  /// **'Last 24 hours'**
  String get clearHistoryLast24Hours;

  /// No description provided for @clearHistoryLast7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get clearHistoryLast7Days;

  /// No description provided for @clearHistoryAll.
  ///
  /// In en, this message translates to:
  /// **'All history ({count})'**
  String clearHistoryAll(int count);

  /// No description provided for @librarySourceLocal.
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get librarySourceLocal;

  /// No description provided for @profileAndSettings.
  ///
  /// In en, this message translates to:
  /// **'Profile & Settings'**
  String get profileAndSettings;

  /// No description provided for @profileGuestLabel.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get profileGuestLabel;

  /// No description provided for @accountGuestHint.
  ///
  /// In en, this message translates to:
  /// **'Sign in to sync your YouTube Music library'**
  String get accountGuestHint;

  /// No description provided for @statsHourlyDistribution.
  ///
  /// In en, this message translates to:
  /// **'Hourly distribution (24h)'**
  String get statsHourlyDistribution;

  /// No description provided for @statsWeeklyDistribution.
  ///
  /// In en, this message translates to:
  /// **'Weekly distribution'**
  String get statsWeeklyDistribution;

  /// No description provided for @statsPeriod7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get statsPeriod7Days;

  /// No description provided for @statsPeriod30Days.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get statsPeriod30Days;

  /// No description provided for @statsPeriodThisYear.
  ///
  /// In en, this message translates to:
  /// **'This year'**
  String get statsPeriodThisYear;

  /// No description provided for @statsPeriodAllTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get statsPeriodAllTime;

  /// No description provided for @statsNoDataForPeriod.
  ///
  /// In en, this message translates to:
  /// **'No listening activity in this period'**
  String get statsNoDataForPeriod;

  /// No description provided for @statsNoDataForPeriodHint.
  ///
  /// In en, this message translates to:
  /// **'Try selecting a wider period above.'**
  String get statsNoDataForPeriodHint;

  /// No description provided for @statsTotalPlays.
  ///
  /// In en, this message translates to:
  /// **'Plays'**
  String get statsTotalPlays;

  /// No description provided for @statsUniqueTracks.
  ///
  /// In en, this message translates to:
  /// **'Tracks'**
  String get statsUniqueTracks;

  /// No description provided for @statsUniqueArtists.
  ///
  /// In en, this message translates to:
  /// **'Artists'**
  String get statsUniqueArtists;

  /// No description provided for @statsActiveDays.
  ///
  /// In en, this message translates to:
  /// **'Active days'**
  String get statsActiveDays;

  /// No description provided for @statsActivityDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily activity'**
  String get statsActivityDaily;

  /// No description provided for @statsActivityMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly activity'**
  String get statsActivityMonthly;

  /// No description provided for @statsHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String statsHoursMinutes(int hours, int minutes);

  /// No description provided for @statsInsightYearBadge.
  ///
  /// In en, this message translates to:
  /// **'Wrapped {year}'**
  String statsInsightYearBadge(int year);

  /// No description provided for @viewSongCredits.
  ///
  /// In en, this message translates to:
  /// **'View song credits'**
  String get viewSongCredits;

  /// No description provided for @songCredits.
  ///
  /// In en, this message translates to:
  /// **'Song credits'**
  String get songCredits;

  /// No description provided for @songCreditsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No credits available for this track'**
  String get songCreditsUnavailable;

  /// No description provided for @songCreditsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load song credits'**
  String get songCreditsLoadFailed;

  /// No description provided for @retryFailedDownloads.
  ///
  /// In en, this message translates to:
  /// **'Retry failed'**
  String get retryFailedDownloads;

  /// No description provided for @searchDownloadsHint.
  ///
  /// In en, this message translates to:
  /// **'Search downloads...'**
  String get searchDownloadsHint;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @downloadsStorageBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get downloadsStorageBreakdown;

  /// No description provided for @openDownloadFolder.
  ///
  /// In en, this message translates to:
  /// **'Open download folder'**
  String get openDownloadFolder;

  /// No description provided for @episodeCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 episode} other{{count} episodes}}'**
  String episodeCount(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
