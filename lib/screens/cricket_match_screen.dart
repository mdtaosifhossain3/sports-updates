import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../models/details.dart';
import '../models/match.dart';
import '../providers/providers.dart';
import '../theme/app_colors.dart';
import '../widgets/blue_header.dart';
import '../widgets/common.dart';
import '../widgets/match_hero.dart';
import '../widgets/standings_table.dart';
import '../theme/app_theme.dart';

class CricketMatchScreen extends ConsumerStatefulWidget {
  final String leagueId;
  final String eventId;
  final MatchSummary? initial;

  const CricketMatchScreen({
    super.key,
    required this.leagueId,
    required this.eventId,
    this.initial,
  });

  @override
  ConsumerState<CricketMatchScreen> createState() => _CricketMatchScreenState();
}

class _CricketMatchScreenState extends ConsumerState<CricketMatchScreen> {
  Timer? _timer;
  CricketKey get _key => (leagueId: widget.leagueId, id: widget.eventId);

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 40), (_) {
      final live =
          ref.read(cricketDetailProvider(_key)).valueOrNull?.match.isLive ??
          widget.initial?.isLive ??
          false;
      if (live && mounted) {
        clearHttpCache(ref);
        ref.invalidate(cricketDetailProvider(_key));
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
    final async = ref.watch(cricketDetailProvider(_key));
    final d = async.valueOrNull;
    final m = d?.match ?? widget.initial;
    final scale = MediaQuery.textScalerOf(context).scale(1);

    Widget body(Widget Function(CricketMatchDetail d) build) => async.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      loading: () => ListView(
        padding: EdgeInsets.zero,
        children: const [
          SizedBox(height: 16),
          SkeletonList(count: 3, height: 150),
        ],
      ),
      error: (e, _) => MessageView.error(
        e,
        onRetry: () => ref.invalidate(cricketDetailProvider(_key)),
      ),
      data: build,
    );

    return HeroTabScaffold(
      heroHeight: 250 + 50 * scale,
      compactTitle: m == null
          ? 'Match Info'
          : '${_short(m.home)} v ${_short(m.away)}',
      hero: m == null
          ? const SizedBox(height: 120)
          : _CricketHero(m, league: widget.initial?.leagueName),
      actions: [
        HeaderIconButton(
          icon: Icons.refresh_rounded,
          tooltip: 'Refresh',
          onTap: () {
            clearHttpCache(ref);
            ref.invalidate(cricketDetailProvider(_key));
          },
        ),
      ],
      tabs: const ['Summary', 'Scorecard', 'Squads', 'Table'],
      views: [
        body((d) => _Summary(d, leagueName: widget.initial?.leagueName)),
        body((d) => _Scorecard(d)),
        body((d) => _Squads(d)),
        body(
          (d) => d.standings.isEmpty
              ? const MessageView(
                  icon: Icons.table_chart_outlined,
                  title: 'No points table',
                  subtitle: 'This series doesn’t have a points table.',
                )
              : ListView(
                  padding: const EdgeInsets.only(top: 16, bottom: 28),
                  children: d.standings
                      .map(
                        (g) => StandingsTable(
                          group: g,
                          cricket: true,
                          highlightIds: {d.match.home.id, d.match.away.id},
                        ),
                      )
                      .toList(),
                ),
        ),
      ],
    );
  }

  static String _short(TeamSide t) => t.abbr.isNotEmpty ? t.abbr : t.shortName;
}

class _CricketHero extends StatelessWidget {
  final MatchSummary m;
  final String? league;
  const _CricketHero(this.m, {this.league});

