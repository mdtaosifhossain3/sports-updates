import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/format.dart';
import '../models/details.dart';
import '../providers/providers.dart';
import '../services/cricket_service.dart';
import '../theme/app_colors.dart';
import '../widgets/blue_header.dart';
import '../widgets/common.dart';
import '../widgets/match_card.dart';
import '../widgets/news_tiles.dart';
import '../widgets/standings_table.dart';

class LeagueScreen extends StatelessWidget {
  final LeagueRef league;
  const LeagueScreen({super.key, required this.league});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: BlueAppBar(
          showBack: true,
          title: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: TeamLogo(league.logo, name: league.name, size: 24),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      league.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (league.country.isNotEmpty)
                      Text(
                        league.country,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 11.5,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          tabs: const ['Matches', 'Table', 'News'],
        ),
        body: TabBarView(
          children: [
            _LeagueMatches(slug: league.slug),
            _LeagueTable(slug: league.slug),
            _LeagueNews(slug: league.slug),
          ],
        ),
      ),
    );
  }
}

class _LeagueMatches extends ConsumerStatefulWidget {
  final String slug;
  const _LeagueMatches({required this.slug});

  @override
  ConsumerState<_LeagueMatches> createState() => _LeagueMatchesState();
}

class _LeagueMatchesState extends ConsumerState<_LeagueMatches>
    with AutomaticKeepAliveClientMixin {
  DateTime? _selected;
  final _scroll = ScrollController();
  bool _scrolled = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  DateTime _defaultDate(List<DateTime> dates) {
    final today = dateOnly(DateTime.now());
    return dates.firstWhere(
      (d) => !d.isBefore(today),
      orElse: () => dates.last,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final cal = ref.watch(leagueCalendarProvider(widget.slug));
    if (cal.isLoading) {
      return ListView(
        children: const [SizedBox(height: 16), SkeletonList(count: 4)],
      );
    }
    final dates = cal.valueOrNull ?? const <DateTime>[];
    final selected = _selected ?? (dates.isEmpty ? null : _defaultDate(dates));
    final matches = ref.watch(
      leagueMatchesProvider((slug: widget.slug, date: selected)),
    );

    if (!_scrolled && dates.isNotEmpty && selected != null) {
      _scrolled = true;
      final idx = dates.indexOf(selected);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients && idx > 0) {
          _scroll.jumpTo(
            (idx * 64.0 - 120).clamp(0, _scroll.position.maxScrollExtent),
          );
        }
      });
    }

    return Column(
      children: [
        if (dates.isNotEmpty)
          Container(
            color: context.palette.card,
            height: 50 + 22 * MediaQuery.textScalerOf(context).scale(1),
            child: ListView.builder(
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              itemCount: dates.length,
              itemBuilder: (_, i) {
                final d = dates[i];
                final isSel = selected != null && isSameDay(d, selected);
                return _DayChip(
                  date: d,
                  selected: isSel,
                  onTap: () => setState(() => _selected = d),
                );
              },
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              clearHttpCache(ref);
              return ref
                  .refresh(
                    leagueMatchesProvider((
                      slug: widget.slug,
                      date: selected,
                    )).future,
                  )
                  .then((_) {});
            },
            child: matches.when(
              loading: () => ListView(
                children: const [SizedBox(height: 16), SkeletonList(count: 4)],
              ),
              error: (e, _) => ListView(
                children: [
                  MessageView.error(
                    e,
                    onRetry: () => ref.invalidate(
                      leagueMatchesProvider((
                        slug: widget.slug,
                        date: selected,
                      )),
                    ),
                  ),
                ],
              ),
              data: (list) => list.isEmpty
                  ? ListView(
                      children: const [
                        MessageView(
                          icon: Icons.event_busy_rounded,
                          title: 'No fixtures on this day',
                        ),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.only(top: 16, bottom: 24),
                      children: list
                          .map((m) => MatchCard(m, showLeague: false))
                          .toList(),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  final DateTime date;
  final bool selected;
  final VoidCallback onTap;
  const _DayChip({
    required this.date,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isToday = isSameDay(date, DateTime.now());
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 58,
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : p.cardAlt,
          borderRadius: BorderRadius.circular(12),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isToday
                    ? 'TODAY'
                    : DateFormat('EEE').format(date).toUpperCase(),
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white70 : p.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                DateFormat('d MMM').format(date),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : p.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LeagueTable extends ConsumerWidget {
  final String slug;
  const _LeagueTable({required this.slug});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(standingsProvider(slug));
    return RefreshIndicator(
      onRefresh: () async {
        clearHttpCache(ref);
        return ref.refresh(standingsProvider(slug).future).then((_) {});
      },
      child: async.when(
        loading: () => ListView(
          children: const [
            SizedBox(height: 16),
            SkeletonList(count: 1, height: 500),
          ],
        ),
        error: (e, _) => ListView(
          children: [
            MessageView.error(
              e,
              onRetry: () => ref.invalidate(standingsProvider(slug)),
            ),
          ],
        ),
        data: (groups) => groups.isEmpty
            ? ListView(
                children: const [
                  MessageView(
                    icon: Icons.table_chart_outlined,
                    title: 'No table available',
                    subtitle: 'This competition doesn’t have a league table.',
                  ),
                ],
              )
            : ListView(
                padding: const EdgeInsets.only(top: 16, bottom: 24),
                children: groups
                    .map((g) => StandingsTable(group: g, slug: slug))
                    .toList(),
              ),
      ),
    );
  }
}

class _LeagueNews extends ConsumerWidget {
  final String slug;
  const _LeagueNews({required this.slug});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(leagueNewsProvider(slug));
    return async.when(
      loading: () => ListView(
        children: const [
          SizedBox(height: 16),
          SkeletonList(count: 4, height: 90),
        ],
      ),
      error: (e, _) => MessageView.error(
        e,
        onRetry: () => ref.invalidate(leagueNewsProvider(slug)),
      ),
      data: (items) => items.isEmpty
          ? const MessageView(
              icon: Icons.article_outlined,
              title: 'No stories yet',
            )
          : ListView(
              padding: const EdgeInsets.only(top: 16, bottom: 24),
              children: [
                NewsHeroCard(items.first),
                ...items.skip(1).map(NewsListTile.new),
              ],
            ),
    );
  }
}

// ─── Cricket series ──────────────────────────────────────────────────────────

class CricketLeagueScreen extends ConsumerWidget {
  final CricketLeague league;
  const CricketLeagueScreen({super.key, required this.league});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Refresh from the provider so live scores stay current.
    final latest = ref
        .watch(cricketLeaguesProvider)
        .valueOrNull
        ?.firstWhere((l) => l.id == league.id, orElse: () => league);
    final l = latest ?? league;
    final matches = [...l.matches]..sort((a, b) => a.date.compareTo(b.date));

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: BlueAppBar(
          showBack: true,
          titleText: l.name,
          tabs: const ['Matches', 'Table'],
        ),
        body: TabBarView(
          children: [
            RefreshIndicator(
              onRefresh: () async {
                clearHttpCache(ref);
                return ref.refresh(cricketLeaguesProvider.future).then((_) {});
              },
              child: ListView(
                padding: const EdgeInsets.only(top: 16, bottom: 24),
                children: matches.map(CricketMatchCard.new).toList(),
              ),
            ),
            matches.isEmpty
                ? const MessageView(
                    icon: Icons.table_chart_outlined,
                    title: 'No table',
                  )
                : _CricketTable(leagueId: l.id, eventId: matches.first.id),
          ],
        ),
      ),
    );
  }
}

class _CricketTable extends ConsumerWidget {
  final String leagueId;
  final String eventId;
  const _CricketTable({required this.leagueId, required this.eventId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (leagueId: leagueId, id: eventId);
    final async = ref.watch(cricketDetailProvider(key));
    return async.when(
      loading: () => ListView(
        children: const [
          SizedBox(height: 16),
          SkeletonList(count: 1, height: 360),
        ],
      ),
      error: (e, _) => MessageView.error(
        e,
        onRetry: () => ref.invalidate(cricketDetailProvider(key)),
      ),
      data: (d) => d.standings.isEmpty
          ? const MessageView(
              icon: Icons.table_chart_outlined,
              title: 'No points table',
              subtitle: 'This series doesn’t have a points table.',
            )
          : ListView(
              padding: const EdgeInsets.only(top: 16, bottom: 24),
              children: d.standings
                  .map((g) => StandingsTable(group: g, cricket: true))
                  .toList(),
            ),
    );
  }
}
