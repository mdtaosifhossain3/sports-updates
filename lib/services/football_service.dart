import 'package:intl/intl.dart';

import '../core/api_client.dart';
import '../core/json.dart';
import '../models/details.dart';
import '../models/match.dart';
import '../models/news.dart';

/// Football data from ESPN's public site API (no key required).
class FootballService {
  FootballService(this._api);
  final ApiClient _api;

  static const _site = 'https://site.api.espn.com/apis/site/v2/sports/soccer';
  static const _v2 = 'https://site.api.espn.com/apis/v2/sports/soccer';
  static const _web =
      'https://site.web.api.espn.com/apis/common/v3/sports/soccer';

  static String _logo(String id) =>
      'https://a.espncdn.com/i/leaguelogos/soccer/500/$id.png';

  /// Competitions shown in the Leagues tab, in display order.
  static final popularLeagues = <LeagueRef>[
    LeagueRef('eng.1', 'Premier League', logo: _logo('23'), country: 'England'),
    LeagueRef(
      'uefa.champions',
      'Champions League',
      logo: _logo('2'),
      country: 'Europe',
    ),
    LeagueRef('esp.1', 'LaLiga', logo: _logo('15'), country: 'Spain'),
    LeagueRef('ita.1', 'Serie A', logo: _logo('12'), country: 'Italy'),
    LeagueRef('ger.1', 'Bundesliga', logo: _logo('10'), country: 'Germany'),
    LeagueRef('fra.1', 'Ligue 1', logo: _logo('9'), country: 'France'),
    LeagueRef(
      'uefa.europa',
      'Europa League',
      logo: _logo('2310'),
      country: 'Europe',
    ),
    LeagueRef(
      'uefa.europa.conf',
      'Conference League',
      logo: _logo('20296'),
      country: 'Europe',
    ),
    LeagueRef('eng.2', 'Championship', logo: _logo('24'), country: 'England'),
    LeagueRef('eng.fa', 'FA Cup', logo: _logo('40'), country: 'England'),
    LeagueRef('ned.1', 'Eredivisie', logo: _logo('11'), country: 'Netherlands'),
    LeagueRef('por.1', 'Primeira Liga', logo: _logo('14'), country: 'Portugal'),
    LeagueRef(
      'ksa.1',
      'Saudi Pro League',
      logo: _logo('2488'),
      country: 'Saudi Arabia',
    ),
    LeagueRef('usa.1', 'MLS', logo: _logo('19'), country: 'USA'),
    LeagueRef(
      'fifa.world',
      'FIFA World Cup',
      logo: _logo('4'),
      country: 'World',
    ),
    LeagueRef(
      'ind.1',
      'Indian Super League',
      logo: _logo('2523'),
      country: 'India',
    ),
  ];

  static int leaguePriority(String slug, String name) {
    final i = popularLeagues.indexWhere(
      (l) => l.slug == slug || l.name.toLowerCase() == name.toLowerCase(),
    );
    return i == -1 ? 999 : i;
  }

  static final _day = DateFormat('yyyyMMdd');

  // ─── Scoreboards ──────────────────────────────────────────────────────────

  /// All matches on [date] across every competition ESPN covers, with the
  /// big leagues fetched individually so their names / logos are accurate.
  Future<List<MatchSummary>> matchesOn(
    DateTime date, {
    bool force = false,
  }) async {
    final d = _day.format(date);
    final top = popularLeagues.take(8).toList();
    final results = await Future.wait([
      _scoreboard(
        '$_site/all/scoreboard?dates=$d&limit=500',
        force: force,
      ).catchError((_) => <MatchSummary>[]),
      ...top.map(
        (l) => _scoreboard(
          '$_site/${l.slug}/scoreboard?dates=$d&limit=200',
          force: force,
          slug: l.slug,
        ).catchError((_) => <MatchSummary>[]),
      ),
    ]);
    final byId = <String, MatchSummary>{};
    // League-specific results first so they win the de-dupe.
    for (final m in results.skip(1).expand((x) => x)) {
      byId[m.id] = m;
    }
    for (final m in results.first) {
      byId.putIfAbsent(m.id, () => m);
    }
    final all = byId.values.toList()..sort((a, b) => a.date.compareTo(b.date));
    return all;
  }

