import 'match.dart';
import 'news.dart';

// ─── Standings ───────────────────────────────────────────────────────────────

class StandingRow {
  final int rank;
  final String teamId;
  final String team;
  final String? logo;
  final int played, won, drawn, lost;
  final int? goalsFor, goalsAgainst;
  final String goalDiff;
  final int points;
  final String? noteColor;
  final String? noteText;
  final String? extra; // cricket: NRR

  const StandingRow({
    required this.rank,
    required this.teamId,
    required this.team,
    this.logo,
    required this.played,
    required this.won,
    required this.drawn,
    required this.lost,
    this.goalsFor,
    this.goalsAgainst,
    required this.goalDiff,
    required this.points,
    this.noteColor,
    this.noteText,
    this.extra,
  });
}

class StandingGroup {
  final String name;
  final List<StandingRow> rows;
  const StandingGroup(this.name, this.rows);
}

// ─── Football match detail ───────────────────────────────────────────────────

class TeamStat {
  final String label;
  final String home;
  final String away;
  final double homeValue;
  final double awayValue;
  const TeamStat(
    this.label,
    this.home,
    this.away,
    this.homeValue,
    this.awayValue,
  );
}

class LineupPlayer {
  final String id;
  final String name;
  final String shortName;
  final String jersey;
  final String position; // abbreviation
  final int formationPlace;
  final bool starter;
  final bool subbedIn;
  final bool subbedOut;
  final int goals;
  final int yellow;
  final int red;
  final String? subMinute;

  const LineupPlayer({
    required this.id,
    required this.name,
    required this.shortName,
    required this.jersey,
    required this.position,
    required this.formationPlace,
    required this.starter,
    required this.subbedIn,
    required this.subbedOut,
    this.goals = 0,
    this.yellow = 0,
    this.red = 0,
    this.subMinute,
  });
}

class Lineup {
  final String teamId;
  final String teamName;
  final String? logo;
  final String? formation;
  final List<LineupPlayer> starters;
  final List<LineupPlayer> bench;
  const Lineup({
    required this.teamId,
    required this.teamName,
    this.logo,
    this.formation,
    required this.starters,
    required this.bench,
  });
}

class FormGame {
  final String id;
  final String result; // W D L
  final String score;
  final String opponent;
  final String? opponentLogo;
  final DateTime? date;
  final String competition;
  final bool home;
  const FormGame({
    required this.id,
    required this.result,
    required this.score,
    required this.opponent,
    this.opponentLogo,
    this.date,
    required this.competition,
    required this.home,
  });
}

class Commentary {
  final String minute;
  final String text;
  final String? type;
  const Commentary(this.minute, this.text, this.type);
}

class FootballMatchDetail {
  final MatchSummary match;
  final List<Incident> timeline;
  final List<TeamStat> stats;
  final Lineup? homeLineup;
  final Lineup? awayLineup;
  final List<StandingGroup> standings;
  final List<FormGame> homeForm;
  final List<FormGame> awayForm;
  final List<Commentary> commentary;
  final List<NewsArticle> news;
  final int? attendance;
  final String? leagueSlug;
  final String? roundName;

  const FootballMatchDetail({
    required this.match,
    required this.timeline,
    required this.stats,
    this.homeLineup,
    this.awayLineup,
    required this.standings,
    required this.homeForm,
    required this.awayForm,
    required this.commentary,
    required this.news,
    this.attendance,
    this.leagueSlug,
    this.roundName,
  });
}

// ─── Cricket match detail ────────────────────────────────────────────────────

class BatterLine {
  final String name;
  final String dismissal;
  final String runs, balls, fours, sixes, strikeRate;
  final bool notOut;
  const BatterLine({
    required this.name,
    required this.dismissal,
    required this.runs,
    required this.balls,
    required this.fours,
    required this.sixes,
    required this.strikeRate,
    required this.notOut,
  });
}

class BowlerLine {
  final String name;
  final String overs, maidens, runs, wickets, economy;
  const BowlerLine({
    required this.name,
    required this.overs,
    required this.maidens,
    required this.runs,
    required this.wickets,
    required this.economy,
  });
}

class Innings {
  final int number;
  final String battingTeam;
  final String? battingLogo;
  final String score;
  final String overs;
  final String description;
  final String? target;
  final List<BatterLine> batters;
  final List<BowlerLine> bowlers;
  const Innings({
    required this.number,
    required this.battingTeam,
    this.battingLogo,
    required this.score,
    required this.overs,
    required this.description,
    this.target,
    required this.batters,
    required this.bowlers,
  });
}

class SquadMember {
  final String name;
  final String role;
  final bool captain;
  final bool keeper;
  const SquadMember(this.name, this.role, this.captain, this.keeper);
}

class CricketMatchDetail {
  final MatchSummary match;
  final List<Innings> innings;
  final Map<String, List<SquadMember>> squads; // team name -> players
  final List<StandingGroup> standings;
  final List<String> notes;
  final String? venue;
  final String? description;
  const CricketMatchDetail({
    required this.match,
    required this.innings,
    required this.squads,
    required this.standings,
    required this.notes,
    this.venue,
    this.description,
  });
}

// ─── Team & player ───────────────────────────────────────────────────────────

class TeamInfo {
  final String id;
  final String name;
  final String? logo;
  final String? location;
  final String? standingSummary;
  final String? record;
  final String leagueSlug;
  final String? color;
  final MatchSummary? nextMatch;
  const TeamInfo({
    required this.id,
    required this.name,
    this.logo,
    this.location,
    this.standingSummary,
    this.record,
    required this.leagueSlug,
    this.color,
    this.nextMatch,
  });
}

class SquadPlayer {
  final String id;
  final String name;
  final String? jersey;
  final String position;
  final int? age;
  final String? nationality;
  final String? flag;
  final String? headshot;
  final String? appearances;
  final String? goals;
  const SquadPlayer({
    required this.id,
    required this.name,
    this.jersey,
    required this.position,
    this.age,
    this.nationality,
    this.flag,
    this.headshot,
    this.appearances,
    this.goals,
  });
}

class PlayerStat {
  final String label;
  final String value;
  const PlayerStat(this.label, this.value);
}

class PlayerProfile {
  final String id;
  final String name;
  final String? headshot;
  final String? position;
  final String? team;
  final String? teamLogo;
  final String? teamId;
  final String? jersey;
  final int? age;
  final String? dob;
  final String? birthPlace;
  final String? height;
  final String? weight;
  final String? nationality;
  final String? flag;
  final String? statsTitle;
  final List<PlayerStat> stats;
  final String? leagueName;
  final String? leagueSlug;
  final List<NewsArticle> videos;

  const PlayerProfile({
    required this.id,
    required this.name,
    this.headshot,
    this.position,
    this.team,
    this.teamLogo,
    this.teamId,
    this.jersey,
    this.age,
    this.dob,
    this.birthPlace,
    this.height,
    this.weight,
    this.nationality,
    this.flag,
    this.statsTitle,
    this.stats = const [],
    this.leagueName,
    this.leagueSlug,
    this.videos = const [],
  });
}

class LeagueRef {
  final String slug;
  final String name;
  final String? logo;
  final String country;
  final Sport sport;
  const LeagueRef(
    this.slug,
    this.name, {
    this.logo,
    this.country = '',
    this.sport = Sport.football,
  });
}
