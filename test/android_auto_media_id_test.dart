import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/presentation/features/player/android_auto/aa_media_id.dart';

void main() {
  group('AaMediaId.playTrack codec', () {
    test('round-trips contextual playback target with colons in id', () {
      final id = AaMediaId.playTrack(
        contextKind: AaMediaId.ctxDownloadGroup,
        contextId: 'album:MPREb_abc?x=1&y=2',
        index: 4,
        videoId: 'dQw4w9WgXcQ',
      );

      final parsed = AaMediaId.tryParsePlayTrack(id);
      expect(parsed, isNotNull);
      expect(parsed!.contextKind, AaMediaId.ctxDownloadGroup);
      expect(parsed.contextId, 'album:MPREb_abc?x=1&y=2');
      expect(parsed.index, 4);
      expect(parsed.videoId, 'dQw4w9WgXcQ');
    });

    test('rejects invalid or negative index play targets', () {
      expect(AaMediaId.tryParsePlayTrack('plainVideoId'), isNull);
      expect(
        AaMediaId.tryParsePlayTrack('__play__?ctx=album&id=a&i=-1&v=vid'),
        isNull,
      );
      expect(
        AaMediaId.tryParsePlayTrack('__play__?ctx=album&id=a&i=0&v='),
        isNull,
      );
      expect(
        AaMediaId.tryParsePlayTrack('__play__?ctx=&id=a&i=0&v=vid'),
        isNull,
      );
    });
  });

  group('AaMediaId.action codec', () {
    test('round-trips action with URL-encoded target id', () {
      final id = AaMediaId.action(
        AaMediaId.actAffinity,
        AaMediaId.ctxPodcast,
        'MPSP:special/id?foo=bar',
      );

      final parsed = AaMediaId.tryParseAction(id);
      expect(parsed, isNotNull);
      expect(parsed!.action, AaMediaId.actAffinity);
      expect(parsed.targetKind, AaMediaId.ctxPodcast);
      expect(parsed.targetId, 'MPSP:special/id?foo=bar');
    });

    test('round-trips ytm_affinity and ctxYtmLikedSongs contextual tracks', () {
      final actionId = AaMediaId.action(
        AaMediaId.actYtmAffinity,
        AaMediaId.ctxArtist,
        'UC_artist_1',
      );
      final parsedAction = AaMediaId.tryParseAction(actionId);
      expect(parsedAction, isNotNull);
      expect(parsedAction!.action, AaMediaId.actYtmAffinity);
      expect(parsedAction.targetKind, AaMediaId.ctxArtist);
      expect(parsedAction.targetId, 'UC_artist_1');

      final playId = AaMediaId.playTrack(
        contextKind: AaMediaId.ctxYtmLikedSongs,
        contextId: 'LM',
        index: 3,
        videoId: 'dQw4w9WgXcQ',
      );
      final parsedPlay = AaMediaId.tryParsePlayTrack(playId);
      expect(parsedPlay, isNotNull);
      expect(parsedPlay!.contextKind, AaMediaId.ctxYtmLikedSongs);
      expect(parsedPlay.contextId, 'LM');
      expect(parsedPlay.index, 3);
      expect(parsedPlay.videoId, 'dQw4w9WgXcQ');
    });

    test('returns null on malformed action IDs', () {
      expect(AaMediaId.tryParseAction('__action__:onlyone'), isNull);
      expect(AaMediaId.tryParseAction('__action__:a:b'), isNull);
      expect(AaMediaId.tryParseAction('__action__::kind:id'), isNull);
      expect(AaMediaId.tryParseAction('__action__:act::id'), isNull);
      expect(AaMediaId.tryParseAction('not_an_action'), isNull);
    });
  });

  group('AaMediaId.tryParseAskMix', () {
    test('parses ask mix prefix and raw contextId with colons', () {
      final fromPrefix = AaMediaId.tryParseAskMix(
        AaMediaId.askMix('msg:123', 2),
      );
      expect(fromPrefix, isNotNull);
      expect(fromPrefix!.messageId, 'msg:123');
      expect(fromPrefix.attachmentIndex, 2);
      expect(fromPrefix.contextId, 'msg:123:2');

      final fromRaw = AaMediaId.tryParseAskMix('msg_abc:0');
      expect(fromRaw, isNotNull);
      expect(fromRaw!.messageId, 'msg_abc');
      expect(fromRaw.attachmentIndex, 0);
    });

    test('returns null on invalid ask mix references', () {
      expect(AaMediaId.tryParseAskMix('nocolon'), isNull);
      expect(AaMediaId.tryParseAskMix(':0'), isNull);
      expect(AaMediaId.tryParseAskMix('msg:notanint'), isNull);
      expect(AaMediaId.tryParseAskMix('msg:-1'), isNull);
    });
  });
}