  Future<List<MatchSummary>> leagueMatches(
    String slug, {
    DateTime? date,
    bool force = false,
  }) {
    final q = date == null
        ? '?limit=200'
        : '?dates=${_day.format(date)}&limit=200';
    return _scoreboard('$_site/$slug/scoreboard$q', slug: slug, force: force);
  }

  /// Dates on which [slug] has fixtures this season.
  Future<List<DateTime>> leagueCalendar(String slug) async {
    final j = await _api.getJson(
      '$_site/$slug/scoreboard',
      ttl: const Duration(hours: 6),
    );
    final league = firstMap(j['leagues']);
    final cal = list(league['calendar']);
    final out = <DateTime>[];
    for (final c in cal) {
      if (c is String) {
        final d = parseDate(c);
        if (d != null) out.add(DateTime(d.year, d.month, d.day));
      } else if (c is Map) {
        for (final e in list(c['entries'])) {
          final d = parseDate(map(e)['startDate']);
          if (d != null) out.add(DateTime(d.year, d.month, d.day));
        }
      }
    }
    return out.toSet().toList()..sort();
  }

  Future<List<MatchSummary>> _scoreboard(
    String url, {
    String? slug,
    bool force = false,
  }) async {
    final j = await _api.getJson(url, force: force);
    final league = firstMap(j['leagues']);
    final leagueName = strOrNull(league['name']);
    return list(j['events'])
        .map(map)
        .map(
          (e) => MatchSummary.fromSoccerEvent(
            e,
            leagueSlug: slug ?? strOrNull(league['slug']),
            leagueName: slug == null ? null : leagueName,
          ),
        )
        .toList();
  }

  // ─── Standings ────────────────────────────────────────────────────────────

  Future<List<StandingGroup>> standings(
    String slug, {
    bool force = false,
  }) async {
    final j = await _api.getJson(
      '$_v2/$slug/standings',
      ttl: const Duration(minutes: 10),
      force: force,
    );
    final children = list(j['children']).map(map).toList();
    if (children.isEmpty && j['standings'] != null) {
      return [StandingGroup(str(j['name']), _rows(map(j['standings'])))];
    }
    return children
        .map((c) => StandingGroup(str(c['name']), _rows(map(c['standings']))))
        .where((g) => g.rows.isNotEmpty)
        .toList();
  }

  List<StandingRow> _rows(Map<String, dynamic> standings) {
    final rows = list(standings['entries']).map(map).map((e) {
      final team = map(e['team']);
      final stats = {
        for (final s in list(e['stats']).map(map)) str(s['name']): s,
      };
      int n(String k) => (numOrNull(stats[k]?['value']) ?? 0).toInt();
      final note = map(e['note']);
      return StandingRow(
        rank: n('rank'),
        teamId: str(team['id'] ?? e['id']),
        team: str(team['displayName'] ?? e['team']),
        logo:
            strOrNull(firstMap(team['logos'])['href']) ??
            strOrNull(firstMap(e['logo'])['href']),
        played: n('gamesPlayed'),
        won: n('wins'),
        drawn: n('ties'),
        lost: n('losses'),
        goalsFor: stats.containsKey('pointsFor') ? n('pointsFor') : null,
        goalsAgainst: stats.containsKey('pointsAgainst')
            ? n('pointsAgainst')
            : null,
        goalDiff: str(stats['pointDifferential']?['displayValue'], '0'),
        points: n('points'),
        noteColor: strOrNull(note['color']),
        noteText: strOrNull(note['description']),
      );
    }).toList();
    rows.sort((a, b) {
      if (a.rank != 0 && b.rank != 0) return a.rank.compareTo(b.rank);
      return b.points.compareTo(a.points);
    });
    return rows;
  }

  // ─── Match detail ─────────────────────────────────────────────────────────