  @override
  Widget build(BuildContext context) {
    Widget team(TeamSide t) => Column(
      children: [
        HeroTeam(t, tappable: false),
        if (t.score != null) ...[
          const SizedBox(height: 4),
          Text(
            // Overs/target detail lives in the Innings card below.
            t.score!.replaceAll(RegExp(r'\s*\([^)]*\)'), ''),
            textAlign: TextAlign.center,
            maxLines: 2,
            style: AppFonts.heading(
              16,
              weight: FontWeight.w700,
              color: t.winner ? AppColors.accent : Colors.white,
              letterSpacing: 0,
            ),
          ),
        ],
      ],
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        HeroPill(
          [
            league ?? m.leagueName,
            if (m.title != null && !m.title!.contains(' v ')) m.title!,
          ].where((s) => s.isNotEmpty).join(' · '),
          icon: Icons.emoji_events_outlined,
        ),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: team(m.home)),
            SizedBox(
              width: 90,
              child: Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Column(
                  children: [
                    Text(
                      m.isUpcoming ? fmtTime(m.date) : 'vs',
                      style: AppFonts.heading(
                        m.isUpcoming ? 22 : 18,
                        weight: FontWeight.w700,
                        color: Colors.white.withValues(
                          alpha: m.isUpcoming ? 1 : 0.7,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    m.isLive
                        ? const HeroPill('LIVE', color: AppColors.live)
                        : m.isFinished
                        ? const HeroPill('Result')
                        : HeroPill(relativeDay(m.date)),
                  ],
                ),
              ),
            ),
            Expanded(child: team(m.away)),
          ],
        ),
        if (m.note != null && m.note!.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            m.note!,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  final CricketMatchDetail d;
  final String? leagueName;
  const _Summary(this.d, {this.leagueName});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final m = d.match;

    return ListView(
      padding: const EdgeInsets.only(top: 16, bottom: 28),
      children: [
        if (d.innings.isNotEmpty) ...[
          const SectionTitle('Innings', icon: Icons.sports_cricket_rounded),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 14),
            child: Column(
              children: d.innings.map((i) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      TeamLogo(i.battingLogo, name: i.battingTeam, size: 24),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              i.battingTeam,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: p.text,
                              ),
                            ),
                            Text(
                              'Innings ${i.number}${i.description.isNotEmpty ? ' · ${i.description}' : ''}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            i.score,
                            style: TextStyle(
                              fontFamily: AppFonts.display,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: p.text,
                            ),
                          ),
                          if (i.overs.isNotEmpty)
                            Text(
                              '${i.overs} ov',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: p.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
        const SectionTitle('Match info', icon: Icons.info_outline_rounded),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (d.description != null)
                _line(context, Icons.info_outline_rounded, d.description!),
              _line(context, Icons.event_rounded, fmtFullDateTime(m.date)),
              if (d.venue != null)
                _line(context, Icons.stadium_outlined, d.venue!),
              ...d.notes.map((n) => _line(context, Icons.notes_rounded, n)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _line(BuildContext context, IconData icon, String text) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 13, color: p.text, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _Scorecard extends StatefulWidget {
  final CricketMatchDetail d;
  const _Scorecard(this.d);

  @override
  State<_Scorecard> createState() => _ScorecardState();
}

class _ScorecardState extends State<_Scorecard> {
  int _sel = -1;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final inns = widget.d.innings;
    if (inns.isEmpty) {
      return const MessageView(
        icon: Icons.scoreboard_outlined,
        title: 'Scorecard not available yet',
        subtitle: 'It will appear once play begins.',
      );
    }
    final idx = _sel < 0 || _sel >= inns.length ? inns.length - 1 : _sel;
    final i = inns[idx];

    final head = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: p.textFaint,
    );
    final cell = TextStyle(fontSize: 12.5, color: p.text);
    Widget c(String t, TextStyle s, {double w = 34}) => SizedBox(
      width: w,
      child: Text(t, textAlign: TextAlign.right, style: s),
    );

    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        SizedBox(
          height: 56,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            itemCount: inns.length,
            itemBuilder: (_, k) {
              final s = k == idx;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  selected: s,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _sel = k),
                  selectedColor: AppColors.primary,
                  backgroundColor: p.card,
                  side: BorderSide(color: s ? AppColors.primary : p.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  label: Text(
                    '${_abbr(inns[k].battingTeam)} · Inn ${inns[k].number}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: s ? Colors.white : p.textMuted,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        AppCard(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              TeamLogo(i.battingLogo, name: i.battingTeam, size: 30),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  i.battingTeam,
                  style: TextStyle(fontWeight: FontWeight.w700, color: p.text),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    i.score,
                    style: TextStyle(
                      fontFamily: AppFonts.display,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: p.text,
                    ),
                  ),
                  Text(
                    [
                      if (i.overs.isNotEmpty) '${i.overs} overs',
                      if (i.target != null) 'Target ${i.target}',
                    ].join(' · '),
                    style: TextStyle(fontSize: 11.5, color: p.textMuted),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (i.batters.isNotEmpty)
          AppCard(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Text('BATTER', style: head)),
                    c('R', head),
                    c('B', head),
                    c('4s', head),
                    c('6s', head),
                    c('SR', head, w: 48),
                  ],
                ),
                const SizedBox(height: 6),
                ...i.batters.map(
                  (b) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                b.notOut ? '${b.name}*' : b.name,
                                style: cell.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: b.notOut ? AppColors.primary : p.text,
                                ),
                              ),
                              if (b.dismissal.isNotEmpty)
                                Text(
                                  b.dismissal,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: p.textMuted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        c(b.runs, cell.copyWith(fontWeight: FontWeight.w800)),
                        c(b.balls, cell),
                        c(b.fours, cell),
                        c(b.sixes, cell),
                        c(b.strikeRate, cell, w: 48),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (i.bowlers.isNotEmpty)
          AppCard(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Text('BOWLER', style: head)),
                    c('O', head),
                    c('M', head),
                    c('R', head),
                    c('W', head),
                    c('ECO', head, w: 44),
                  ],
                ),
                const SizedBox(height: 6),
                ...i.bowlers.map(
                  (b) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            b.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: cell.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        c(b.overs, cell),
                        c(b.maidens, cell),
                        c(b.runs, cell),
                        c(
                          b.wickets,
                          cell.copyWith(fontWeight: FontWeight.w800),
                        ),
                        c(b.economy, cell, w: 44),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  static String _abbr(String name) {
    final words = name.split(' ').where((w) => w.isNotEmpty).toList();
    if (words.length == 1) {
      return name.length > 10 ? name.substring(0, 10) : name;
    }
    return words.map((w) => w[0].toUpperCase()).join();
  }
}

class _Squads extends StatelessWidget {
  final CricketMatchDetail d;
  const _Squads(this.d);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (d.squads.isEmpty) {
      return const MessageView(
        icon: Icons.groups_outlined,
        title: 'Squads not announced',
      );
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: d.squads.entries.expand((e) {
        return [
          SectionTitle(e.key),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: e.value.map((s) {
                return ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                    child: Text(
                      s.name.isEmpty ? '?' : s.name[0],
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  title: Text(
                    s.name + (s.captain ? ' (c)' : '') + (s.keeper ? ' †' : ''),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: p.text,
                    ),
                  ),
                  subtitle: Text(
                    s.role,
                    style: TextStyle(fontSize: 11.5, color: p.textMuted),
                  ),
                );
              }).toList(),
            ),
          ),
        ];
      }).toList(),
    );
  }
}
