import 'dart:convert';

import 'grounded_llm_result.dart';

/// Closed action identifiers supported by the managed Cloudflare proxy and
/// DeepSeek client routing.
enum AskActionKind {
  chat('chat'),
  mixIntent('mix_intent'),
  searchIntent('search_intent'),
  trackInsights('track_insights'),
  lyricsTranslate('lyrics_translate'),
  wrapped('wrapped'),
  spotifyMatch('spotify_match'),
  pulseDrop('pulse_drop');

  const AskActionKind(this.wireName);

  final String wireName;
}

/// Active backend resolution mode for Sonora Ask.
enum AskBackendMode { proxy, byok, unconfigured }

/// Quota snapshot for the current device/install.
class AskQuotaInfo {
  const AskQuotaInfo({
    required this.remaining,
    required this.limit,
    this.resetAt,
    this.isUnlimited = false,
    this.isConfigured = true,
  });

  factory AskQuotaInfo.unlimited() => const AskQuotaInfo(
    remaining: -1,
    limit: -1,
    isUnlimited: true,
    isConfigured: true,
  );

  factory AskQuotaInfo.unconfigured() => const AskQuotaInfo(
    remaining: 0,
    limit: 0,
    isUnlimited: false,
    isConfigured: false,
  );

  final int remaining;
  final int limit;
  final DateTime? resetAt;
  final bool isUnlimited;
  final bool isConfigured;

  bool get isExhausted => !isUnlimited && isConfigured && remaining <= 0;
}

/// A tool call emitted by the model during Function Calling.
class AskToolCall {
  const AskToolCall({
    required this.id,
    required this.name,
    required this.arguments,
  });

  final String id;
  final String name;
  final Map<String, dynamic> arguments;

  Map<String, dynamic> toOpenAiJson() => {
    'id': id,
    'type': 'function',
    'function': {'name': name, 'arguments': jsonEncode(arguments)},
  };
}

/// Result returned from local/catalog tool execution back to the model.
class AskToolResult {
  const AskToolResult({
    required this.toolCallId,
    required this.name,
    required this.contentJson,
    this.isError = false,
  });

  final String toolCallId;
  final String name;
  final String contentJson;
  final bool isError;
}

/// Grounded playable track reference returned by tools and shown in Ask cards.
class AskTrackRef {
  const AskTrackRef({
    required this.videoId,
    required this.title,
    required this.artist,
    this.artistsJson,
    this.artistId,
    this.albumId,
    this.albumName,
    this.durationSec,
    this.thumbnailUrl,
    this.isExplicit = false,
    this.isVideo = false,
  });

  factory AskTrackRef.fromJson(Map<String, dynamic> json) {
    return AskTrackRef(
      videoId: json['videoId']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      artist: json['artist']?.toString() ?? '',
      artistsJson: json['artistsJson']?.toString(),
      artistId: json['artistId']?.toString(),
      albumId: json['albumId']?.toString(),
      albumName: json['albumName']?.toString(),
      durationSec: (json['durationSec'] as num?)?.toInt(),
      thumbnailUrl: json['thumbnailUrl']?.toString(),
      isExplicit: json['isExplicit'] == true,
      isVideo: json['isVideo'] == true,
    );
  }

  final String videoId;
  final String title;
  final String artist;
  final String? artistsJson;
  final String? artistId;
  final String? albumId;
  final String? albumName;
  final int? durationSec;
  final String? thumbnailUrl;
  final bool isExplicit;
  final bool isVideo;

  Map<String, dynamic> toJson() => {
    'videoId': videoId,
    'title': title,
    'artist': artist,
    if (artistsJson != null) 'artistsJson': artistsJson,
    if (artistId != null) 'artistId': artistId,
    if (albumId != null) 'albumId': albumId,
    if (albumName != null) 'albumName': albumName,
    if (durationSec != null) 'durationSec': durationSec,
    if (thumbnailUrl != null) 'thumbnailUrl': thumbnailUrl,
    'isExplicit': isExplicit,
    if (isVideo) 'isVideo': true,
  };
}

/// Grounded artist reference returned by tools and shown in Ask discovery cards.
class AskArtistRef {
  const AskArtistRef({
    required this.artistId,
    required this.name,
    this.thumbnailUrl,
    this.monthlyListeners,
    this.reason,
  });

