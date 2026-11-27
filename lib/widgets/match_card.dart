import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/nav.dart';
import '../models/match.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'common.dart';

/// Football fixture card: teams either side of a large score, status under
/// the score, and a quiet footer with scorers and venue.
class MatchCard extends StatelessWidget {
  final MatchSummary match;
  final bool showLeague;
  final bool showVenue;
  final bool showDate;

  const MatchCard(
    this.match, {
    super.key,
    this.showLeague = true,
    this.showVenue = true,
    this.showDate = false,
  });

  @override
  Widget build(BuildContext context) {
    if (match.sport == Sport.cricket) {
      return CricketMatchCard(match, showLeague: showLeague);
    }
    final p = context.palette;
    final m = match;
    final homeGoals = m.goalsFor(m.home.id);
    final awayGoals = m.goalsFor(m.away.id);
    final hasScorers = homeGoals.isNotEmpty || awayGoals.isNotEmpty;
    final hasFooter = hasScorers || (showVenue && m.venue != null);

    return AppCard(
      onTap: () => openMatch(context, m),
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          if (showLeague || showDate)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  if (showLeague)
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              m.leagueName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: p.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    const Spacer(),
                  if (showDate || !m.isLive)
                    Text(
                      relativeDay(m.date),
                      style: TextStyle(fontSize: 11.5, color: p.textFaint),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _TeamColumn(
                    m.home,
                    dim: m.isFinished && m.away.winner,
                  ),
                ),
                _Centre(m),
                Expanded(
                  child: _TeamColumn(
                    m.away,
                    dim: m.isFinished && m.home.winner,
                  ),
                ),
              ],
            ),
          ),
          if (hasFooter)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(
                color: p.cardAlt.withValues(alpha: 0.6),
                border: Border(
                  top: BorderSide(color: p.border.withValues(alpha: 0.7)),
                ),
              ),
              child: Column(
                children: [
                  if (hasScorers)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _Scorers(homeGoals, alignEnd: false)),
                        const SizedBox(width: 12),
                        Expanded(child: _Scorers(awayGoals, alignEnd: true)),
                      ],
                    ),
                  if (hasScorers && showVenue && m.venue != null)
                    const SizedBox(height: 6),
                  if (showVenue && m.venue != null)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.stadium_outlined,
                          size: 13,
                          color: p.textFaint,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            m.venue!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: p.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TeamColumn extends StatelessWidget {
  final TeamSide t;
  final bool dim;
  const _TeamColumn(this.t, {required this.dim});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      children: [
        LogoPlate(t.logo, name: t.name, size: 50),
        const SizedBox(height: 8),
        Text(
          t.shortName,
          maxLines: 2,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: AppFonts.heading(
            13,
            weight: t.winner ? FontWeight.w700 : FontWeight.w600,
            color: dim ? p.textMuted : p.text,
            height: 1.25,
          ),
        ),
      ],
    );
  }
}

class _Centre extends StatelessWidget {
  final MatchSummary m;
  const _Centre(this.m);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget status;
    if (m.isLive) {
      status = LiveBadge(m.clock);
    } else if (m.isFinished) {
      status = StatusChip(m.clock == 'FT' ? 'Full time' : m.clock);
    } else {
      status = Text(
        fmtDayMonth(m.date),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: p.textMuted,
          letterSpacing: 0.4,
        ),
      );
    }

    return SizedBox(
      width: 104,
      child: Column(
        children: [
          const SizedBox(height: 6),
          if (m.isUpcoming)
            Text(
              fmtTime(m.date),
              style: AppFonts.heading(
                22,
                weight: FontWeight.w700,
                color: Theme.of(context).colorScheme.primary,
              ),
            )
          else
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${m.home.score ?? '-'}  :  ${m.away.score ?? '-'}',
                style: AppFonts.heading(
                  26,
                  weight: FontWeight.w700,
                  color: m.isLive ? AppColors.live : p.text,
                  letterSpacing: 0,
                ),
              ),
            ),
          const SizedBox(height: 6),
          status,
        ],
      ),
    );
  }
}

class _Scorers extends StatelessWidget {
  final List<Incident> goals;
  final bool alignEnd;
  const _Scorers(this.goals, {required this.alignEnd});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = TextStyle(fontSize: 11.5, color: p.textMuted, height: 1.3);
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: goals.map((g) {
        final label =
            '${g.player} ${g.minute}${g.penalty ? ' (P)' : ''}${g.ownGoal ? ' (OG)' : ''}';
        final icon = Icon(Icons.sports_soccer, size: 12, color: p.textFaint);
        final text = Flexible(
          child: Text(
            label,
            style: style,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        );
        return Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Row(
            mainAxisAlignment: alignEnd
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            children: alignEnd
                ? [text, const SizedBox(width: 5), icon]
                : [icon, const SizedBox(width: 5), text],
          ),
        );
      }).toList(),
    );
  }
}

