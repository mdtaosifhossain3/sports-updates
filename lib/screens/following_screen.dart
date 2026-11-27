import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../core/nav.dart';
import '../models/match.dart';
import '../providers/providers.dart';
import '../theme/app_colors.dart';
import '../widgets/blue_header.dart';
import '../widgets/common.dart';

const _logoBase = 'https://a.espncdn.com/i/teamlogos/soccer/500';

/// Clubs offered as one-tap follows.
const _suggested = <FollowedTeam>[
  FollowedTeam(
    id: '86',
    name: 'Real Madrid',
    logo: '$_logoBase/86.png',
    slug: 'esp.1',
  ),
  FollowedTeam(
    id: '83',
    name: 'Barcelona',
    logo: '$_logoBase/83.png',
    slug: 'esp.1',
  ),
  FollowedTeam(
    id: '382',
    name: 'Manchester City',
    logo: '$_logoBase/382.png',
    slug: 'eng.1',
  ),
  FollowedTeam(
    id: '364',
    name: 'Liverpool',
    logo: '$_logoBase/364.png',
    slug: 'eng.1',
  ),
  FollowedTeam(
    id: '359',
    name: 'Arsenal',
    logo: '$_logoBase/359.png',
    slug: 'eng.1',
  ),
  FollowedTeam(
    id: '360',
    name: 'Manchester United',
    logo: '$_logoBase/360.png',
    slug: 'eng.1',
  ),
  FollowedTeam(
    id: '363',
    name: 'Chelsea',
    logo: '$_logoBase/363.png',
    slug: 'eng.1',
  ),
  FollowedTeam(
    id: '132',
    name: 'Bayern Munich',
    logo: '$_logoBase/132.png',
    slug: 'ger.1',
  ),
  FollowedTeam(
    id: '160',
    name: 'Paris Saint-Germain',
    logo: '$_logoBase/160.png',
    slug: 'fra.1',
  ),
  FollowedTeam(
    id: '111',
    name: 'Juventus',
    logo: '$_logoBase/111.png',
    slug: 'ita.1',
  ),
  FollowedTeam(
    id: '110',
    name: 'Inter Milan',
    logo: '$_logoBase/110.png',
    slug: 'ita.1',
  ),
  FollowedTeam(
    id: '20232',
    name: 'Inter Miami',
    logo: '$_logoBase/20232.png',
    slug: 'usa.1',
  ),
];

class FollowingScreen extends ConsumerWidget {
  const FollowingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final followed = ref.watch(followedTeamsProvider);
    final suggestions = _suggested
        .where((s) => !followed.any((f) => f.id == s.id))
        .toList();
    final p = context.palette;

    return Scaffold(
      appBar: const BlueAppBar(titleText: 'Following'),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          if (followed.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: MessageView(
                icon: Icons.star_outline_rounded,
                title: 'Follow your teams',
                subtitle:
                    'See their next match and latest result here. Tap a club below, or the star on any team page.',
              ),
            )
          else ...[
            const SectionTitle('Your teams'),
            ...followed.map((t) => _FollowedTile(t)),
          ],
          if (suggestions.isNotEmpty) ...[
            const SectionTitle('Popular clubs'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: EqualGrid(
                columns: 3,
                children: suggestions.map((s) {
                  return Material(
                    color: p.card,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () =>
                          ref.read(followedTeamsProvider.notifier).toggle(s),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: p.border.withValues(alpha: 0.6),
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 14,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TeamLogo(s.logo, name: s.name, size: 40),
                            const SizedBox(height: 8),
                            Text(
                              s.name,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: p.text,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_rounded,
                                  size: 14,
                                  color: AppColors.primary,
                                ),
                                Text(
                                  'Follow',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FollowedTile extends ConsumerWidget {
  final FollowedTeam t;
  const _FollowedTile(this.t);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final key = (id: t.id, slug: t.slug);
    final info = ref.watch(teamProvider(key)).valueOrNull;
    final results = ref.watch(teamResultsProvider(key)).valueOrNull;
    final last = results?.where((m) => m.isFinished).firstOrNull;
    final next = info?.nextMatch;

    String line(MatchSummary m, {required bool upcoming}) {
      final home = m.home.id == t.id;
      final opp = home ? m.away : m.home;
      if (upcoming) {
        return '${home ? 'vs' : '@'} ${opp.shortName} · ${relativeDay(m.date)} ${fmtTime(m.date)}';
      }
      final mine = home ? m.home.score : m.away.score;
      final theirs = home ? m.away.score : m.home.score;
      return '${home ? 'vs' : '@'} ${opp.shortName} · ${mine ?? '-'}-${theirs ?? '-'}';
    }

    return AppCard(
      onTap: () =>
          openTeam(context, id: t.id, name: t.name, logo: t.logo, slug: t.slug),
      child: Row(
        children: [
          TeamLogo(t.logo, name: t.name, size: 44),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.name,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: p.text,
                  ),
                ),
                if (info?.standingSummary != null)
                  Text(
                    info!.standingSummary!,
                    style: TextStyle(fontSize: 11.5, color: p.textMuted),
                  ),
                const SizedBox(height: 6),
                if (next != null)
                  _MiniLine(
                    icon: Icons.event_rounded,
                    color: AppColors.primary,
                    text: 'Next: ${line(next, upcoming: true)}',
                    onTap: () => openMatch(context, next),
                  ),
                if (last != null)
                  _MiniLine(
                    icon: Icons.history_rounded,
                    color: p.textMuted,
                    text: 'Last: ${line(last, upcoming: false)}',
                    onTap: () => openMatch(context, last),
                  ),
                if (info == null)
                  Text(
                    'Loading…',
                    style: TextStyle(fontSize: 12, color: p.textFaint),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Unfollow',
            icon: const Icon(Icons.star_rounded, color: AppColors.accent),
            onPressed: () => ref.read(followedTeamsProvider.notifier).toggle(t),
          ),
        ],
      ),
    );
  }
}

class _MiniLine extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  final VoidCallback onTap;
  const _MiniLine({
    required this.icon,
    required this.color,
    required this.text,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Row(
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: context.palette.text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