  factory AskArtistRef.fromJson(Map<String, dynamic> json) {
    return AskArtistRef(
      artistId: json['artistId']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      thumbnailUrl: json['thumbnailUrl']?.toString(),
      monthlyListeners: json['monthlyListeners']?.toString(),
      reason: json['reason']?.toString(),
    );
  }

  final String artistId;
  final String name;
  final String? thumbnailUrl;
  final String? monthlyListeners;
  final String? reason;

  Map<String, dynamic> toJson() => {
    'artistId': artistId,
    'name': name,
    if (thumbnailUrl != null) 'thumbnailUrl': thumbnailUrl,
    if (monthlyListeners != null) 'monthlyListeners': monthlyListeners,
    if (reason != null) 'reason': reason,
  };
}

/// Grounded album reference returned by tools and shown in Ask cards.
class AskAlbumRef {
  const AskAlbumRef({
    required this.albumId,
    required this.name,
    required this.artist,
    this.artistId,
    this.thumbnailUrl,
    this.year,
  });

  factory AskAlbumRef.fromJson(Map<String, dynamic> json) {
    return AskAlbumRef(
      albumId: json['albumId']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      artist: json['artist']?.toString() ?? '',
      artistId: json['artistId']?.toString(),
      thumbnailUrl: json['thumbnailUrl']?.toString(),
      year: (json['year'] as num?)?.toInt(),
    );
  }

  final String albumId;
  final String name;
  final String artist;
  final String? artistId;
  final String? thumbnailUrl;
  final int? year;

  Map<String, dynamic> toJson() => {
    'albumId': albumId,
    'name': name,
    'artist': artist,
    if (artistId != null) 'artistId': artistId,
    if (thumbnailUrl != null) 'thumbnailUrl': thumbnailUrl,
    if (year != null) 'year': year,
  };
}

/// Grounded catalog or local playlist reference shown in Ask cards.
class AskPlaylistRef {
  const AskPlaylistRef({
    this.playlistId,
    this.localPlaylistId,
    required this.name,
    this.artist,
    this.thumbnailUrl,
  });

  factory AskPlaylistRef.fromJson(Map<String, dynamic> json) {
    return AskPlaylistRef(
      playlistId: json['playlistId']?.toString(),
      localPlaylistId: (json['localPlaylistId'] as num?)?.toInt(),
      name: json['name']?.toString() ?? '',
      artist: json['artist']?.toString(),
      thumbnailUrl: json['thumbnailUrl']?.toString(),
    );
  }

  final String? playlistId;
  final int? localPlaylistId;
  final String name;
  final String? artist;
  final String? thumbnailUrl;

  bool get isLocal => localPlaylistId != null;

  bool get hasId =>
      localPlaylistId != null || (playlistId != null && playlistId!.isNotEmpty);

  Map<String, dynamic> toJson() => {
    if (playlistId != null) 'playlistId': playlistId,
    if (localPlaylistId != null) 'localPlaylistId': localPlaylistId,
    'name': name,
    if (artist != null) 'artist': artist,
    if (thumbnailUrl != null) 'thumbnailUrl': thumbnailUrl,
  };
}

/// Grounded podcast reference shown in Ask cards.
class AskPodcastRef {
  const AskPodcastRef({
    required this.browseId,
    required this.name,
    this.author,
    this.thumbnailUrl,
  });

  factory AskPodcastRef.fromJson(Map<String, dynamic> json) {
    return AskPodcastRef(
      browseId: json['browseId']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      author: json['author']?.toString(),
      thumbnailUrl: json['thumbnailUrl']?.toString(),
    );
  }

  final String browseId;
  final String name;
  final String? author;
  final String? thumbnailUrl;

  Map<String, dynamic> toJson() => {
    'browseId': browseId,
    'name': name,
    if (author != null) 'author': author,
    if (thumbnailUrl != null) 'thumbnailUrl': thumbnailUrl,
  };
}

/// Grounded podcast episode reference shown in Ask cards.
class AskEpisodeRef {
  const AskEpisodeRef({
    required this.videoId,
    required this.name,
    this.podcastName,
    this.podcastBrowseId,
    this.thumbnailUrl,
    this.date,
  });

