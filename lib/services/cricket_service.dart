import '../core/api_client.dart';
import '../core/json.dart';
import '../models/details.dart';
import '../models/match.dart';

class CricketLeague {
  final String id;
  final String name;
  final List<MatchSummary> matches;
  const CricketLeague(this.id, this.name, this.matches);
}

/// Cricket data from ESPN / Cricinfo's public endpoints.
class CricketService {
  CricketService(this._api);
  final ApiClient _api;

  static const _header =
      'https://site.web.api.espn.com/apis/v2/scoreboard/header?sport=cricket';
  static const _site = 'https://site.api.espn.com/apis/site/v2/sports/cricket';

  Future<List<CricketLeague>> leagues({bool force = false}) async {
    final j = await _api.getJson(_header, force: force);
    final sport = firstMap(j['sports']);
    final out = <CricketLeague>[];
    for (final l in list(sport['leagues']).map(map)) {
      final id = str(l['id']);
      final name = str(l['name']);
      final matches = list(l['events'])
          .map(map)
          .map(
            (e) => MatchSummary.fromCricketEvent(
              e,
              leagueId: id,
              leagueName: name,
            ),
          )
          .toList();
      if (matches.isNotEmpty) out.add(CricketLeague(id, name, matches));
    }
    // International & live first.
    int score(CricketLeague l) {
      var s = 0;
      if (l.matches.any((m) => m.isLive)) s -= 10;
      final n = l.name.toLowerCase();
      if (n.contains('tour') ||
          n.contains('world cup') ||
          n.contains('t20i') ||
          n.contains('test') ||
          n.contains('odi') ||
          n.contains('trophy') && n.contains('champions')) {
        s -= 5;
      }
      if (n.contains('premier league') || n.contains('big bash')) s -= 3;
      return s;
    }

    out.sort((a, b) => score(a).compareTo(score(b)));
    return out;
  }

