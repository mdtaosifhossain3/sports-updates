import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../core/nav.dart';
import '../models/details.dart';
import '../models/match.dart';
import '../providers/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/blue_header.dart';
import '../widgets/common.dart';
import '../widgets/match_hero.dart';
import '../widgets/news_tiles.dart';
import '../widgets/pitch_view.dart';
import '../widgets/standings_table.dart';

class MatchScreen extends ConsumerStatefulWidget {
  final String eventId;
  final String slug;
  final MatchSummary? initial;

  const MatchScreen({
    super.key,
    required this.eventId,
    required this.slug,
    this.initial,
  });

  @override
  ConsumerState<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends ConsumerState<MatchScreen> {
  Timer? _timer;
  EventKey get _key => (id: widget.eventId, slug: widget.slug);

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      final d = ref.read(footballDetailProvider(_key)).valueOrNull;
      final live = d?.match.isLive ?? widget.initial?.isLive ?? false;
      if (live && mounted) {
        clearHttpCache(ref);
        ref.invalidate(footballDetailProvider(_key));
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(footballDetailProvider(_key));
    final d = async.valueOrNull;
    final m = d?.match ?? widget.initial;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final scorerRows = m == null
        ? 0
        : [
            m.goalsFor(m.home.id).length,
            m.goalsFor(m.away.id).length,
          ].reduce((a, b) => a > b ? a : b).clamp(0, 4);

    Widget body(Widget Function(FootballMatchDetail d) build) => async.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      loading: () => ListView(
        padding: EdgeInsets.zero,
        children: const [
          SizedBox(height: 16),
          SkeletonList(count: 3, height: 140),
        ],
      ),
      error: (e, _) => MessageView.error(
        e,
        onRetry: () => ref.invalidate(footballDetailProvider(_key)),
      ),
      data: build,
    );

    return HeroTabScaffold(
      heroHeight: 196 + 36 * scale + scorerRows * 19 * scale,
      compactTitle: m == null
          ? 'Match Info'
          : m.isUpcoming
          ? '${_abbr(m.home)}  ${fmtTime(m.date)}  ${_abbr(m.away)}'
          : '${_abbr(m.home)}  ${m.home.score ?? 0} - ${m.away.score ?? 0}  ${_abbr(m.away)}',
      hero: m == null
          ? const SizedBox(height: 120)
          : _MatchHeroContent(m, round: d?.roundName),
      actions: [
        HeaderIconButton(
          icon: Icons.refresh_rounded,
          tooltip: 'Refresh',
          onTap: () {
            clearHttpCache(ref);
            ref.invalidate(footballDetailProvider(_key));
          },
        ),
      ],
      tabs: const ['Details', 'Lineups', 'Stats', 'Table', 'Commentary'],
      scrollableTabs: true,
      views: [
        body((d) => _DetailsTab(d)),
        body((d) => _LineupsTab(d)),
        body((d) => _StatsTab(d)),
        body((d) => _TableTab(d)),
        body((d) => _CommentaryTab(d)),
      ],
    );
  }

  static String _abbr(TeamSide t) => t.abbr.isNotEmpty ? t.abbr : t.shortName;
}

// ─── Hero ────────────────────────────────────────────────────────────────────

class _MatchHeroContent extends StatelessWidget {
  final MatchSummary m;
  final String? round;
  const _MatchHeroContent(this.m, {this.round});