  factory AskEpisodeRef.fromJson(Map<String, dynamic> json) {
    return AskEpisodeRef(
      videoId: json['videoId']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      podcastName: json['podcastName']?.toString(),
      podcastBrowseId: json['podcastBrowseId']?.toString(),
      thumbnailUrl: json['thumbnailUrl']?.toString(),
      date: json['date']?.toString(),
    );
  }

  final String videoId;
  final String name;
  final String? podcastName;
  final String? podcastBrowseId;
  final String? thumbnailUrl;
  final String? date;

  Map<String, dynamic> toJson() => {
    'videoId': videoId,
    'name': name,
    if (podcastName != null) 'podcastName': podcastName,
    if (podcastBrowseId != null) 'podcastBrowseId': podcastBrowseId,
    if (thumbnailUrl != null) 'thumbnailUrl': thumbnailUrl,
    if (date != null) 'date': date,
  };
}

/// Interactive rich attachment embedded inside an assistant chat message.
sealed class AskAttachment {
  const AskAttachment();

  String get type;

  Map<String, dynamic> toJson();

  static AskAttachment? fromJson(Map<String, dynamic> json) {
    final type = json['type']?.toString();
    switch (type) {
      case 'mix':
        return AskMixAttachment.fromJson(json);
      case 'tracks':
        return AskTracksAttachment.fromJson(json);
      case 'artists':
        return AskArtistsAttachment.fromJson(json);
      case 'albums':
        return AskAlbumsAttachment.fromJson(json);
      case 'playlists':
        return AskPlaylistsAttachment.fromJson(json);
      case 'podcasts':
        return AskPodcastsAttachment.fromJson(json);
      case 'episodes':
        return AskEpisodesAttachment.fromJson(json);
      case 'insights':
        return AskInsightsAttachment.fromJson(json);
      case 'playlist_write':
        return AskPlaylistWriteProposal.fromJson(json);
      default:
        return null;
    }
  }

  static List<AskAttachment> decodeList(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((e) => AskAttachment.fromJson(Map<String, dynamic>.from(e)))
          .whereType<AskAttachment>()
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  static String? encodeList(List<AskAttachment> attachments) {
    if (attachments.isEmpty) return null;
    return jsonEncode(attachments.map((e) => e.toJson()).toList());
  }
}

class AskMixAttachment extends AskAttachment {
  const AskMixAttachment({
    required this.title,
    this.subtitle,
    required this.tracks,
    this.savedPlaylistId,
  });

  factory AskMixAttachment.fromJson(Map<String, dynamic> json) {
    final rawTracks = json['tracks'];
    final tracks = rawTracks is List
        ? rawTracks
              .whereType<Map>()
              .map((e) => AskTrackRef.fromJson(Map<String, dynamic>.from(e)))
              .where((t) => t.videoId.isNotEmpty)
              .toList(growable: false)
        : const <AskTrackRef>[];
    return AskMixAttachment(
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString(),
      tracks: tracks,
      savedPlaylistId: (json['savedPlaylistId'] as num?)?.toInt(),
    );
  }

  final String title;
  final String? subtitle;
  final List<AskTrackRef> tracks;
  final int? savedPlaylistId;

  @override
  String get type => 'mix';

  AskMixAttachment copyWith({
    List<AskTrackRef>? tracks,
    int? savedPlaylistId,
  }) => AskMixAttachment(
    title: title,
    subtitle: subtitle,
    tracks: tracks ?? this.tracks,
    savedPlaylistId: savedPlaylistId ?? this.savedPlaylistId,
  );

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'title': title,
    if (subtitle != null) 'subtitle': subtitle,
    'tracks': tracks.map((t) => t.toJson()).toList(growable: false),
    if (savedPlaylistId != null) 'savedPlaylistId': savedPlaylistId,
  };
}

class AskArtistsAttachment extends AskAttachment {
  const AskArtistsAttachment({required this.title, required this.artists});

  factory AskArtistsAttachment.fromJson(Map<String, dynamic> json) {
    final raw = json['artists'];
    final artists = raw is List
        ? raw
              .whereType<Map>()
              .map((e) => AskArtistRef.fromJson(Map<String, dynamic>.from(e)))
              .where((a) => a.artistId.isNotEmpty)
              .toList(growable: false)
        : const <AskArtistRef>[];
    return AskArtistsAttachment(
      title: json['title']?.toString() ?? '',
      artists: artists,
    );
  }

