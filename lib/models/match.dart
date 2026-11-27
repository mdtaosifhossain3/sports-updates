import '../core/json.dart';

enum Sport { football, cricket }

enum MatchState { pre, live, post }

MatchState parseState(String? s) {
  switch (s) {
    case 'in':
      return MatchState.live;
    case 'post':
      return MatchState.post;
    default:
      return MatchState.pre;
  }
}

/// One side of a fixture.
class TeamSide {
  final String id;
  final String name;
  final String shortName;
  final String abbr;
  final String? logo;
  final String? score;
  final bool winner;
  final String? form;

  const TeamSide({
    required this.id,
    required this.name,
    required this.shortName,
    required this.abbr,
    this.logo,
    this.score,
    this.winner = false,
    this.form,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'shortName': shortName,
    'abbr': abbr,
    'logo': logo,
  };

  factory TeamSide.fromJson(Map<String, dynamic> j) => TeamSide(
    id: str(j['id']),
    name: str(j['name']),
    shortName: str(j['shortName']),
    abbr: str(j['abbr']),
    logo: strOrNull(j['logo']),
  );
}

/// A goal / card / substitution shown on a match card or timeline.
class Incident {
  final String minute;
  final String type; // goal | yellow | red | sub | other
  final String player;
  final String? secondPlayer;
  final String teamId;
  final bool ownGoal;
  final bool penalty;
  final String text;

  const Incident({
    required this.minute,
    required this.type,
    required this.player,
    required this.teamId,
    this.secondPlayer,
    this.ownGoal = false,
    this.penalty = false,
    this.text = '',
  });

  bool get isGoal => type == 'goal';
}

/// A fixture as shown in lists, for either sport.
class MatchSummary {
  final String id;
  final Sport sport;
  final String leagueId;
  final String leagueSlug;
  final String leagueName;
  final DateTime date;
  final MatchState state;
  final String clock; // e.g. 71' / FT / HT
  final String statusDetail;
  final TeamSide home;
  final TeamSide away;
  final String? venue;
  final String? city;
  final List<Incident> incidents;
  final String? title; // cricket: "33rd Match"
  final String? note; // cricket: result / toss text

  const MatchSummary({
    required this.id,
    required this.sport,
    required this.leagueId,
    required this.leagueSlug,
    required this.leagueName,
    required this.date,
    required this.state,
    required this.clock,
    required this.statusDetail,
    required this.home,
    required this.away,
    this.venue,
    this.city,
    this.incidents = const [],
    this.title,
    this.note,
  });

  bool get isLive => state == MatchState.live;
  bool get isFinished => state == MatchState.post;
  bool get isUpcoming => state == MatchState.pre;

  List<Incident> goalsFor(String teamId) =>
      incidents.where((i) => i.isGoal && i.teamId == teamId).toList();

  // ─── ESPN soccer scoreboard event ────────────────────────────────────────
  factory MatchSummary.fromSoccerEvent(
    Map<String, dynamic> e, {
    String? leagueSlug,
    String? leagueName,
  }) {
    final comp = firstMap(e['competitions']);
    final status = map(comp['status'] ?? e['status']);
    final type = map(status['type']);
    final competitors = list(comp['competitors']).map(map).toList();
    final homeJ = competitors.firstWhere(
      (c) => c['homeAway'] == 'home',
      orElse: () => competitors.isNotEmpty ? competitors.first : {},
    );
    final awayJ = competitors.firstWhere(
      (c) => c['homeAway'] == 'away',
      orElse: () => competitors.length > 1 ? competitors[1] : {},
    );
    final state = parseState(strOrNull(type['state']));

    final incidents = list(comp['details']).map(map).map((d) {
      var athletes = list(d['athletesInvolved']).map(map).toList();
      if (athletes.isEmpty) {
        athletes = list(
          d['participants'],
        ).map((p) => map(map(p)['athlete'])).toList();
      }
      final isGoal = d['scoringPlay'] == true;
      final t = isGoal
          ? 'goal'
          : d['redCard'] == true
          ? 'red'
          : d['yellowCard'] == true
          ? 'yellow'
          : 'other';
      return Incident(
        minute: str(map(d['clock'])['displayValue']),
        type: t,
        player: athletes.isNotEmpty
            ? str(athletes.first['shortName'] ?? athletes.first['displayName'])
            : '',
        teamId: str(map(d['team'])['id']),
        ownGoal: d['ownGoal'] == true,
        penalty: d['penaltyKick'] == true,
        text: str(map(d['type'])['text']),
      );
    }).toList();

    final venue = map(comp['venue']);
    final uid = str(e['uid']);
    final leagueIdMatch = RegExp(r'l:(\d+)').firstMatch(uid);

    return MatchSummary(
      id: str(e['id']),
      sport: Sport.football,
      leagueId: leagueIdMatch?.group(1) ?? '',
      leagueSlug: leagueSlug ?? 'all',
      leagueName:
          leagueName ??
          strOrNull(comp['altGameNote']) ??
          _prettySeason(str(map(e['season'])['slug'])),
      date: parseDate(e['date']) ?? DateTime.now(),
      state: state,
      clock: state == MatchState.live
          ? _liveClock(type, status)
          : state == MatchState.post
          ? _shortStatus(type)
          : '',
      statusDetail: str(type['detail']),
      home: _soccerSide(homeJ),
      away: _soccerSide(awayJ),
      venue: strOrNull(venue['fullName']),
      city: strOrNull(map(venue['address'])['city']),
      incidents: incidents,
    );
  }

