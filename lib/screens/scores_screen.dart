import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/nav.dart';
import '../models/details.dart';
import '../models/match.dart';
import '../providers/providers.dart';
import '../services/cricket_service.dart';
import '../services/football_service.dart';
import '../theme/app_colors.dart';
import '../widgets/blue_header.dart';
import '../widgets/common.dart';
import '../widgets/date_picker.dart';
import '../widgets/match_card.dart';
import '../widgets/news_tiles.dart';
import 'league_screen.dart';

class ScoresScreen extends ConsumerStatefulWidget {
  const ScoresScreen({super.key});

  @override
  ConsumerState<ScoresScreen> createState() => _ScoresScreenState();
}

class _ScoresScreenState extends ConsumerState<ScoresScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _pickSport() {
    final current = ref.read(sportProvider);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.palette.card,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                child: Text(
                  'Choose sport',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: ctx.palette.text,
                  ),
                ),
              ),
              for (final s in Sport.values)
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  leading: Icon(
                    s == Sport.football
                        ? Icons.sports_soccer_rounded
                        : Icons.sports_cricket_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    s == Sport.football ? 'Football' : 'Cricket',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: s == current
                      ? const Icon(Icons.check_circle, color: AppColors.primary)
                      : null,
                  onTap: () {
                    ref.read(sportProvider.notifier).state = s;
                    Navigator.pop(ctx);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sport = ref.watch(sportProvider);
    final football = sport == Sport.football;

    return Scaffold(
      appBar: BlueAppBar(
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: _SportChip(sport: sport, onTap: _pickSport),
        ),
        title: const SizedBox.shrink(),
        actions: [
          HeaderIconButton(
            icon: Icons.refresh_rounded,
            tooltip: 'Refresh',
            onTap: () {
              clearHttpCache(ref);
              ref.invalidate(footballTodayProvider);
              ref.invalidate(footballDayProvider);
              ref.invalidate(cricketLeaguesProvider);
            },
          ),
        ],
        tabs: const ['Live', 'Matches', 'Leagues'],
        controller: _tabs,
      ),
      body: TabBarView(
        controller: _tabs,
        children: football
            ? const [_FootballLive(), _FootballMatches(), _FootballLeagues()]
            : const [_CricketLive(), _CricketMatches(), _CricketLeagues()],
      ),
    );
  }
}

