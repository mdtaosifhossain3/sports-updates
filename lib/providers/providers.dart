import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_client.dart';
import '../models/details.dart';
import '../models/match.dart';
import '../models/news.dart';
import '../services/cricket_service.dart';
import '../services/football_service.dart';
import '../services/news_service.dart';

// ─── Services ────────────────────────────────────────────────────────────────

final apiClientProvider = Provider<ApiClient>((_) => ApiClient());

final footballServiceProvider = Provider(
  (ref) => FootballService(ref.watch(apiClientProvider)),
);
final cricketServiceProvider = Provider(
  (ref) => CricketService(ref.watch(apiClientProvider)),
);
final newsServiceProvider = Provider(
  (ref) => NewsService(ref.watch(apiClientProvider)),
);

/// Drops cached HTTP responses so the next provider rebuild hits the network.
void clearHttpCache(WidgetRef ref) =>
    ref.read(apiClientProvider).invalidate((_) => true);

// ─── App state ───────────────────────────────────────────────────────────────

final sportProvider = StateProvider<Sport>((_) => Sport.football);

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

final selectedDateProvider = StateProvider<DateTime>(
  (_) => dateOnly(DateTime.now()),
);

// ─── Football ────────────────────────────────────────────────────────────────

final footballDayProvider = FutureProvider.family<List<MatchSummary>, DateTime>(
  (ref, date) => ref.watch(footballServiceProvider).matchesOn(date),
);

final footballTodayProvider = FutureProvider<List<MatchSummary>>((ref) {
  return ref.watch(footballServiceProvider).matchesOn(dateOnly(DateTime.now()));
});

final standingsProvider = FutureProvider.family<List<StandingGroup>, String>(
  (ref, slug) => ref.watch(footballServiceProvider).standings(slug),
);

final leagueCalendarProvider = FutureProvider.family<List<DateTime>, String>(
  (ref, slug) => ref.watch(footballServiceProvider).leagueCalendar(slug),
);

typedef LeagueDay = ({String slug, DateTime? date});

final leagueMatchesProvider =
    FutureProvider.family<List<MatchSummary>, LeagueDay>(
      (ref, k) => ref
          .watch(footballServiceProvider)
          .leagueMatches(k.slug, date: k.date),
    );

final leagueNewsProvider = FutureProvider.family<List<NewsArticle>, String>(
  (ref, slug) => ref.watch(footballServiceProvider).leagueNews(slug),
);

typedef EventKey = ({String id, String slug});

final footballDetailProvider = FutureProvider.autoDispose
    .family<FootballMatchDetail, EventKey>(
      (ref, k) =>
          ref.watch(footballServiceProvider).matchDetail(k.id, slug: k.slug),
    );

typedef TeamKey = ({String id, String slug});

final teamProvider = FutureProvider.autoDispose.family<TeamInfo, TeamKey>(
  (ref, k) => ref.watch(footballServiceProvider).team(k.id, slug: k.slug),
);

final teamResultsProvider = FutureProvider.autoDispose
    .family<List<MatchSummary>, TeamKey>(
      (ref, k) =>
          ref.watch(footballServiceProvider).teamSchedule(k.id, slug: k.slug),
    );

final teamFixturesProvider = FutureProvider.autoDispose
    .family<List<MatchSummary>, TeamKey>(
      (ref, k) => ref
          .watch(footballServiceProvider)
          .teamSchedule(k.id, slug: k.slug, fixtures: true),
    );

final squadProvider = FutureProvider.autoDispose
    .family<List<SquadPlayer>, TeamKey>(
      (ref, k) => ref.watch(footballServiceProvider).squad(k.id, slug: k.slug),
    );

final playerProvider = FutureProvider.autoDispose.family<PlayerProfile, String>(
  (ref, id) => ref.watch(footballServiceProvider).player(id),
);

// ─── Cricket ─────────────────────────────────────────────────────────────────

final cricketLeaguesProvider = FutureProvider<List<CricketLeague>>(
  (ref) => ref.watch(cricketServiceProvider).leagues(),
);