  @override
  Widget build(BuildContext context) {
    final homeGoals = m.goalsFor(m.home.id);
    final awayGoals = m.goalsFor(m.away.id);

    Widget status;
    if (m.isLive) {
      status = HeroPill(
        m.clock == 'HT' ? 'Half time' : 'LIVE · ${m.clock}',
        color: AppColors.live,
      );
    } else if (m.isFinished) {
      status = HeroPill(m.clock == 'FT' ? 'Full time' : m.clock);
    } else {
      status = HeroPill(relativeDay(m.date), icon: Icons.event_rounded);
    }

    Widget scorers(List<Incident> goals) => Column(
      children: goals.take(4).map((g) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.sports_soccer,
                size: 11,
                color: Colors.white.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  '${g.player} ${g.minute}${g.penalty ? ' (P)' : ''}${g.ownGoal ? ' (OG)' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        HeroPill(round ?? m.leagueName, icon: Icons.emoji_events_outlined),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: HeroTeam(m.home, slug: m.leagueSlug)),
            SizedBox(
              width: 120,
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        m.isUpcoming
                            ? fmtTime(m.date)
                            : '${m.home.score ?? 0} - ${m.away.score ?? 0}',
                        style: AppFonts.heading(
                          m.isUpcoming ? 30 : 38,
                          weight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    status,
                  ],
                ),
              ),
            ),
            Expanded(child: HeroTeam(m.away, slug: m.leagueSlug)),
          ],
        ),
        if (homeGoals.isNotEmpty || awayGoals.isNotEmpty) ...[
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: scorers(homeGoals)),
              const SizedBox(width: 120),
              Expanded(child: scorers(awayGoals)),
            ],
          ),
        ],
      ],
    );
  }
}

// ─── Details ─────────────────────────────────────────────────────────────────

class _DetailsTab extends StatelessWidget {
  final FootballMatchDetail d;
  const _DetailsTab(this.d);

  @override
  Widget build(BuildContext context) {
    final m = d.match;
    final events = d.timeline.where((e) => e.type != 'other').toList();

    final info = <(IconData, String, String)>[
      (Icons.event_rounded, 'Date', fmtFullDate(m.date)),
      (Icons.schedule_rounded, 'Kick-off', fmtTime(m.date)),
      if (m.venue != null) (Icons.stadium_outlined, 'Stadium', m.venue!),
      if (m.city != null) (Icons.place_outlined, 'City', m.city!),
      if (d.attendance != null)
        (Icons.groups_outlined, 'Attendance', _thousands(d.attendance!)),
      (Icons.emoji_events_outlined, 'Competition', m.leagueName),
    ];

    return ListView(
      padding: const EdgeInsets.only(top: 4, bottom: 32),
      children: [
        if (d.stats.isNotEmpty) ...[
          SectionTitle(
            'Match stats',
            icon: Icons.insights_rounded,
            action: 'All stats',
            onAction: () => DefaultTabController.of(context).animateTo(2),
          ),
          _QuickStats(d),
        ],
        if (events.isNotEmpty) ...[
          const SectionTitle('Key events', icon: Icons.timeline_rounded),
          _KeyEvents(events: events, match: m),
        ],
        if (d.homeForm.isNotEmpty || d.awayForm.isNotEmpty) ...[
          const SectionTitle('Recent form', icon: Icons.trending_up_rounded),
          AppCard(
            child: Column(
              children: [
                _FormRow(m.home, d.homeForm),
                const SizedBox(height: 16),
                _FormRow(m.away, d.awayForm),
              ],
            ),
          ),
        ],
        const SectionTitle('Match info', icon: Icons.info_outline_rounded),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: EqualGrid(
            columns: 2,
            children: info.map((i) => _InfoTile(i.$1, i.$2, i.$3)).toList(),
          ),
        ),
        if (d.news.isNotEmpty) ...[
          const SectionTitle('Related news', icon: Icons.article_outlined),
          ...d.news.take(4).map(NewsListTile.new),
        ],
      ],
    );
  }

  static String _thousands(int n) => n.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
}

/// Timeline card. Goals and cards are always shown; substitutions are
/// tucked behind a toggle so the important moments stay readable.
class _KeyEvents extends StatefulWidget {
  final List<Incident> events;
  final MatchSummary match;
  const _KeyEvents({required this.events, required this.match});

  @override
  State<_KeyEvents> createState() => _KeyEventsState();
}