class _SportChip extends StatelessWidget {
  final Sport sport;
  final VoidCallback onTap;
  const _SportChip({required this.sport, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 7, 8, 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                sport == Sport.football
                    ? Icons.sports_soccer_rounded
                    : Icons.sports_cricket_rounded,
                size: 17,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                sport == Sport.football ? 'Football' : 'Cricket',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 19,
                color: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Football
// ═══════════════════════════════════════════════════════════════════════════

int _byPriority(MatchSummary a, MatchSummary b) {
  final pa = FootballService.leaguePriority(a.leagueSlug, a.leagueName);
  final pb = FootballService.leaguePriority(b.leagueSlug, b.leagueName);
  if (pa != pb) return pa.compareTo(pb);
  return a.date.compareTo(b.date);
}

class _FootballLive extends ConsumerStatefulWidget {
  const _FootballLive();

  @override
  ConsumerState<_FootballLive> createState() => _FootballLiveState();
}

class _FootballLiveState extends ConsumerState<_FootballLive>
    with AutomaticKeepAliveClientMixin {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 45), (_) {
      if (mounted) ref.invalidate(footballTodayProvider);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final async = ref.watch(footballTodayProvider);
    final news = ref.watch(footballNewsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        clearHttpCache(ref);
        ref.invalidate(footballNewsProvider);
        return ref.refresh(footballTodayProvider.future).then((_) {});
      },
      child: async.when(
        skipLoadingOnRefresh: true,
        skipLoadingOnReload: true,
        loading: () => ListView(
          children: const [
            SizedBox(height: 16),
            SkeletonList(count: 4, height: 140),
          ],
        ),
        error: (e, _) => ListView(
          children: [
            MessageView.error(
              e,
              onRetry: () => ref.invalidate(footballTodayProvider),
            ),
          ],
        ),
        data: (all) {
          final live = all.where((m) => m.isLive).toList()..sort(_byPriority);
          final upcoming =
              all
                  .where((m) => m.isUpcoming && m.date.isAfter(DateTime.now()))
                  .toList()
                ..sort(_byPriority);
          final finished = all.where((m) => m.isFinished).toList()
            ..sort(_byPriority);

          final featured = live.isNotEmpty
              ? live.first
              : upcoming.isNotEmpty
              ? upcoming.first
              : finished.isNotEmpty
              ? finished.first
              : null;

          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              if (featured != null) FeaturedMatchCard(featured),
              SectionTitle(
                live.isEmpty ? 'Live now' : 'Live now · ${live.length}',
              ),
              if (live.isEmpty)
                const AppCard(
                  child: _InlineNote(
                    icon: Icons.sports_soccer_outlined,
                    text: 'No matches are being played right now.',
                  ),
                )
              else
                ...live.where((m) => m != featured).take(20).map(MatchCard.new),
              if (live.isEmpty && upcoming.isNotEmpty) ...[
                const SectionTitle('Coming up today'),
                ...upcoming
                    .where((m) => m != featured)
                    .take(8)
                    .map(MatchCard.new),
              ],
              if (live.isEmpty && upcoming.isEmpty && finished.isNotEmpty) ...[
                const SectionTitle('Today’s results'),
                ...finished
                    .where((m) => m != featured)
                    .take(8)
                    .map(MatchCard.new),
              ],
              const SectionTitle('Latest news'),
              ...news.maybeWhen(
                data: (items) => items.take(5).map(NewsListTile.new).toList(),
                orElse: () => [const SkeletonList(count: 2, height: 80)],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _InlineNote extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InlineNote({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        Icon(icon, size: 20, color: p.textFaint),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: TextStyle(fontSize: 13, color: p.textMuted)),
        ),
      ],
    );
  }
}

enum _Filter { all, live, finished, upcoming }

class _FilterChips extends StatelessWidget {
  final _Filter value;
  final ValueChanged<_Filter> onChanged;
  final Map<_Filter, int> counts;
  const _FilterChips({
    required this.value,
    required this.onChanged,
    required this.counts,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    const labels = {
      _Filter.all: 'All',
      _Filter.live: 'Live',
      _Filter.finished: 'Finished',
      _Filter.upcoming: 'Upcoming',
    };
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
        children: _Filter.values.map((f) {
          final selected = f == value;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onChanged(f),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : p.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected ? AppColors.primary : p.border,
                  ),
                ),
                child: Text(
                  '${labels[f]}${(counts[f] ?? 0) > 0 ? ' ${counts[f]}' : ''}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : p.textMuted,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

bool _passes(MatchSummary m, _Filter f) => switch (f) {
  _Filter.all => true,
  _Filter.live => m.isLive,
  _Filter.finished => m.isFinished,
  _Filter.upcoming => m.isUpcoming,
};

Map<_Filter, int> _counts(List<MatchSummary> all) => {
  _Filter.live: all.where((m) => m.isLive).length,
  _Filter.finished: all.where((m) => m.isFinished).length,
  _Filter.upcoming: all.where((m) => m.isUpcoming).length,
};

/// Groups matches by competition, keeping each group in kick-off order.
List<Widget> _grouped(
  BuildContext context,
  List<MatchSummary> matches, {
  required bool football,
}) {
  final groups = <String, List<MatchSummary>>{};
  for (final m in matches) {
    groups.putIfAbsent(m.leagueName, () => []).add(m);
  }
  final keys = groups.keys.toList();
  if (football) {
    keys.sort((a, b) {
      final ma = groups[a]!.first;
      final mb = groups[b]!.first;
      final c = FootballService.leaguePriority(
        ma.leagueSlug,
        a,
      ).compareTo(FootballService.leaguePriority(mb.leagueSlug, b));
      return c != 0 ? c : a.compareTo(b);
    });
  }
  final out = <Widget>[];
  for (final k in keys) {
    final list = groups[k]!;
    final first = list.first;
    out.add(
      _LeagueHeader(
        name: k,
        count: list.length,
        onTap: football && first.leagueSlug != 'all'
            ? () => openLeague(
                context,
                FootballService.popularLeagues.firstWhere(
                  (l) => l.slug == first.leagueSlug,
                  orElse: () => LeagueRef(first.leagueSlug, k),
                ),
              )
            : null,
      ),
    );
    out.addAll(list.map((m) => MatchCard(m, showLeague: false)));
  }
  return out;
}

class _LeagueHeader extends StatelessWidget {
  final String name;
  final int count;
  final VoidCallback? onTap;
  const _LeagueHeader({required this.name, required this.count, this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 16, 8),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 16,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: p.text,
                ),
              ),
            ),
            Text('$count', style: TextStyle(fontSize: 12, color: p.textFaint)),
            if (onTap != null)
              Icon(Icons.chevron_right_rounded, size: 18, color: p.textFaint),
          ],
        ),
      ),
    );
  }
}

