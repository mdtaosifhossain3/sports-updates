import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/details.dart';
import '../models/match.dart';
import '../models/news.dart';
import '../screens/article_screen.dart';
import '../screens/cricket_match_screen.dart';
import '../screens/league_screen.dart';
import '../screens/match_screen.dart';
import '../screens/player_screen.dart';
import '../screens/team_screen.dart';

Future<T?> _push<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

void openMatch(BuildContext context, MatchSummary m) {
  if (m.sport == Sport.cricket) {
    _push(
      context,
      CricketMatchScreen(leagueId: m.leagueId, eventId: m.id, initial: m),
    );
  } else {
    _push(context, MatchScreen(eventId: m.id, slug: m.leagueSlug, initial: m));
  }
}

void openTeam(
  BuildContext context, {
  required String id,
  required String name,
  String? logo,
  String slug = 'all',
}) {
  if (id.isEmpty) return;
  _push(context, TeamScreen(teamId: id, name: name, logo: logo, slug: slug));
}

void openPlayer(
  BuildContext context, {
  required String id,
  required String name,
}) {
  if (id.isEmpty) return;
  _push(context, PlayerScreen(playerId: id, name: name));
}

void openLeague(BuildContext context, LeagueRef league) =>
    _push(context, LeagueScreen(league: league));

void openArticle(BuildContext context, NewsArticle a) =>
    _push(context, ArticleScreen(article: a));

Future<void> openExternal(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  if (!await launchUrl(uri, mode: LaunchMode.inAppBrowserView)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