  // ─── ESPN cricket header event ───────────────────────────────────────────
  factory MatchSummary.fromCricketEvent(
    Map<String, dynamic> e, {
    required String leagueId,
    required String leagueName,
  }) {
    final competitors = list(e['competitors']).map(map).toList();
    competitors.sort(
      (a, b) => (num.tryParse(str(a['order'])) ?? 0).compareTo(
        num.tryParse(str(b['order'])) ?? 0,
      ),
    );
    final state = parseState(strOrNull(e['status']));
    final full = map(e['fullStatus']);
    TeamSide side(Map<String, dynamic> c) => TeamSide(
      id: str(c['id']),
      name: str(c['displayName']),
      shortName: str(c['displayName']),
      abbr: str(c['abbreviation']),
      logo: strOrNull(c['logo']),
      score: strOrNull(c['score']),
      winner: c['winner'] == true,
    );
    return MatchSummary(
      id: str(e['id']),
      sport: Sport.cricket,
      leagueId: leagueId,
      leagueSlug: leagueId,
      leagueName: leagueName,
      date: parseDate(e['date']) ?? DateTime.now(),
      state: state,
      clock: state == MatchState.live
          ? 'LIVE'
          : state == MatchState.post
          ? 'Result'
          : '',
      statusDetail: str(e['summary']),
      home: competitors.isNotEmpty
          ? side(competitors[0])
          : const TeamSide(id: '', name: 'TBA', shortName: 'TBA', abbr: ''),
      away: competitors.length > 1
          ? side(competitors[1])
          : const TeamSide(id: '', name: 'TBA', shortName: 'TBA', abbr: ''),
      venue: strOrNull(e['location']),
      title: strOrNull(e['title']),
      note:
          strOrNull(e['summary']) ??
          strOrNull(full['summary']) ??
          strOrNull(e['description']),
    );
  }

  static TeamSide _soccerSide(Map<String, dynamic> c) {
    final team = map(c['team']);
    String? logo = strOrNull(team['logo']);
    logo ??= strOrNull(firstMap(team['logos'])['href']);
    final teamId = strOrNull(team['id']);
    if (logo == null && teamId != null) {
      logo = 'https://a.espncdn.com/i/teamlogos/soccer/500/$teamId.png';
    }
    return TeamSide(
      id: str(team['id'] ?? c['id']),
      name: str(team['displayName'] ?? team['name']),
      shortName: str(
        team['shortDisplayName'] ?? team['displayName'] ?? team['name'],
      ),
      abbr: str(team['abbreviation']),
      logo: logo,
      score: strOrNull(
        c['score'] is Map ? c['score']['displayValue'] : c['score'],
      ),
      winner: c['winner'] == true,
      form: strOrNull(c['form']),
    );
  }

  static String _liveClock(Map<String, dynamic> type, Map<String, dynamic> s) {
    final short = str(type['shortDetail']);
    if (short == 'HT' || short.toLowerCase().contains('half')) return 'HT';
    final c = strOrNull(s['displayClock']);
    return c ?? 'LIVE';
  }

  static String _shortStatus(Map<String, dynamic> type) {
    final short = strOrNull(type['shortDetail']) ?? 'FT';
    if (short.length > 6) {
      final name = str(type['name']);
      if (name.contains('PEN')) return 'Pens';
      if (name.contains('AET') || name.contains('EXTRA')) return 'AET';
      if (name.contains('POSTPONED')) return 'PP';
      if (name.contains('CANCEL')) return 'Canc';
      return 'FT';
    }
    return short;
  }

  static String _prettySeason(String slug) {
    final cleaned = slug.replaceFirst(RegExp(r'^\d{4}(-\d{2})?-'), '');
    return cleaned
        .split('-')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }
}