  Future<FootballMatchDetail> matchDetail(
    String eventId, {
    String slug = 'all',
    bool force = false,
  }) async {
    final j = await _api.getJson(
      '$_site/$slug/summary?event=$eventId',
      ttl: const Duration(seconds: 30),
      force: force,
    );
    final header = map(j['header']);
    final comp = firstMap(header['competitions']);
    final league = map(header['league']);
    final leagueSlug = strOrNull(league['slug']) ?? slug;

    // Rebuild a scoreboard-like event so MatchSummary can parse it.
    final gameInfo = map(j['gameInfo']);
    final match = MatchSummary.fromSoccerEvent(
      {
        'id': header['id'],
        'uid': header['uid'],
        'date': comp['date'],
        'season': header['season'],
        'competitions': [
          {...comp, 'venue': gameInfo['venue'], 'altGameNote': league['name']},
        ],
      },
      leagueSlug: leagueSlug,
      leagueName: strOrNull(league['name']),
    );

    final homeId = match.home.id;

    // Timeline (key events)
    final timeline = <Incident>[];
    for (final k in list(j['keyEvents']).map(map)) {
      final type = str(map(k['type'])['type']).toLowerCase();
      final typeText = str(map(k['type'])['text']);
      final participants = list(
        k['participants'],
      ).map((p) => str(map(map(p)['athlete'])['displayName'])).toList();
      String kind;
      if (k['scoringPlay'] == true || type.contains('goal')) {
        kind = 'goal';
      } else if (type.contains('red') || typeText.contains('Red')) {
        kind = 'red';
      } else if (type.contains('yellow') || typeText.contains('Yellow')) {
        kind = 'yellow';
      } else if (type.contains('substitution')) {
        kind = 'sub';
      } else if (!type.contains('delay') &&
          (type.contains('half') ||
              type.contains('kickoff') ||
              type.contains('end-regular') ||
              type.contains('extra') ||
              type.contains('full'))) {
        kind = 'period';
      } else {
        continue;
      }
      timeline.add(
        Incident(
          minute: str(map(k['clock'])['displayValue']),
          type: kind,
          player: participants.isNotEmpty ? participants.first : '',
          secondPlayer: participants.length > 1 ? participants[1] : null,
          teamId: str(map(k['team'])['id']),
          ownGoal: typeText.toLowerCase().contains('own'),
          penalty: typeText.toLowerCase().contains('penalty'),
          text: kind == 'period' ? typeText : str(k['text']),
        ),
      );
    }

    // Team stats
    final boxTeams = list(map(j['boxscore'])['teams']).map(map).toList();
    final stats = <TeamStat>[];
    if (boxTeams.length == 2) {
      final h = boxTeams.firstWhere(
        (t) => str(map(t['team'])['id']) == homeId,
        orElse: () => boxTeams[0],
      );
      final a = identical(h, boxTeams[0]) ? boxTeams[1] : boxTeams[0];
      final aMap = {
        for (final s in list(a['statistics']).map(map)) str(s['name']): s,
      };
      const wanted = [
        'possessionPct',
        'totalShots',
        'shotsOnTarget',
        'wonCorners',
        'foulsCommitted',
        'offsides',
        'yellowCards',
        'redCards',
        'saves',
        'totalPasses',
        'accuratePasses',
        'passPct',
        'totalCrosses',
        'totalLongBalls',
        'totalTackles',
        'interceptions',
        'totalClearance',
        'blockedShots',
      ];
      final hMap = {
        for (final s in list(h['statistics']).map(map)) str(s['name']): s,
      };
      for (final key in wanted) {
        final hs = hMap[key];
        final as = aMap[key];
        if (hs == null || as == null) continue;
        var hv = str(hs['displayValue']);
        var av = str(as['displayValue']);
        if (key == 'possessionPct' || key == 'passPct') {
          hv = _pct(hv);
          av = _pct(av);
        }
        stats.add(
          TeamStat(
            _statLabel(key, str(hs['label'])),
            hv,
            av,
            (numOrNull(hv) ?? 0).toDouble(),
            (numOrNull(av) ?? 0).toDouble(),
          ),
        );
      }
    }

    // Lineups
    Lineup? homeLineup;
    Lineup? awayLineup;
    for (final r in list(j['rosters']).map(map)) {
      final lineup = _lineup(r);
      if (lineup == null) continue;
      if (str(r['homeAway']) == 'home') {
        homeLineup = lineup;
      } else {
        awayLineup = lineup;
      }
    }

    // Standings snippet
    final st = map(j['standings']);
    final groups = list(st['groups'])
        .map(map)
        .map((g) {
          return StandingGroup(str(g['header']), _rows(map(g['standings'])));
        })
        .where((g) => g.rows.isNotEmpty)
        .toList();

    // Form
    List<FormGame> form(String teamId) {
      final entry = list(j['lastFiveGames'])
          .map(map)
          .firstWhere(
            (x) => str(map(x['team'])['id']) == teamId,
            orElse: () => {},
          );
      return list(entry['events']).map(map).map((e) {
          final opp = map(e['opponent']);
          return FormGame(
            id: str(e['id']),
            result: str(e['gameResult']),
            score: str(e['score']),
            opponent: str(opp['displayName']),
            opponentLogo: strOrNull(e['opponentLogo']),
            date: parseDate(e['gameDate']),
            competition: str(e['leagueAbbreviation'] ?? e['leagueName']),
            home: str(e['atVs']) == 'vs',
          );
        }).toList()
        // Newest first, matching how the form badges read.
        ..sort(
          (a, b) =>
              (b.date ?? DateTime(2000)).compareTo(a.date ?? DateTime(2000)),
        );
    }

    // Commentary (newest first)
    final commentary = list(j['commentary'])
        .map(map)
        .map((c) {
          final play = map(c['play']);
          return Commentary(
            str(map(c['time'])['displayValue']),
            str(c['text']),
            strOrNull(map(play['type'])['type']),
          );
        })
        .where((c) => c.text.isNotEmpty)
        .toList()
        .reversed
        .toList();

    final news = list(
      map(j['news'])['articles'],
    ).map(map).map(espnArticle).whereType<NewsArticle>().toList();

    return FootballMatchDetail(
      match: match,
      timeline: timeline,
      stats: stats,
      homeLineup: homeLineup,
      awayLineup: awayLineup,
      standings: groups,
      homeForm: form(match.home.id),
      awayForm: form(match.away.id),
      commentary: commentary,
      news: news,
      attendance: (numOrNull(gameInfo['attendance']) ?? 0).toInt() > 0
          ? numOrNull(gameInfo['attendance'])!.toInt()
          : null,
      leagueSlug: leagueSlug,
      roundName: strOrNull(map(header['season'])['name']),
    );
  }