  final String title;
  final List<AskArtistRef> artists;

  @override
  String get type => 'artists';

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'title': title,
    'artists': artists.map((a) => a.toJson()).toList(growable: false),
  };
}

class AskTracksAttachment extends AskAttachment {
  const AskTracksAttachment({required this.title, required this.tracks});

  factory AskTracksAttachment.fromJson(Map<String, dynamic> json) {
    final raw = json['tracks'];
    final tracks = raw is List
        ? raw
              .whereType<Map>()
              .map((e) => AskTrackRef.fromJson(Map<String, dynamic>.from(e)))
              .where((t) => t.videoId.isNotEmpty)
              .toList(growable: false)
        : const <AskTrackRef>[];
    return AskTracksAttachment(
      title: json['title']?.toString() ?? '',
      tracks: tracks,
    );
  }

  final String title;
  final List<AskTrackRef> tracks;

  @override
  String get type => 'tracks';

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'title': title,
    'tracks': tracks.map((t) => t.toJson()).toList(growable: false),
  };
}

class AskAlbumsAttachment extends AskAttachment {
  const AskAlbumsAttachment({required this.title, required this.albums});

  factory AskAlbumsAttachment.fromJson(Map<String, dynamic> json) {
    final raw = json['albums'];
    final albums = raw is List
        ? raw
              .whereType<Map>()
              .map((e) => AskAlbumRef.fromJson(Map<String, dynamic>.from(e)))
              .where((a) => a.albumId.isNotEmpty)
              .toList(growable: false)
        : const <AskAlbumRef>[];
    return AskAlbumsAttachment(
      title: json['title']?.toString() ?? '',
      albums: albums,
    );
  }

  final String title;
  final List<AskAlbumRef> albums;

  @override
  String get type => 'albums';

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'title': title,
    'albums': albums.map((a) => a.toJson()).toList(growable: false),
  };
}

class AskPlaylistsAttachment extends AskAttachment {
  const AskPlaylistsAttachment({required this.title, required this.playlists});

  factory AskPlaylistsAttachment.fromJson(Map<String, dynamic> json) {
    final raw = json['playlists'];
    final playlists = raw is List
        ? raw
              .whereType<Map>()
              .map((e) => AskPlaylistRef.fromJson(Map<String, dynamic>.from(e)))
              .where((p) => p.hasId)
              .toList(growable: false)
        : const <AskPlaylistRef>[];
    return AskPlaylistsAttachment(
      title: json['title']?.toString() ?? '',
      playlists: playlists,
    );
  }

  final String title;
  final List<AskPlaylistRef> playlists;

  @override
  String get type => 'playlists';

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'title': title,
    'playlists': playlists.map((p) => p.toJson()).toList(growable: false),
  };
}

class AskPodcastsAttachment extends AskAttachment {
  const AskPodcastsAttachment({required this.title, required this.podcasts});

  factory AskPodcastsAttachment.fromJson(Map<String, dynamic> json) {
    final raw = json['podcasts'];
    final podcasts = raw is List
        ? raw
              .whereType<Map>()
              .map((e) => AskPodcastRef.fromJson(Map<String, dynamic>.from(e)))
              .where((p) => p.browseId.isNotEmpty)
              .toList(growable: false)
        : const <AskPodcastRef>[];
    return AskPodcastsAttachment(
      title: json['title']?.toString() ?? '',
      podcasts: podcasts,
    );
  }

  final String title;
  final List<AskPodcastRef> podcasts;

  @override
  String get type => 'podcasts';

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'title': title,
    'podcasts': podcasts.map((p) => p.toJson()).toList(growable: false),
  };
}

class AskEpisodesAttachment extends AskAttachment {
  const AskEpisodesAttachment({required this.title, required this.episodes});

  factory AskEpisodesAttachment.fromJson(Map<String, dynamic> json) {
    final raw = json['episodes'];
    final episodes = raw is List
        ? raw
              .whereType<Map>()
              .map((e) => AskEpisodeRef.fromJson(Map<String, dynamic>.from(e)))
              .where((ep) => ep.videoId.isNotEmpty)
              .toList(growable: false)
        : const <AskEpisodeRef>[];
    return AskEpisodesAttachment(
      title: json['title']?.toString() ?? '',
      episodes: episodes,
    );
  }

