import 'package:flutter_test/flutter_test.dart';
import 'package:livesports/models/details.dart';
import 'package:livesports/models/match.dart';
import 'package:livesports/services/news_service.dart';
import 'package:livesports/widgets/pitch_view.dart';

void main() {
  group('parseRfc822', () {
    test('handles GMT', () {
      final d = parseRfc822('Tue, 24 Nov 2026 16:11:33 GMT')!.toUtc();
      expect(d, DateTime.utc(2026, 11, 24, 16, 11, 33));
    });

    test('handles US zones', () {
      final d = parseRfc822('Tue, 24 Nov 2026 05:39:36 EST')!.toUtc();
      expect(d, DateTime.utc(2026, 11, 24, 10, 39, 36));
    });

    test('handles numeric offsets', () {
      final d = parseRfc822('Tue, 24 Nov 2026 16:38:02 +0100')!.toUtc();
      expect(d, DateTime.utc(2026, 11, 24, 15, 38, 2));
    });
  });

  group('MatchSummary.fromSoccerEvent', () {
    final event = {
      'id': '1',
      'uid': 's:600~l:700~e:1',
      'date': '2026-11-22T15:00Z',
      'season': {'slug': '2026-27-english-premier-league'},
      'competitions': [
        {
          'altGameNote': 'English Premier League',
          'status': {
            'displayClock': "67'",
            'type': {'state': 'in', 'shortDetail': "67'", 'detail': "67'"},
          },
          'venue': {
            'fullName': 'Emirates Stadium',
            'address': {'city': 'London'},
          },
          'competitors': [
            {
              'homeAway': 'away',
              'score': '1',
              'team': {'id': '2', 'displayName': 'Chelsea', 'abbreviation': 'CHE'},
            },
            {
              'homeAway': 'home',
              'score': '2',
              'team': {'id': '1', 'displayName': 'Arsenal', 'abbreviation': 'ARS'},
            },
          ],
          'details': [
            {
              'scoringPlay': true,
              'clock': {'displayValue': "12'"},
              'team': {'id': '1'},
              'athletesInvolved': [
                {'shortName': 'B. Saka'},
              ],
              'type': {'text': 'Goal'},
            },
          ],
        },
      ],
    };

    test('parses teams, state and scorers', () {
      final m = MatchSummary.fromSoccerEvent(event);
      expect(m.home.name, 'Arsenal');
      expect(m.away.name, 'Chelsea');
      expect(m.home.score, '2');
      expect(m.isLive, isTrue);
      expect(m.clock, "67'");
      expect(m.leagueId, '700');
      expect(m.leagueName, 'English Premier League');
      expect(m.venue, 'Emirates Stadium');
      expect(m.goalsFor('1').single.player, 'B. Saka');
    });
  });

  group('PitchView.lines', () {
    LineupPlayer p(int place, String pos) => LineupPlayer(
      id: '$place',
      name: 'P$place',
      shortName: 'P$place',
      jersey: '$place',
      position: pos,
      formationPlace: place,
      starter: true,
      subbedIn: false,
      subbedOut: false,
    );

    test('splits a 4-2-3-1 into lines ordered left to right', () {
      final lineup = Lineup(
        teamId: 't',
        teamName: 'T',
        formation: '4-2-3-1',
        starters: [
          p(1, 'G'),
          p(2, 'RB'),
          p(3, 'LB'),
          p(4, 'LM'),
          p(5, 'CD-R'),
          p(6, 'CD-L'),
          p(7, 'AM-R'),
          p(8, 'RM'),
          p(9, 'F'),
          p(10, 'AM'),
          p(11, 'AM-L'),
        ],
        bench: const [],
      );
      final lines = PitchView.lines(lineup);
      expect(lines.map((l) => l.length).toList(), [1, 4, 2, 3, 1]);
      expect(lines[1].first.position, anyOf('LB', 'CD-L'));
      expect(lines[3].map((x) => x.position).toList(), ['AM-L', 'AM', 'AM-R']);
      expect(lines[4].single.position, 'F');
    });
  });
}