  Lineup? _lineup(Map<String, dynamic> r) {
    final team = map(r['team']);
    final roster = list(r['roster']).map(map).toList();
    if (roster.isEmpty) return null;

    LineupPlayer player(Map<String, dynamic> p) {
      final a = map(p['athlete']);
      final s = {
        for (final x in list(p['stats']).map(map))
          str(x['name']): (numOrNull(x['value']) ?? 0).toInt(),
      };
      String? subMinute;
      for (final play in list(p['plays']).map(map)) {
        if (play['substitution'] == true) {
          subMinute = str(map(play['clock'])['displayValue']);
          break;
        }
      }
      return LineupPlayer(
        id: str(a['id']),
        name: str(a['displayName']),
        shortName: str(a['lastName'] ?? a['shortName'] ?? a['displayName']),
        jersey: str(p['jersey']),
        position: str(map(p['position'])['abbreviation']),
        formationPlace: int.tryParse(str(p['formationPlace'])) ?? 0,
        starter: p['starter'] == true,
        subbedIn: p['subbedIn'] == true,
        subbedOut: p['subbedOut'] == true,
        goals: s['totalGoals'] ?? 0,
        yellow: s['yellowCards'] ?? 0,
        red: s['redCards'] ?? 0,
        subMinute: subMinute,
      );
    }

    final players = roster.map(player).toList();
    return Lineup(
      teamId: str(team['id']),
      teamName: str(team['displayName']),
      logo: strOrNull(firstMap(team['logos'])['href']),
      formation: strOrNull(r['formation']),
      starters: players.where((p) => p.starter).toList()
        ..sort((a, b) => a.formationPlace.compareTo(b.formationPlace)),
      bench: players.where((p) => !p.starter).toList()
        ..sort((a, b) => (b.subbedIn ? 1 : 0).compareTo(a.subbedIn ? 1 : 0)),
    );
  }