  final String title;
  final List<AskEpisodeRef> episodes;

  @override
  String get type => 'episodes';

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'title': title,
    'episodes': episodes.map((e) => e.toJson()).toList(growable: false),
  };
}

class AskInsightsAttachment extends AskAttachment {
  const AskInsightsAttachment({
    required this.title,
    required this.bullets,
    this.sources = const [],
  });

  factory AskInsightsAttachment.fromJson(Map<String, dynamic> json) {
    final rawBullets = json['bullets'];
    final bullets = rawBullets is List
        ? rawBullets
              .map((e) => e.toString().trim())
              .where((s) => s.isNotEmpty)
              .toList()
        : const <String>[];
    final rawSources = json['sources'];
    final sources = rawSources is List
        ? rawSources
              .whereType<Map>()
              .map(
                (m) => GroundedSource(
                  uri: m['uri']?.toString() ?? '',
                  title: m['title']?.toString(),
                ),
              )
              .where((s) => s.uri.isNotEmpty)
              .toList(growable: false)
        : const <GroundedSource>[];
    return AskInsightsAttachment(
      title: json['title']?.toString() ?? '',
      bullets: bullets,
      sources: sources,
    );
  }

  final String title;
  final List<String> bullets;
  final List<GroundedSource> sources;

  @override
  String get type => 'insights';

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'title': title,
    'bullets': bullets,
    'sources': sources
        .map((s) => {'uri': s.uri, if (s.title != null) 'title': s.title})
        .toList(growable: false),
  };
}

/// Safe-Write proposal emitted by `propose_playlist_write`; requires explicit
/// user confirmation before mutating Drift.
class AskPlaylistWriteProposal extends AskAttachment {
  const AskPlaylistWriteProposal({
    required this.operation,
    this.targetPlaylistId,
    required this.playlistName,
    required this.tracks,
    this.status = 'pending',
    this.savedPlaylistId,
  });

  factory AskPlaylistWriteProposal.fromJson(Map<String, dynamic> json) {
    final rawTracks = json['tracks'];
    final tracks = rawTracks is List
        ? rawTracks
              .whereType<Map>()
              .map((e) => AskTrackRef.fromJson(Map<String, dynamic>.from(e)))
              .where((t) => t.videoId.isNotEmpty)
              .toList(growable: false)
        : const <AskTrackRef>[];
    return AskPlaylistWriteProposal(
      operation: json['operation']?.toString() ?? 'create',
      targetPlaylistId: (json['targetPlaylistId'] as num?)?.toInt(),
      playlistName: json['playlistName']?.toString() ?? '',
      tracks: tracks,
      status: json['status']?.toString() ?? 'pending',
      savedPlaylistId: (json['savedPlaylistId'] as num?)?.toInt(),
    );
  }

  /// `'create'`, `'append'`, or `'remove'`.
  final String operation;
  final int? targetPlaylistId;
  final String playlistName;
  final List<AskTrackRef> tracks;

  /// `'pending'`, `'saved'`, or `'discarded'`.
  final String status;
  final int? savedPlaylistId;

  @override
  String get type => 'playlist_write';

  bool get isPending => status == 'pending';

  AskPlaylistWriteProposal copyWith({
    List<AskTrackRef>? tracks,
    String? status,
    int? savedPlaylistId,
  }) => AskPlaylistWriteProposal(
    operation: operation,
    targetPlaylistId: targetPlaylistId,
    playlistName: playlistName,
    tracks: tracks ?? this.tracks,
    status: status ?? this.status,
    savedPlaylistId: savedPlaylistId ?? this.savedPlaylistId,
  );

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'operation': operation,
    if (targetPlaylistId != null) 'targetPlaylistId': targetPlaylistId,
    'playlistName': playlistName,
    'tracks': tracks.map((t) => t.toJson()).toList(growable: false),
    'status': status,
    if (savedPlaylistId != null) 'savedPlaylistId': savedPlaylistId,
  };
}