// ─── Cricket ─────────────────────────────────────────────────────────────────

class CricketMatchCard extends StatelessWidget {
  final MatchSummary match;
  final bool showLeague;
  const CricketMatchCard(this.match, {super.key, this.showLeague = false});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final m = match;
    final noteColor = m.isLive
        ? AppColors.live
        : Theme.of(context).colorScheme.primary;
    return AppCard(
      onTap: () => openMatch(context, m),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    [
                      if (showLeague) m.leagueName,
                      if (m.title != null) m.title!,
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (m.isLive)
                  const LiveBadge('LIVE')
                else if (m.isFinished)
                  const StatusChip('Result')
                else
                  StatusChip(
                    '${relativeDay(m.date)} · ${fmtTime(m.date)}',
                    icon: Icons.schedule_rounded,
                    color: Theme.of(context).colorScheme.primary,
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Column(
              children: [
                _CricketTeamRow(m.home, dim: m.isFinished && m.away.winner),
                const SizedBox(height: 10),
                _CricketTeamRow(m.away, dim: m.isFinished && m.home.winner),
              ],
            ),
          ),
          if (m.note != null && m.note!.isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: noteColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                m.note!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: noteColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (m.venue != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: [
                  Icon(Icons.place_outlined, size: 13, color: p.textFaint),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      m.venue!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: p.textMuted),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
        ],
      ),
    );
  }
}

class _CricketTeamRow extends StatelessWidget {
  final TeamSide t;
  final bool dim;
  const _CricketTeamRow(this.t, {required this.dim});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        LogoPlate(t.logo, name: t.name, size: 36),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            t.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.heading(
              14,
              weight: t.winner ? FontWeight.w700 : FontWeight.w500,
              color: dim ? p.textMuted : p.text,
            ),
          ),
        ),
        if (t.score != null) ...[
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.42,
            ),
            child: Text(
              t.score!,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.heading(
                14,
                weight: FontWeight.w700,
                color: dim ? p.textMuted : p.text,
                letterSpacing: 0,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Large featured fixture used at the top of the Live tab.
class FeaturedMatchCard extends StatelessWidget {
  final MatchSummary match;
  const FeaturedMatchCard(this.match, {super.key});

  @override
  Widget build(BuildContext context) {
    final m = match;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: GestureDetector(
        onTap: () => openMatch(context, m),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF3C52F0), AppColors.primaryDeep],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.25),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              children: [
                Positioned(right: -30, top: -30, child: _Bubble(150, 0.06)),
                Positioned(left: -40, bottom: -60, child: _Bubble(170, 0.05)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              m.leagueName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: m.isLive
                                  ? AppColors.live
                                  : Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              m.isLive
                                  ? 'LIVE · ${m.clock}'
                                  : m.isUpcoming
                                  ? relativeDay(m.date)
                                  : 'Full time',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _FeaturedTeam(m.home)),
                          SizedBox(
                            width: 110,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  m.isUpcoming
                                      ? fmtTime(m.date)
                                      : '${m.home.score ?? 0} : ${m.away.score ?? 0}',
                                  style: AppFonts.heading(
                                    32,
                                    weight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: 0,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(child: _FeaturedTeam(m.away)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              m.isLive
                                  ? Icons.podcasts_rounded
                                  : Icons.insights_rounded,
                              size: 15,
                              color: const Color(0xFF3B2F00),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              m.isLive ? 'Follow live' : 'Match centre',
                              style: AppFonts.heading(
                                12.5,
                                color: const Color(0xFF3B2F00),
                                letterSpacing: 0,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final double size;
  final double alpha;
  const _Bubble(this.size, this.alpha);

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: alpha),
    ),
  );
}

class _FeaturedTeam extends StatelessWidget {
  final TeamSide t;
  const _FeaturedTeam(this.t);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        LogoPlate(t.logo, name: t.name, size: 60, color: Colors.white),
        const SizedBox(height: 8),
        Text(
          t.shortName,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: AppFonts.heading(13.5, color: Colors.white, height: 1.25),
        ),
      ],
    );
  }
}