  static String _pct(String v) {
    final n = numOrNull(v);
    if (n == null) return v;
    final pct = n <= 1 ? n * 100 : n;
    return '${pct.round()}%';
  }

  static String _statLabel(String key, String fallback) => switch (key) {
    'possessionPct' => 'Possession',
    'totalShots' => 'Shots',
    'shotsOnTarget' => 'Shots on target',
    'wonCorners' => 'Corners',
    'foulsCommitted' => 'Fouls',
    'offsides' => 'Offsides',
    'yellowCards' => 'Yellow cards',
    'redCards' => 'Red cards',
    'saves' => 'Saves',
    'totalPasses' => 'Passes',
    'accuratePasses' => 'Accurate passes',
    'passPct' => 'Pass accuracy',
    'totalCrosses' => 'Crosses',
    'totalLongBalls' => 'Long balls',
    'totalTackles' => 'Tackles',
    'interceptions' => 'Interceptions',
    'totalClearance' => 'Clearances',
    'blockedShots' => 'Blocked shots',
    _ => fallback,
  };

  // ─── Teams ────────────────────────────────────────────────────────────────

  Future<TeamInfo> team(String teamId, {String slug = 'all'}) async {
    final j = await _api.getJson(
      '$_site/$slug/teams/$teamId',
      ttl: const Duration(minutes: 10),
    );
    final t = map(j['team']);
    final leagueSlug =
        strOrNull(map(t['defaultLeague'])['slug']) ??
        (slug == 'all' ? 'eng.1' : slug);
    final next = firstMap(t['nextEvent']);
    MatchSummary? nextMatch;
    if (next.isNotEmpty) {
      nextMatch = MatchSummary.fromSoccerEvent(
        next,
        leagueSlug: strOrNull(map(next['league'])['slug']) ?? leagueSlug,
        leagueName: strOrNull(map(next['league'])['name']),
      );
    }
    return TeamInfo(
      id: str(t['id']),
      name: str(t['displayName']),
      logo: strOrNull(firstMap(t['logos'])['href']),
      location: strOrNull(t['location']),
      standingSummary: strOrNull(t['standingSummary']),
      record: strOrNull(firstMap(map(t['record'])['items'])['summary']),
      leagueSlug: leagueSlug,
      color: strOrNull(t['color']),
      nextMatch: nextMatch,
    );
  }

  /// Results ([fixtures] = false) or upcoming fixtures for a team.
  Future<List<MatchSummary>> teamSchedule(
    String teamId, {
    required String slug,
    bool fixtures = false,
  }) async {
    final q = fixtures ? '?fixture=true' : '';
    final j = await _api.getJson(
      '$_site/$slug/teams/$teamId/schedule$q',
      ttl: const Duration(minutes: 5),
    );
    final out = list(j['events']).map(map).map((e) {
      final l = map(e['league']);
      return MatchSummary.fromSoccerEvent(
        e,
        leagueSlug: strOrNull(l['slug']) ?? slug,
        leagueName: strOrNull(l['name']) ?? strOrNull(l['abbreviation']),
      );
    }).toList();
    out.sort(
      (a, b) => fixtures ? a.date.compareTo(b.date) : b.date.compareTo(a.date),
    );
    return out;
  }