class AskChatMessage {
  const AskChatMessage({
    required this.id,
    required this.conversationId,
    required this.role,
    required this.content,
    this.attachments = const [],
    this.toolNamesUsed = const [],
    required this.createdAt,
    this.isError = false,
  });

  final String id;
  final String conversationId;

  /// `'user'` or `'assistant'`.
  final String role;
  final String content;
  final List<AskAttachment> attachments;
  final List<String> toolNamesUsed;
  final DateTime createdAt;
  final bool isError;

  bool get isUser => role == 'user';
}

class AskConversationSummary {
  const AskConversationSummary({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.preview,
  });

  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? preview;
}

/// Cleans LLM-generated Pulse Drop text fields using purely structural,
/// language-agnostic rules: unwrapping outer quotes/markdown emphasis,
/// stripping stray leading colons/separators, and normalizing lowercase
/// `snake_case` artifacts while preserving internal colons (e.g. `M83: Echoes`).
String sanitizePulseDropText(String raw) {
  var text = raw.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
  if (text.isEmpty) return '';

  final leadingSepRe = RegExp(r'^[:：\-–—•·|]+\s*');
  var strippedLeadingSep = false;

  while (text.isNotEmpty) {
    final before = text;

    if (text.length >= 4 && text.startsWith('**') && text.endsWith('**')) {
      text = text.substring(2, text.length - 2).trim();
    } else if (text.length >= 4 &&
        text.startsWith('__') &&
        text.endsWith('__')) {
      text = text.substring(2, text.length - 2).trim();
    } else if (text.length >= 2 &&
        ((text.startsWith('"') && text.endsWith('"')) ||
            (text.startsWith("'") && text.endsWith("'")) ||
            (text.startsWith('`') && text.endsWith('`')) ||
            (text.startsWith('“') && text.endsWith('”')) ||
            (text.startsWith('«') && text.endsWith('»')) ||
            (text.startsWith('「') && text.endsWith('」')) ||
            (text.startsWith('『') && text.endsWith('』')))) {
      text = text.substring(1, text.length - 1).trim();
    }

    if (leadingSepRe.hasMatch(text)) {
      strippedLeadingSep = true;
      text = text.replaceFirst(leadingSepRe, '').trim();
    }

    if (text == before) break;
  }

  text = text
      .replaceAll(RegExp(r'(?<=\p{Ll})_+(?=\p{Ll})', unicode: true), ' ')
      .replaceAll(RegExp(r'\s{2,}'), ' ')
      .trim();

  if (strippedLeadingSep &&
      text.isNotEmpty &&
      RegExp(r'^\p{Ll}', unicode: true).hasMatch(text)) {
    text = text[0].toUpperCase() + text.substring(1);
  }

  return text;
}

class AskProactiveDrop {
  const AskProactiveDrop({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.starterPrompt,
    this.seedId,
    required this.createdAt,
    this.readAt,
    this.dismissedAt,
  });

  final String id;
  final String kind;
  final String title;
  final String body;
  final String starterPrompt;
  final String? seedId;
  final DateTime createdAt;
  final DateTime? readAt;
  final DateTime? dismissedAt;

  bool get isRead => readAt != null;
}

class AskEditorialPulse {
  const AskEditorialPulse({
    required this.id,
    required this.theme,
    required this.hook,
    this.moodKeywords = const [],
    this.promptAngle = '',
    this.generatedAt,
  });

  final String id;
  final String theme;
  final String hook;
  final List<String> moodKeywords;
  final String promptAngle;
  final DateTime? generatedAt;

  static AskEditorialPulse? tryFromJson(dynamic raw) {
    if (raw is! Map) return null;
    final id = raw['id']?.toString().trim() ?? '';
    final theme = sanitizePulseDropText(raw['theme']?.toString() ?? '');
    final hook = sanitizePulseDropText(raw['hook']?.toString() ?? '');
    if (id.isEmpty || theme.isEmpty || hook.isEmpty) return null;
    final keywords = <String>[];
    final rawKeywords = raw['moodKeywords'];
    if (rawKeywords is List) {
      for (final item in rawKeywords) {
        final s = sanitizePulseDropText(item?.toString() ?? '');
        if (s.isNotEmpty) keywords.add(s);
      }
    }
    return AskEditorialPulse(
      id: id,
      theme: theme,
      hook: hook,
      moodKeywords: keywords,
      promptAngle: sanitizePulseDropText(raw['promptAngle']?.toString() ?? ''),
      generatedAt: DateTime.tryParse(raw['generatedAt']?.toString() ?? ''),
    );
  }
}