typedef CricketKey = ({String leagueId, String id});

final cricketDetailProvider = FutureProvider.autoDispose
    .family<CricketMatchDetail, CricketKey>(
      (ref, k) =>
          ref.watch(cricketServiceProvider).matchDetail(k.leagueId, k.id),
    );

// ─── News ────────────────────────────────────────────────────────────────────

final footballNewsProvider = FutureProvider<List<NewsArticle>>(
  (ref) => ref.watch(newsServiceProvider).fetch(NewsService.footballFeeds),
);

final cricketNewsProvider = FutureProvider<List<NewsArticle>>(
  (ref) => ref.watch(newsServiceProvider).fetch(NewsService.cricketFeeds),
);

/// Football + cricket merged, newest first.
final allNewsProvider = FutureProvider<List<NewsArticle>>((ref) async {
  final results = await Future.wait([
    ref.watch(footballNewsProvider.future).catchError((_) => <NewsArticle>[]),
    ref.watch(cricketNewsProvider.future).catchError((_) => <NewsArticle>[]),
  ]);
  final all = results.expand((x) => x).toList()
    ..sort(
      (a, b) => (b.published ?? DateTime(2000)).compareTo(
        a.published ?? DateTime(2000),
      ),
    );
  if (all.isEmpty) throw const ApiException('Could not load news right now');
  return all;
});

final articleBodyProvider = FutureProvider.autoDispose
    .family<ArticleBody, String>(
      (ref, url) => ref.watch(newsServiceProvider).fetchArticle(url),
    );

// ─── Followed teams & saved articles ─────────────────────────────────────────

class FollowedTeam {
  final String id;
  final String name;
  final String? logo;
  final String slug;
  const FollowedTeam({
    required this.id,
    required this.name,
    this.logo,
    required this.slug,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'logo': logo,
    'slug': slug,
  };

  factory FollowedTeam.fromJson(Map<String, dynamic> j) => FollowedTeam(
    id: j['id'] as String,
    name: j['name'] as String,
    logo: j['logo'] as String?,
    slug: j['slug'] as String? ?? 'all',
  );
}

class FollowedTeamsNotifier extends StateNotifier<List<FollowedTeam>> {
  FollowedTeamsNotifier() : super(const []) {
    _load();
  }

  static const _key = 'followed_teams_v1';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_key) ?? const [];
      state = raw
          .map(
            (s) =>
                FollowedTeam.fromJson(json.decode(s) as Map<String, dynamic>),
          )
          .toList();
    } catch (_) {
      state = const [];
    }
  }

  bool isFollowing(String id) => state.any((t) => t.id == id);

  Future<void> toggle(FollowedTeam team) async {
    state = isFollowing(team.id)
        ? state.where((t) => t.id != team.id).toList()
        : [...state, team];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _key,
      state.map((t) => json.encode(t.toJson())).toList(),
    );
  }
}

final followedTeamsProvider =
    StateNotifierProvider<FollowedTeamsNotifier, List<FollowedTeam>>(
      (_) => FollowedTeamsNotifier(),
    );

class SavedArticlesNotifier extends StateNotifier<List<NewsArticle>> {
  SavedArticlesNotifier() : super(const []) {
    _load();
  }

  static const _key = 'saved_articles_v1';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_key) ?? const [];
      state = raw
          .map(
            (s) => NewsArticle.fromJson(json.decode(s) as Map<String, dynamic>),
          )
          .toList();
    } catch (_) {
      state = const [];
    }
  }

  bool isSaved(String link) => state.any((a) => a.link == link);

  Future<void> toggle(NewsArticle a) async {
    state = isSaved(a.link)
        ? state.where((x) => x.link != a.link).toList()
        : [a, ...state];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _key,
      state.map((x) => json.encode(x.toJson())).toList(),
    );
  }
}

final savedArticlesProvider =
    StateNotifierProvider<SavedArticlesNotifier, List<NewsArticle>>(
      (_) => SavedArticlesNotifier(),
    );