  Future<List<SquadPlayer>> squad(String teamId, {required String slug}) async {
    final j = await _api.getJson(
      '$_site/$slug/teams/$teamId/roster',
      ttl: const Duration(hours: 1),
    );
    return list(j['athletes']).map(map).map((a) {
      final general = <String, String>{};
      final splits = map(map(a['statistics'])['splits']);
      for (final c in list(splits['categories']).map(map)) {
        for (final s in list(c['stats']).map(map)) {
          general[str(s['name'])] = str(s['displayValue']);
        }
      }
      return SquadPlayer(
        id: str(a['id']),
        name: str(a['displayName']),
        jersey: strOrNull(a['jersey']),
        position: str(map(a['position'])['displayName'], 'Player'),
        age: numOrNull(a['age'])?.toInt(),
        nationality: strOrNull(a['citizenship']),
        flag: strOrNull(map(a['flag'])['href']),
        headshot: strOrNull(map(a['headshot'])['href']),
        appearances: general['appearances'],
        goals: general['totalGoals'],
      );
    }).toList();
  }

  // ─── Players ──────────────────────────────────────────────────────────────

  Future<PlayerProfile> player(String id) async {
    final j = await _api.getJson(
      '$_web/athletes/$id',
      ttl: const Duration(hours: 1),
    );
    final a = map(j['athlete']);
    final team = map(a['team']);
    final league = map(j['league']);
    final summary = map(a['statsSummary']);
    final stats = list(summary['statistics'])
        .map(map)
        .map((s) => PlayerStat(str(s['displayName']), str(s['displayValue'])));
    final videos = list(j['videos']).map(map).map((v) {
      final link = strOrNull(map(map(v['links'])['web'])['href']);
      if (link == null) return null;
      return NewsArticle(
        id: str(v['id']),
        title: str(v['headline'] ?? v['title']),
        link: link,
        imageUrl: strOrNull(v['thumbnail']),
        source: 'ESPN',
        topic: NewsTopic.football,
        summary: strOrNull(v['description']),
        published: parseDate(v['originalPublishDate']),
      );
    }).whereType<NewsArticle>();
    return PlayerProfile(
      id: str(a['id']),
      name: str(a['displayName']),
      headshot: strOrNull(map(a['headshot'])['href']),
      position: strOrNull(map(a['position'])['displayName']),
      team: strOrNull(team['displayName']),
      teamLogo: strOrNull(firstMap(team['logos'])['href']),
      teamId: strOrNull(team['id']),
      jersey: strOrNull(a['displayJersey']) ?? strOrNull(a['jersey']),
      age: numOrNull(a['age'])?.toInt(),
      dob: strOrNull(a['displayDOB']),
      birthPlace: strOrNull(a['displayBirthPlace']),
      height: strOrNull(a['displayHeight']),
      weight: strOrNull(a['displayWeight']),
      nationality: strOrNull(a['citizenship']),
      flag: strOrNull(map(a['flag'])['href']),
      statsTitle: strOrNull(summary['displayName']),
      stats: stats.where((s) => s.value.isNotEmpty).toList(),
      leagueName: strOrNull(league['name']),
      leagueSlug: strOrNull(league['slug']),
      videos: videos.take(6).toList(),
    );
  }

  // ─── League news ──────────────────────────────────────────────────────────

  Future<List<NewsArticle>> leagueNews(String slug) async {
    final j = await _api.getJson(
      '$_site/$slug/news?limit=20',
      ttl: const Duration(minutes: 10),
    );
    return list(
      j['articles'],
    ).map(map).map(espnArticle).whereType<NewsArticle>().toList();
  }

  static NewsArticle? espnArticle(Map<String, dynamic> a) {
    final link = strOrNull(map(map(a['links'])['web'])['href']);
    final title = strOrNull(a['headline']);
    if (link == null || title == null) return null;
    return NewsArticle(
      id: str(a['id'], link),
      title: title,
      link: link,
      summary: strOrNull(a['description']),
      imageUrl: strOrNull(firstMap(a['images'])['url']),
      published: parseDate(a['published']),
      source: 'ESPN',
      author: strOrNull(a['byline']),
      topic: NewsTopic.football,
    );
  }
}