class AskPulseRemoteConfig {
  const AskPulseRemoteConfig({
    this.enabled = true,
    this.cooldownHours = 48,
    this.quietHoursStart = 22,
    this.quietHoursEnd = 9,
    this.weeklyRemaining = 3,
    this.weeklyLimit = 3,
    this.enabledTriggers = kDefaultPulseTriggers,
    this.editorialPulse,
  });

  static const Set<String> kDefaultPulseTriggers = {
    'new_release',
    'new_podcast_episode',
    'comeback_mix',
    'weekly_recap',
    'editorial_pulse',
    'forgotten_favorites',
    'heavy_rotation',
    'taste_discovery',
  };

  factory AskPulseRemoteConfig.defaults() => const AskPulseRemoteConfig();

  factory AskPulseRemoteConfig.fromJson(Map<String, dynamic> raw) {
    final enabled = raw['enabled'] is bool ? raw['enabled'] as bool : true;
    final cooldownRaw = (raw['cooldownHours'] as num?)?.toInt();
    final quietStartRaw = (raw['quietHoursStart'] as num?)?.toInt();
    final quietEndRaw = (raw['quietHoursEnd'] as num?)?.toInt();
    final weeklyRemainingRaw = (raw['weeklyRemaining'] as num?)?.toInt();
    final weeklyLimitRaw = (raw['weeklyLimit'] as num?)?.toInt();

    final triggers = <String>{};
    final rawTriggers = raw['enabledTriggers'];
    if (rawTriggers is List) {
      for (final item in rawTriggers) {
        final s = item?.toString().trim() ?? '';
        if (s.isNotEmpty) triggers.add(s);
      }
    }

    return AskPulseRemoteConfig(
      enabled: enabled,
      cooldownHours: (cooldownRaw != null && cooldownRaw > 0)
          ? cooldownRaw
          : 48,
      quietHoursStart:
          (quietStartRaw != null && quietStartRaw >= 0 && quietStartRaw <= 23)
          ? quietStartRaw
          : 22,
      quietHoursEnd:
          (quietEndRaw != null && quietEndRaw >= 0 && quietEndRaw <= 23)
          ? quietEndRaw
          : 9,
      weeklyRemaining: (weeklyRemainingRaw != null && weeklyRemainingRaw >= 0)
          ? weeklyRemainingRaw
          : 3,
      weeklyLimit: (weeklyLimitRaw != null && weeklyLimitRaw > 0)
          ? weeklyLimitRaw
          : 3,
      enabledTriggers: rawTriggers is List ? triggers : kDefaultPulseTriggers,
      editorialPulse: AskEditorialPulse.tryFromJson(raw['editorialPulse']),
    );
  }

  final bool enabled;
  final int cooldownHours;
  final int quietHoursStart;
  final int quietHoursEnd;
  final int weeklyRemaining;
  final int weeklyLimit;
  final Set<String> enabledTriggers;
  final AskEditorialPulse? editorialPulse;

  bool isTriggerEnabled(String kind) => enabledTriggers.contains(kind);
}

class AskQuotaExceededException implements Exception {
  const AskQuotaExceededException(this.quota, [this.message]);

  final AskQuotaInfo quota;
  final String? message;

  @override
  String toString() =>
      message ??
      'AskQuotaExceededException(remaining=${quota.remaining}, limit=${quota.limit})';
}

class AskNotConfiguredException implements Exception {
  const AskNotConfiguredException([this.message]);

  final String? message;

  @override
  String toString() => message ?? 'AskNotConfiguredException()';
}

class AskEmptyResponseException implements Exception {
  const AskEmptyResponseException([this.message]);

  final String? message;

  @override
  String toString() => message ?? 'AskEmptyResponseException()';
}

enum AskProgressPhase {
  thinking,
  readingProfile,
  readingPlaylist,
  searchingCatalog,
  exploringSimilar,
  buildingProposal,
  finalizing,
}

class AskCancelledException implements Exception {
  const AskCancelledException();

  @override
  String toString() => 'AskCancelledException';
}