class _FootballMatches extends ConsumerStatefulWidget {
  const _FootballMatches();

  @override
  ConsumerState<_FootballMatches> createState() => _FootballMatchesState();
}

class _FootballMatchesState extends ConsumerState<_FootballMatches>
    with AutomaticKeepAliveClientMixin {
  _Filter _filter = _Filter.all;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final date = ref.watch(selectedDateProvider);
    final async = ref.watch(footballDayProvider(date));

    return Column(
      children: [
        DayStrip(
          selected: date,
          onChanged: (d) =>
              ref.read(selectedDateProvider.notifier).state = dateOnly(d),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              clearHttpCache(ref);
              return ref.refresh(footballDayProvider(date).future).then((_) {});
            },
            child: async.when(
              loading: () => ListView(
                children: const [SizedBox(height: 8), SkeletonList(count: 5)],
              ),
              error: (e, _) => ListView(
                children: [
                  MessageView.error(
                    e,
                    onRetry: () => ref.invalidate(footballDayProvider(date)),
                  ),
                ],
              ),
              data: (all) {
                final shown = all.where((m) => _passes(m, _filter)).toList();
                return ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    _FilterChips(
                      value: _filter,
                      counts: _counts(all),
                      onChanged: (f) => setState(() => _filter = f),
                    ),
                    if (shown.isEmpty)
                      const MessageView(
                        icon: Icons.event_busy_rounded,
                        title: 'No matches',
                        subtitle: 'Try another date or filter.',
                      )
                    else
                      ..._grouped(context, shown, football: true),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _FootballLeagues extends StatefulWidget {
  const _FootballLeagues();

  @override
  State<_FootballLeagues> createState() => _FootballLeaguesState();
}

class _FootballLeaguesState extends State<_FootballLeagues> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final leagues = FootballService.popularLeagues
        .where(
          (l) =>
              _q.isEmpty ||
              l.name.toLowerCase().contains(_q) ||
              l.country.toLowerCase().contains(_q),
        )
        .toList();
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: TextField(
            onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
            decoration: InputDecoration(
              hintText: 'Search competitions',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: p.card,
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: p.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: p.border),
              ),
            ),
          ),
        ),
        const SectionTitle('Top competitions'),
        ...leagues.map(
          (l) => AppCard(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            onTap: () => openLeague(context, l),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.border),
                  ),
                  child: TeamLogo(l.logo, name: l.name, size: 28),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.name,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: p.text,
                        ),
                      ),
                      Text(
                        l.country,
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: p.textFaint),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Cricket
// ═══════════════════════════════════════════════════════════════════════════

class _CricketLive extends ConsumerStatefulWidget {
  const _CricketLive();

  @override
  ConsumerState<_CricketLive> createState() => _CricketLiveState();
}