  Future<CricketMatchDetail> matchDetail(
    String leagueId,
    String eventId, {
    bool force = false,
  }) async {
    final j = await _api.getJson(
      '$_site/$leagueId/summary?event=$eventId',
      ttl: const Duration(seconds: 30),
      force: force,
    );
    final header = map(j['header']);
    final comp = firstMap(header['competitions']);
    final status = map(comp['status']);
    final competitors = list(comp['competitors']).map(map).toList();

    final teamName = <String, String>{};
    final teamLogo = <String, String?>{};
    for (final c in competitors) {
      final t = map(c['team']);
      teamName[str(c['id'])] = str(t['displayName']);
      teamLogo[str(c['id'])] = strOrNull(firstMap(t['logos'])['href']);
    }

    final match = MatchSummary.fromCricketEvent(
      {
        'id': header['id'],
        'date': comp['date'],
        'status': map(status['type'])['state'],
        'summary': status['summary'],
        'title': header['name'],
        'location': map(map(j['gameInfo'])['venue'])['fullName'],
        'competitors': competitors.map((c) {
          final t = map(c['team']);
          return {
            'id': c['id'],
            'order': c['order'],
            'displayName': t['displayName'],
            'abbreviation': t['abbreviation'],
            'logo': firstMap(t['logos'])['href'],
            'score': c['score'],
            'winner': c['winner'],
          };
        }).toList(),
      },
      leagueId: leagueId,
      leagueName: str(map(header['league'])['name'], ''),
    );

    // Per-innings totals from the header.
    final inningsMeta = <int, Map<String, dynamic>>{};
    final inningsTeam = <int, String>{};
    for (final c in competitors) {
      for (final ls in list(c['linescores']).map(map)) {
        if (ls['isBatting'] == true) {
          final p = (numOrNull(ls['period']) ?? 0).toInt();
          inningsMeta[p] = ls;
          inningsTeam[p] = str(c['id']);
        }
      }
    }

    // Batting & bowling cards from rosters.
    final batting = <int, List<(int, BatterLine)>>{};
    final bowling = <int, List<BowlerLine>>{};
    final squads = <String, List<SquadMember>>{};

    for (final r in list(j['rosters']).map(map)) {
      final tName = str(map(r['team'])['displayName']);
      final members = <SquadMember>[];
      for (final p in list(r['roster']).map(map)) {
        final a = map(p['athlete']);
        final name = str(a['displayName']);
        final pos = str(map(p['position'])['name'], 'Player');
        members.add(
          SquadMember(
            name,
            pos,
            p['captain'] == true,
            pos.toLowerCase().contains('keeper'),
          ),
        );
        for (final inn in list(p['linescores']).map(map)) {
          final period = (numOrNull(inn['period']) ?? 0).toInt();
          for (final ls in list(inn['linescores']).map(map)) {
            final statsObj = map(ls['statistics']);
            final st = <String, String>{};
            for (final c in list(statsObj['categories']).map(map)) {
              for (final s in list(c['stats']).map(map)) {
                st[str(s['name'])] = str(s['displayValue']);
              }
            }
            if (st['batted'] == '1') {
              final out = map(map(statsObj['batting'])['outDetails']);
              final dismissal = strOrNull(out['shortText']);
              final notOut = st['outs'] == '0';
              batting.putIfAbsent(period, () => []).add((
                int.tryParse(st['battingPosition'] ?? '') ?? 99,
                BatterLine(
                  name: name,
                  dismissal: decodeEntities(
                    dismissal ?? (notOut ? 'not out' : ''),
                  ),
                  runs: st['runs'] ?? '0',
                  balls: st['ballsFaced'] ?? '0',
                  fours: st['fours'] ?? '0',
                  sixes: st['sixes'] ?? '0',
                  strikeRate: st['strikeRate'] ?? '-',
                  notOut: notOut,
                ),
              ));
            }
            if (st['bowled'] == '1') {
              bowling
                  .putIfAbsent(period, () => [])
                  .add(
                    BowlerLine(
                      name: name,
                      overs: st['overs'] ?? '0',
                      maidens: st['maidens'] ?? '0',
                      runs: st['conceded'] ?? '0',
                      wickets: st['wickets'] ?? '0',
                      economy: st['economyRate'] ?? '-',
                    ),
                  );
            }
          }
        }
      }
      squads[tName] = members;
    }

    final periods = {...inningsMeta.keys, ...batting.keys}.toList()..sort();
    final innings = periods.map((p) {
      final meta = inningsMeta[p] ?? {};
      final teamId = inningsTeam[p];
      final bats = (batting[p] ?? [])..sort((a, b) => a.$1.compareTo(b.$1));
      final wickets = str(meta['wickets']);
      final runs = str(meta['runs']);
      final target = (numOrNull(meta['target']) ?? 0).toInt();
      return Innings(
        number: p,
        battingTeam: teamId != null ? (teamName[teamId] ?? '') : 'Innings $p',
        battingLogo: teamId != null ? teamLogo[teamId] : null,
        score: runs.isEmpty
            ? str(meta['score'])
            : wickets == '10'
            ? runs
            : '$runs/$wickets',
        overs: str(meta['overs']),
        description: str(meta['description']),
        target: target > 0 ? '$target' : null,
        batters: bats.map((b) => b.$2).toList(),
        bowlers: bowling[p] ?? [],
      );
    }).toList();

    // Standings
    final standings = <StandingGroup>[];
    final st = map(j['standings']);
    for (final g in list(st['children']).map(map)) {
      final rows = list(map(g['standings'])['entries']).map(map).map((e) {
        final team = map(e['team']);
        final s = {
          for (final x in list(e['stats']).map(map))
            str(x['name']): str(x['displayValue']),
        };
        int n(String k) => int.tryParse(s[k] ?? '') ?? 0;
        return StandingRow(
          rank: n('rank'),
          teamId: str(team['id']),
          team: str(team['displayName']),
          logo: strOrNull(firstMap(team['logos'])['href']),
          played: n('matchesPlayed'),
          won: n('matchesWon'),
          drawn: n('matchesDraw') + n('matchesTied') + n('noresult'),
          lost: n('matchesLost'),
          goalDiff: s['netRunRate'] ?? s['nrr'] ?? '-',
          points: n('matchPoints') != 0 ? n('matchPoints') : n('points'),
          extra: s['netRunRate'],
        );
      }).toList()..sort((a, b) => a.rank.compareTo(b.rank));
      if (rows.isNotEmpty) standings.add(StandingGroup(str(g['name']), rows));
    }

    final notes = list(j['notes'])
        .map(map)
        .where(
          (n) => const {
            'toss',
            'matchdays',
            'matchnumber',
            'hoursofplay',
            'points',
            'playerofthematch',
          }.contains(n['type']),
        )
        .map((n) {
          final type = str(n['type']);
          final text = str(n['text']);
          return switch (type) {
            'toss' => 'Toss: $text',
            'matchdays' => text,
            'points' => 'Points: $text',
            'hoursofplay' => 'Hours of play: $text',
            'playerofthematch' => 'Player of the match: $text',
            _ => text,
          };
        })
        .where((t) => t.isNotEmpty)
        .map((t) => decodeEntities(t).replaceAll(' ,', ','))
        .toList();

    return CricketMatchDetail(
      match: match,
      innings: innings,
      squads: squads,
      standings: standings,
      notes: notes,
      venue: strOrNull(map(map(j['gameInfo'])['venue'])['fullName']),
      description: strOrNull(header['description']),
    );
  }
}
