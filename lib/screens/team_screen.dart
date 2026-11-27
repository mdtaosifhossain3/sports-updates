import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/nav.dart';
import '../models/details.dart';
import '../models/match.dart';
import '../providers/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/blue_header.dart';
import '../widgets/common.dart';
import '../widgets/match_card.dart';
import '../widgets/standings_table.dart';

class TeamScreen extends ConsumerWidget {
  final String teamId;
  final String name;
  final String? logo;
  final String slug;

  const TeamScreen({
    super.key,
    required this.teamId,
    required this.name,
    this.logo,
    this.slug = 'all',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (id: teamId, slug: slug == 'all' ? 'all' : slug);
    final info = ref.watch(teamProvider(key));
    final team = info.valueOrNull;
    final leagueSlug = team?.leagueSlug;
    final following = ref
        .watch(followedTeamsProvider)
        .any((t) => t.id == teamId);

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverAppBar(
              pinned: true,
              expandedHeight:
                  205 + 45 * MediaQuery.textScalerOf(context).scale(1),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              systemOverlayStyle: SystemUiOverlayStyle.light,
              title: Text(
                team?.name ?? name,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: HeaderIconButton(
                    icon: following
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    tooltip: following ? 'Unfollow' : 'Follow',
                    filled: true,
                    onTap: () {
                      ref
                          .read(followedTeamsProvider.notifier)
                          .toggle(
                            FollowedTeam(
                              id: teamId,
                              name: team?.name ?? name,
                              logo: team?.logo ?? logo,
                              slug: leagueSlug ?? slug,
                            ),
                          );
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            behavior: SnackBarBehavior.floating,
                            content: Text(
                              following
                                  ? 'Removed ${team?.name ?? name} from Following'
                                  : 'Following ${team?.name ?? name}',
                            ),
                          ),
                        );
                    },
                  ),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.pin,
                background: HexBackground(
                  child: SafeArea(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 24),
                        Container(
                          width: 84,
                          height: 84,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.15),
                                blurRadius: 16,
                              ),
                            ],
                          ),
                          child: TeamLogo(
                            team?.logo ?? logo,
                            name: name,
                            size: 60,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          team?.name ?? name,
                          style: const TextStyle(
                            fontFamily: AppFonts.display,
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (team?.standingSummary != null ||
                            team?.record != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              [
                                if (team?.standingSummary != null)
                                  team!.standingSummary!,
                                if (team?.record != null)
                                  'W-D-L ${team!.record}',
                              ].join('  ·  '),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.75),
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        const SizedBox(height: 46),
                      ],
                    ),
                  ),
                ),
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(46),
                child: Container(
                  color: context.palette.card,
                  child: TabBar(
                    isScrollable: false,
                    labelColor: AppColors.primary,
                    unselectedLabelColor: context.palette.textMuted,
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                    indicatorColor: AppColors.accent,
                    indicatorWeight: 3,
                    indicatorSize: TabBarIndicatorSize.label,
                    dividerColor: context.palette.border,
                    tabs: const [
                      Tab(text: 'Overview'),
                      Tab(text: 'Matches'),
                      Tab(text: 'Squad'),
                      Tab(text: 'Table'),
                    ],
                  ),
                ),
              ),
            ),
          ],
          body: info.when(
            loading: () => ListView(
              children: const [
                SizedBox(height: 16),
                SkeletonList(count: 3, height: 130),
              ],
            ),
            error: (e, _) => MessageView.error(
              e,
              onRetry: () => ref.invalidate(teamProvider(key)),
            ),
            data: (t) {
              final tk = (id: teamId, slug: t.leagueSlug);
              return TabBarView(
                children: [
                  _Overview(team: t, tk: tk),
                  _Matches(tk: tk),
                  _Squad(tk: tk),
                  _Table(team: t),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Overview extends ConsumerWidget {
  final TeamInfo team;
  final TeamKey tk;
  const _Overview({required this.team, required this.tk});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final results = ref.watch(teamResultsProvider(tk));
    final fixtures = ref.watch(teamFixturesProvider(tk));
    final table = ref.watch(standingsProvider(team.leagueSlug));

    final next =
        team.nextMatch ??
        fixtures.valueOrNull?.where((m) => !m.isFinished).firstOrNull;

    final played = (results.valueOrNull ?? const <MatchSummary>[])
        .where((m) => m.isFinished)
        .take(5)
        .toList();

    final group = table.valueOrNull?.firstWhere(
      (g) => g.rows.any((r) => r.teamId == team.id),
      orElse: () => const StandingGroup('', []),
    );

    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 28),
      children: [
        if (next != null) ...[
          const SectionTitle('Next match'),
          MatchCard(next),
        ],
        if (played.isNotEmpty) ...[
          const SectionTitle('Previous games'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: played.reversed.map((m) {
                final home = m.home.id == team.id;
                final opp = home ? m.away : m.home;
                final mine =
                    int.tryParse((home ? m.home.score : m.away.score) ?? '') ??
                    0;
                final theirs =
                    int.tryParse((home ? m.away.score : m.home.score) ?? '') ??
                    0;
                final r = mine > theirs
                    ? 'W'
                    : mine < theirs
                    ? 'L'
                    : 'D';
                return GestureDetector(
                  onTap: () => openMatch(context, m),
                  child: Column(
                    children: [
                      TeamLogo(opp.logo, name: opp.name, size: 30),
                      const SizedBox(height: 6),
                      Text(
                        '$mine:$theirs',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: p.text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      FormBadge(r, size: 18),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
        if (group != null && group.rows.isNotEmpty) ...[
          const SectionTitle('Point table'),
          StandingsTable(
            group: _around(group, team.id),
            highlightIds: {team.id},
            slug: team.leagueSlug,
          ),
        ],
        if (next == null && played.isEmpty && results.isLoading)
          const SkeletonList(count: 2),
      ],
    );
  }

  /// Shows up to 5 rows centred on the team.
  StandingGroup _around(StandingGroup g, String id) {
    final i = g.rows.indexWhere((r) => r.teamId == id);
    if (i < 0 || g.rows.length <= 5) return g;
    final start = (i - 2).clamp(0, g.rows.length - 5);
    return StandingGroup(g.name, g.rows.sublist(start, start + 5));
  }
}

class _Matches extends ConsumerWidget {
  final TeamKey tk;
  const _Matches({required this.tk});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(teamResultsProvider(tk));
    final fixtures = ref.watch(teamFixturesProvider(tk));
    if (results.isLoading && fixtures.isLoading) {
      return ListView(children: const [SizedBox(height: 16), SkeletonList()]);
    }
    final upcoming = (fixtures.valueOrNull ?? const <MatchSummary>[])
        .where((m) => !m.isFinished)
        .take(10)
        .toList();
    final past = (results.valueOrNull ?? const <MatchSummary>[])
        .where((m) => m.isFinished)
        .toList();
    if (upcoming.isEmpty && past.isEmpty) {
      if (results.hasError) {
        return MessageView.error(
          results.error!,
          onRetry: () => ref.invalidate(teamResultsProvider(tk)),
        );
      }
      return const MessageView(
        icon: Icons.event_busy_rounded,
        title: 'No matches found',
      );
    }
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 28),
      children: [
        if (upcoming.isNotEmpty) ...[
          const SectionTitle('Upcoming'),
          ...upcoming.map((m) => MatchCard(m, showVenue: false)),
        ],
        if (past.isNotEmpty) ...[
          const SectionTitle('Results'),
          ...past.map((m) => MatchCard(m, showVenue: false, showDate: true)),
        ],
      ],
    );
  }
}

class _Squad extends ConsumerWidget {
  final TeamKey tk;
  const _Squad({required this.tk});

  static const _order = ['Goalkeeper', 'Defender', 'Midfielder', 'Forward'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(squadProvider(tk));
    final p = context.palette;
    return async.when(
      loading: () => ListView(
        children: const [SizedBox(height: 16), SkeletonList(height: 64)],
      ),
      error: (e, _) => MessageView.error(
        e,
        onRetry: () => ref.invalidate(squadProvider(tk)),
      ),
      data: (players) {
        if (players.isEmpty) {
          return const MessageView(
            icon: Icons.groups_outlined,
            title: 'Squad unavailable',
          );
        }
        final groups = <String, List<SquadPlayer>>{};
        for (final pl in players) {
          groups.putIfAbsent(pl.position, () => []).add(pl);
        }
        final keys = groups.keys.toList()
          ..sort((a, b) {
            int idx(String k) {
              final i = _order.indexWhere((o) => k.contains(o));
              return i < 0 ? 9 : i;
            }

            return idx(a).compareTo(idx(b));
          });
        return ListView(
          padding: const EdgeInsets.only(bottom: 28),
          children: keys.expand((k) {
            final list = groups[k]!
              ..sort(
                (a, b) => (int.tryParse(a.jersey ?? '') ?? 99).compareTo(
                  int.tryParse(b.jersey ?? '') ?? 99,
                ),
              );
            return [
              SectionTitle(k.endsWith('s') ? k : '${k}s'),
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: list.map((pl) {
                    return ListTile(
                      onTap: () =>
                          openPlayer(context, id: pl.id, name: pl.name),
                      leading: CircleAvatar(
                        radius: 20,
                        backgroundColor: p.chip,
                        child: Text(
                          pl.jersey ?? '–',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: p.text,
                          ),
                        ),
                      ),
                      title: Text(
                        pl.name,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: p.text,
                        ),
                      ),
                      subtitle: Row(
                        children: [
                          if (pl.flag != null) ...[
                            NetImage(
                              pl.flag,
                              width: 16,
                              height: 11,
                              fit: BoxFit.cover,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            child: Text(
                              [
                                if (pl.nationality != null) pl.nationality!,
                                if (pl.age != null) '${pl.age} yrs',
                              ].join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: p.textFaint,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ];
          }).toList(),
        );
      },
    );
  }
}

class _Table extends ConsumerWidget {
  final TeamInfo team;
  const _Table({required this.team});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(standingsProvider(team.leagueSlug));
    return async.when(
      loading: () => ListView(
        children: const [
          SizedBox(height: 16),
          SkeletonList(count: 1, height: 480),
        ],
      ),
      error: (e, _) => MessageView.error(
        e,
        onRetry: () => ref.invalidate(standingsProvider(team.leagueSlug)),
      ),
      data: (groups) {
        final mine = groups
            .where((g) => g.rows.any((r) => r.teamId == team.id))
            .toList();
        final shown = mine.isNotEmpty ? mine : groups;
        if (shown.isEmpty) {
          return const MessageView(
            icon: Icons.table_chart_outlined,
            title: 'No table available',
          );
        }
        return ListView(
          padding: const EdgeInsets.only(top: 16, bottom: 28),
          children: [
            ...shown.map(
              (g) => StandingsTable(
                group: g,
                highlightIds: {team.id},
                slug: team.leagueSlug,
              ),
            ),
          ],
        );
      },
    );
  }
}