class _KeyEventsState extends State<_KeyEvents> {
  bool _showSubs = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final subs = widget.events.where((e) => e.type == 'sub').length;
    final shown = widget.events
        .where((e) => _showSubs || e.type != 'sub')
        .toList();
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: Column(
        children: [
          _TimelineLegend(widget.match),
          const SizedBox(height: 6),
          ...shown.map((e) => _TimelineRow(e, homeId: widget.match.home.id)),
          if (subs > 0) ...[
            const SizedBox(height: 4),
            Divider(color: p.border),
            TextButton.icon(
              onPressed: () => setState(() => _showSubs = !_showSubs),
              icon: Icon(
                _showSubs ? Icons.expand_less_rounded : Icons.swap_vert_rounded,
                size: 18,
              ),
              label: Text(
                _showSubs ? 'Hide substitutions' : 'Show $subs substitutions',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickStats extends StatelessWidget {
  final FootballMatchDetail d;
  const _QuickStats(this.d);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    TeamStat? find(String label) =>
        d.stats.where((s) => s.label == label).firstOrNull;
    final poss = find('Possession');
    final keys = [
      'Shots',
      'Shots on target',
      'Corners',
      'Fouls',
    ].map(find).whereType<TeamStat>().toList();

    return AppCard(
      child: Column(
        children: [
          if (poss != null) ...[
            Row(
              children: [
                TeamLogo(d.match.home.logo, name: d.match.home.name, size: 22),
                const SizedBox(width: 8),
                Text(
                  poss.home,
                  style: AppFonts.heading(
                    16,
                    weight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                Expanded(
                  child: Text(
                    'Possession',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: p.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  poss.away,
                  style: AppFonts.heading(
                    16,
                    weight: FontWeight.w700,
                    color: const Color(0xFFB98900),
                  ),
                ),
                const SizedBox(width: 8),
                TeamLogo(d.match.away.logo, name: d.match.away.name, size: 22),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 10,
                child: Row(
                  children: [
                    Expanded(
                      flex: poss.homeValue.round().clamp(1, 99),
                      child: Container(color: AppColors.primary),
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      flex: poss.awayValue.round().clamp(1, 99),
                      child: Container(color: AppColors.accent),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (keys.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                for (var i = 0; i < keys.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 4,
                      ),
                      decoration: BoxDecoration(
                        color: p.cardAlt,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${keys[i].home} - ${keys[i].away}',
                              style: AppFonts.heading(
                                15,
                                weight: FontWeight.w700,
                                color: p.text,
                                letterSpacing: 0,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            keys[i].label,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: TextStyle(
                              fontSize: 10.5,
                              color: p.textMuted,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoTile(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(context, radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(icon, size: 32),
          const SizedBox(height: 10),
          Text(label, style: TextStyle(fontSize: 11.5, color: p.textMuted)),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.heading(
              13.5,
              color: p.text,
              height: 1.3,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineLegend extends StatelessWidget {
  final MatchSummary m;
  const _TimelineLegend(this.m);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget side(TeamSide t, bool end) => Row(
      mainAxisAlignment: end ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        if (!end) ...[
          TeamLogo(t.logo, name: t.name, size: 18),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            t.shortName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: p.textMuted,
            ),
          ),
        ),
        if (end) ...[
          const SizedBox(width: 6),
          TeamLogo(t.logo, name: t.name, size: 18),
        ],
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        children: [
          Expanded(child: side(m.home, false)),
          const SizedBox(width: 52),
          Expanded(child: side(m.away, true)),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final Incident e;
  final String homeId;
  const _TimelineRow(this.e, {required this.homeId});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (e.type == 'period') {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: p.chip,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              e.text,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: p.textMuted,
              ),
            ),
          ),
        ),
      );
    }
    final isHome = e.teamId == homeId;
    final goal = e.isGoal;
    final content = Column(
      crossAxisAlignment: isHome
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isHome) ...[_incidentIcon(e), const SizedBox(width: 6)],
            Flexible(
              child: Text(
                e.player.isEmpty ? e.text : e.player,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: goal ? FontWeight.w700 : FontWeight.w600,
                  color: p.text,
                ),
              ),
            ),
            if (isHome) ...[const SizedBox(width: 6), _incidentIcon(e)],
          ],
        ),
        if (e.type == 'sub' && e.secondPlayer != null)
          Text(
            'Off: ${e.secondPlayer}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: p.textMuted),
          )
        else if (goal && (e.penalty || e.ownGoal))
          Text(
            e.ownGoal ? 'Own goal' : 'Penalty',
            style: TextStyle(fontSize: 11, color: p.textMuted),
          ),
      ],
    );

    return IntrinsicHeight(
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: isHome ? content : const SizedBox(),
            ),
          ),
          SizedBox(
            width: 52,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: Center(child: Container(width: 2, color: p.border)),
                ),
                Container(
                  width: 42,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: goal ? AppColors.live : p.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: goal ? AppColors.live : p.border),
                  ),
                  child: Text(
                    e.minute,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: goal ? Colors.white : p.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: isHome ? const SizedBox() : content,
            ),
          ),
        ],
      ),
    );
  }
}

Widget _incidentIcon(Incident e) {
  switch (e.type) {
    case 'goal':
      return const Icon(Icons.sports_soccer, size: 16, color: AppColors.live);
    case 'yellow':
    case 'red':
      return Container(
        width: 10,
        height: 14,
        decoration: BoxDecoration(
          color: e.type == 'red' ? AppColors.redCard : AppColors.yellowCard,
          borderRadius: BorderRadius.circular(2),
        ),
      );
    case 'sub':
      return const Icon(
        Icons.swap_vert_rounded,
        size: 17,
        color: AppColors.primary,
      );
    default:
      return const Icon(Icons.circle, size: 6);
  }
}

class _FormRow extends StatelessWidget {
  final TeamSide team;
  final List<FormGame> games;
  const _FormRow(this.team, this.games);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            TeamLogo(team.logo, name: team.name, size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                team.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.heading(14, color: p.text),
              ),
            ),
            ...games.map(
              (g) => Padding(
                padding: const EdgeInsets.only(left: 4),
                child: FormBadge(g.result, size: 20),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: games.map((g) {
              final color = switch (g.result.toUpperCase()) {
                'W' => AppColors.win,
                'L' => AppColors.loss,
                _ => AppColors.draw,
              };
              return Container(
                width: 86,
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                decoration: BoxDecoration(
                  color: p.cardAlt,
                  borderRadius: BorderRadius.circular(12),
                  border: Border(bottom: BorderSide(color: color, width: 2.5)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TeamLogo(g.opponentLogo, name: g.opponent, size: 24),
                    const SizedBox(height: 5),
                    Text(
                      g.score,
                      style: AppFonts.heading(
                        13,
                        weight: FontWeight.w700,
                        color: p.text,
                        letterSpacing: 0,
                      ),
                    ),
                    Text(
                      '${g.home ? 'vs' : '@'} ${g.opponent}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10, color: p.textMuted),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

// ─── Lineups ─────────────────────────────────────────────────────────────────

class _LineupsTab extends StatefulWidget {
  final FootballMatchDetail d;
  const _LineupsTab(this.d);

  @override
  State<_LineupsTab> createState() => _LineupsTabState();
}

class _LineupsTabState extends State<_LineupsTab> {
  bool _home = true;

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final p = context.palette;
    final lineup = _home ? d.homeLineup : d.awayLineup;
    if (d.homeLineup == null && d.awayLineup == null ||
        (lineup?.starters.isEmpty ?? true)) {
      return const MessageView(
        icon: Icons.groups_outlined,
        title: 'Lineups not announced yet',
        subtitle: 'Team sheets usually arrive about an hour before kick-off.',
      );
    }
    final subsUsed = lineup!.bench.where((b) => b.subbedIn).toList();
    final unused = lineup.bench.where((b) => !b.subbedIn).toList();

    return ListView(
      padding: const EdgeInsets.only(top: 16, bottom: 28),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                _teamToggle(d.match.home, true),
                _teamToggle(d.match.away, false),
              ],
            ),
          ),
        ),
        AppCard(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 2, 4, 10),
                child: Row(
                  children: [
                    TeamLogo(lineup.logo, name: lineup.teamName, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        lineup.teamName,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: p.text,
                        ),
                      ),
                    ),
                    if (lineup.formation != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          lineup.formation!,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              PitchView(
                lineup: lineup,
                kitColor: _home
                    ? AppColors.primaryDeep
                    : const Color(0xFFB42318),
              ),
            ],
          ),
        ),
        if (subsUsed.isNotEmpty) ...[
          const SectionTitle('Substitutions'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: subsUsed.map(_PlayerTile.new).toList()),
          ),
        ],
        if (unused.isNotEmpty) ...[
          const SectionTitle('Bench'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: unused.map(_PlayerTile.new).toList()),
          ),
        ],
      ],
    );
  }

  Widget _teamToggle(TeamSide t, bool home) {
    final selected = _home == home;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _home = home),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TeamLogo(t.logo, name: t.name, size: 18),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  t.shortName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : context.palette.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlayerTile extends StatelessWidget {
  final LineupPlayer pl;
  const _PlayerTile(this.pl);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListTile(
      dense: true,
      onTap: () => openPlayer(context, id: pl.id, name: pl.name),
      leading: CircleAvatar(
        radius: 15,
        backgroundColor: p.chip,
        child: Text(
          pl.jersey,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: p.text,
          ),
        ),
      ),
      title: Text(
        pl.name,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: p.text,
        ),
      ),
      subtitle: Text(
        pl.position,
        style: TextStyle(fontSize: 11.5, color: p.textMuted),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (pl.goals > 0)
            const Padding(
              padding: EdgeInsets.only(right: 6),
              child: Icon(Icons.sports_soccer, size: 15, color: AppColors.live),
            ),
          if (pl.yellow > 0 || pl.red > 0)
            Container(
              width: 9,
              height: 13,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                color: pl.red > 0 ? AppColors.redCard : AppColors.yellowCard,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          if (pl.subbedIn) ...[
            const Icon(Icons.north_rounded, size: 14, color: AppColors.live),
            if (pl.subMinute != null)
              Text(
                pl.subMinute!,
                style: TextStyle(fontSize: 12, color: p.textMuted),
              ),
          ],
        ],
      ),
    );
  }
}

// ─── Stats ───────────────────────────────────────────────────────────────────

class _StatsTab extends StatelessWidget {
  final FootballMatchDetail d;
  const _StatsTab(this.d);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (d.stats.isEmpty) {
      return const MessageView(
        icon: Icons.bar_chart_rounded,
        title: 'No statistics yet',
        subtitle: 'Team stats appear once the match kicks off.',
      );
    }
    final m = d.match;
    return ListView(
      padding: const EdgeInsets.only(top: 16, bottom: 28),
      children: [
        AppCard(
          child: Column(
            children: [
              Row(
                children: [
                  TeamLogo(m.home.logo, name: m.home.name, size: 28),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      m.home.abbr.isEmpty ? m.home.shortName : m.home.abbr,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: p.text,
                      ),
                    ),
                  ),
                  Text(
                    'Team stats',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.textMuted,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      m.away.abbr.isEmpty ? m.away.shortName : m.away.abbr,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: p.text,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TeamLogo(m.away.logo, name: m.away.name, size: 28),
                ],
              ),
              const SizedBox(height: 8),
              ...d.stats.map((s) => _StatBar(s)),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatBar extends StatelessWidget {
  final TeamStat s;
  const _StatBar(this.s);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final total = s.homeValue + s.awayValue;
    final hf = total == 0 ? 0.5 : s.homeValue / total;
    final homeLeads = s.homeValue > s.awayValue;
    final awayLeads = s.awayValue > s.homeValue;
    TextStyle val(bool lead) => TextStyle(
      fontSize: 13,
      fontWeight: lead ? FontWeight.w800 : FontWeight.w600,
      color: lead ? p.text : p.textMuted,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(width: 48, child: Text(s.home, style: val(homeLeads))),
              Expanded(
                child: Text(
                  s.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: p.textMuted),
                ),
              ),
              SizedBox(
                width: 48,
                child: Text(
                  s.away,
                  textAlign: TextAlign.right,
                  style: val(awayLeads),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: Row(
                children: [
                  Expanded(
                    flex: (hf * 1000).round().clamp(1, 999),
                    child: Container(
                      color: homeLeads || total == 0
                          ? AppColors.primary
                          : AppColors.primary.withValues(alpha: 0.35),
                    ),
                  ),
                  const SizedBox(width: 3),
                  Expanded(
                    flex: ((1 - hf) * 1000).round().clamp(1, 999),
                    child: Container(
                      color: awayLeads
                          ? AppColors.accent
                          : AppColors.accent.withValues(alpha: 0.45),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Table ───────────────────────────────────────────────────────────────────

class _TableTab extends ConsumerWidget {
  final FootballMatchDetail d;
  const _TableTab(this.d);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = {d.match.home.id, d.match.away.id};
    final slug = d.leagueSlug ?? 'all';
    // Prefer the full league table; fall back to the summary's snippet.
    final full = slug == 'all' ? null : ref.watch(standingsProvider(slug));
    final groups = full?.valueOrNull ?? d.standings;
    final relevant = groups
        .where((g) => g.rows.any((r) => ids.contains(r.teamId)))
        .toList();
    final shown = relevant.isNotEmpty ? relevant : groups;

    if (full != null && full.isLoading && d.standings.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 16),
          SkeletonList(count: 1, height: 420),
        ],
      );
    }
    if (shown.isEmpty) {
      return const MessageView(
        icon: Icons.table_chart_outlined,
        title: 'No table for this match',
        subtitle: 'Cup ties and friendlies don’t have standings.',
      );
    }
    return ListView(
      padding: const EdgeInsets.only(top: 16, bottom: 28),
      children: shown
          .map((g) => StandingsTable(group: g, highlightIds: ids, slug: slug))
          .toList(),
    );
  }
}

// ─── Commentary ──────────────────────────────────────────────────────────────

class _CommentaryTab extends StatelessWidget {
  final FootballMatchDetail d;
  const _CommentaryTab(this.d);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (d.commentary.isEmpty) {
      return const MessageView(
        icon: Icons.chat_bubble_outline_rounded,
        title: 'No commentary yet',
        subtitle: 'Live text commentary starts at kick-off.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      itemCount: d.commentary.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final c = d.commentary[i];
        final type = c.type ?? '';
        final highlight = type.contains('goal');
        IconData? icon;
        Color? color;
        if (type.contains('goal')) {
          icon = Icons.sports_soccer;
          color = AppColors.live;
        } else if (type.contains('yellow')) {
          icon = Icons.style_rounded;
          color = AppColors.yellowCard;
        } else if (type.contains('red')) {
          icon = Icons.style_rounded;
          color = AppColors.redCard;
        } else if (type.contains('substitution')) {
          icon = Icons.swap_vert_rounded;
          color = AppColors.primary;
        } else if (type.contains('corner')) {
          icon = Icons.flag_outlined;
          color = p.textMuted;
        }
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: highlight ? AppColors.live.withValues(alpha: 0.08) : p.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: highlight
                  ? AppColors.live.withValues(alpha: 0.3)
                  : p.border,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 44,
                child: Column(
                  children: [
                    Text(
                      c.minute.isEmpty ? '–' : c.minute,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: p.text,
                      ),
                    ),
                    if (icon != null) ...[
                      const SizedBox(height: 4),
                      Icon(icon, size: 16, color: color),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  c.text,
                  style: TextStyle(fontSize: 13, color: p.text, height: 1.45),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