class _CricketLiveState extends ConsumerState<_CricketLive>
    with AutomaticKeepAliveClientMixin {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 45), (_) {
      if (mounted) ref.invalidate(cricketLeaguesProvider);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final async = ref.watch(cricketLeaguesProvider);
    final news = ref.watch(cricketNewsProvider);
    return RefreshIndicator(
      onRefresh: () async {
        clearHttpCache(ref);
        ref.invalidate(cricketNewsProvider);
        return ref.refresh(cricketLeaguesProvider.future).then((_) {});
      },
      child: async.when(
        skipLoadingOnRefresh: true,
        skipLoadingOnReload: true,
        loading: () => ListView(
          children: const [SizedBox(height: 16), SkeletonList(count: 4)],
        ),
        error: (e, _) => ListView(
          children: [
            MessageView.error(
              e,
              onRetry: () => ref.invalidate(cricketLeaguesProvider),
            ),
          ],
        ),
        data: (leagues) {
          final all = leagues.expand((l) => l.matches).toList();
          final live = all.where((m) => m.isLive).toList();
          final upcoming = all.where((m) => m.isUpcoming).toList()
            ..sort((a, b) => a.date.compareTo(b.date));
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              SectionTitle(
                live.isEmpty ? 'Live now' : 'Live now · ${live.length}',
              ),
              if (live.isEmpty)
                const AppCard(
                  child: _InlineNote(
                    icon: Icons.sports_cricket_outlined,
                    text: 'No cricket is being played right now.',
                  ),
                )
              else
                ...live.map((m) => CricketMatchCard(m, showLeague: true)),
              if (upcoming.isNotEmpty) ...[
                const SectionTitle('Up next'),
                ...upcoming
                    .take(5)
                    .map((m) => CricketMatchCard(m, showLeague: true)),
              ],
              const SectionTitle('Latest news'),
              ...news.maybeWhen(
                data: (items) => items.take(5).map(NewsListTile.new).toList(),
                orElse: () => [const SkeletonList(count: 2, height: 80)],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CricketMatches extends ConsumerStatefulWidget {
  const _CricketMatches();

  @override
  ConsumerState<_CricketMatches> createState() => _CricketMatchesState();
}

class _CricketMatchesState extends ConsumerState<_CricketMatches>
    with AutomaticKeepAliveClientMixin {
  _Filter _filter = _Filter.all;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final async = ref.watch(cricketLeaguesProvider);
    return RefreshIndicator(
      onRefresh: () async {
        clearHttpCache(ref);
        return ref.refresh(cricketLeaguesProvider.future).then((_) {});
      },
      child: async.when(
        loading: () => ListView(
          children: const [SizedBox(height: 16), SkeletonList(count: 5)],
        ),
        error: (e, _) => ListView(
          children: [
            MessageView.error(
              e,
              onRetry: () => ref.invalidate(cricketLeaguesProvider),
            ),
          ],
        ),
        data: (leagues) {
          final all = leagues.expand((l) => l.matches).toList();
          final shown = all.where((m) => _passes(m, _filter)).toList();
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              _FilterChips(
                value: _filter,
                counts: _counts(all),
                onChanged: (f) => setState(() => _filter = f),
              ),
              if (shown.isEmpty)
                const MessageView(
                  icon: Icons.event_busy_rounded,
                  title: 'No matches',
                  subtitle: 'Nothing matches this filter right now.',
                )
              else
                ..._grouped(context, shown, football: false),
            ],
          );
        },
      ),
    );
  }
}

class _CricketLeagues extends ConsumerWidget {
  const _CricketLeagues();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(cricketLeaguesProvider);
    final p = context.palette;
    return async.when(
      loading: () => ListView(
        children: const [
          SizedBox(height: 16),
          SkeletonList(count: 6, height: 64),
        ],
      ),
      error: (e, _) => MessageView.error(
        e,
        onRetry: () => ref.invalidate(cricketLeaguesProvider),
      ),
      data: (leagues) => ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const SectionTitle('Current series & tournaments'),
          ...leagues.map(
            (l) => AppCard(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              onTap: () => openCricketLeague(context, l),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.emoji_events_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: p.text,
                          ),
                        ),
                        Text(
                          '${l.matches.length} match${l.matches.length == 1 ? '' : 'es'}'
                          '${l.matches.any((m) => m.isLive) ? ' · Live now' : ''}',
                          style: TextStyle(
                            fontSize: 12,
                            color: l.matches.any((m) => m.isLive)
                                ? AppColors.live
                                : p.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: p.textFaint),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void openCricketLeague(BuildContext context, CricketLeague league) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => CricketLeagueScreen(league: league)),
  );
}
