import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/domain/models/wrapped_narrative.dart';
import 'package:sonora/domain/usecases/ai/generate_wrapped_narrative_use_case.dart';
import 'package:sonora/domain/usecases/ai/wrapped_narrative_parser.dart';

void main() {
  const facts = WrappedFacts(
    locale: 'it',
    year: 2026,
    totalMinutes: 1200,
    topArtistName: 'Artist A',
    topArtistPlays: 10,
    topSongTitle: 'Song B',
    topSongArtist: 'Artist A',
    topSongPlays: 5,
    peakHourBand: 'evening',
  );

  test('system instruction is single English prompt with annual framing', () {
    final prompt = wrappedNarrativeSystemInstruction('it');
    expect(prompt, contains('language code "it"'));
    expect(prompt, contains('year-in-review'));
    expect(prompt, contains('"year"'));
    expect(prompt, contains('calendar year is optional'));
    expect(prompt, isNot(contains('"title":"..."')));
    expect(prompt.toLowerCase(), isNot(contains('sei il narratore')));
  });

  test('WrappedFacts includes year in prompt map and fingerprint', () {
    const facts2027 = WrappedFacts(
      locale: 'it',
      year: 2027,
      totalMinutes: 1200,
      topArtistName: 'Artist A',
      topArtistPlays: 10,
      topSongTitle: 'Song B',
      topSongArtist: 'Artist A',
      topSongPlays: 5,
      peakHourBand: 'evening',
    );
    expect(facts.toPromptMap()['year'], 2026);
    expect(facts.fingerprint, isNot(equals(facts2027.fingerprint)));
  });

  test('isMinutesTitle allows calendar year but rejects minutes count', () {
    expect(isMinutesTitle('Il tuo 2026 in musica'), isFalse);
    expect(isMinutesTitle('1200 minuti di musica'), isTrue);
  });

  test('parser accepts pack JSON', () {
    const raw = '''
{"title":"Sere di fuoco","hook":"Mille minuti di ascolto.","artistLine":"Artist A ti ha accompagnato.","songLine":"Song B in loop.","closing":"Alla prossima."}
''';
    final parsed = const WrappedNarrativeParser().parse(raw);
    expect(parsed, isNotNull);
    expect(parsed!.title, 'Sere di fuoco');
    expect(wrappedNarrativeRejectReason(parsed, facts), isNull);
  });

  test('rejects placeholder dots', () {
    const junk = WrappedNarrative(title: '...', hook: '...', closing: '...');
    expect(wrappedNarrativeRejectReason(junk, facts), 'placeholder_dots');
  });

  test('peak hour band mapping', () {
    final hourly = List<int>.filled(24, 0);
    hourly[20] = 50;
    expect(WrappedFacts.peakHourBandFrom(hourly), 'evening');
  });
}
