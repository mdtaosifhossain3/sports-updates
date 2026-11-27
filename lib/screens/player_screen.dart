import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/nav.dart';
import '../models/details.dart';
import '../providers/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/blue_header.dart';
import '../widgets/common.dart';
import '../widgets/news_tiles.dart';

class PlayerScreen extends ConsumerWidget {
  final String playerId;
  final String name;
  const PlayerScreen({super.key, required this.playerId, required this.name});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(playerProvider(playerId));
    final pl = async.valueOrNull;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverAppBar(
              pinned: true,
              expandedHeight:
                  240 + 50 * MediaQuery.textScalerOf(context).scale(1),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              systemOverlayStyle: SystemUiOverlayStyle.light,
              title: Text(
                pl?.name ?? name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.pin,
                background: HexBackground(
                  child: SafeArea(
                    child: Column(
                      children: [
                        const SizedBox(height: 52),
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 112,
                              height: 112,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: 0.12),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.4),
                                  width: 2,
                                ),
                              ),
                              child: ClipOval(
                                child: NetImage(
                                  pl?.headshot,
                                  fit: BoxFit.cover,
                                  fallback: const Icon(
                                    Icons.person_rounded,
                                    color: Colors.white70,
                                    size: 64,
                                  ),
                                ),
                              ),
                            ),
                            if (pl?.teamLogo != null)
                              Positioned(
                                right: -4,
                                bottom: 0,
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  padding: const EdgeInsets.all(5),
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: TeamLogo(pl!.teamLogo, size: 26),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          pl?.name ?? name,
                          style: const TextStyle(
                            fontFamily: AppFonts.display,
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (pl?.position != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.sports_soccer_rounded,
                                  color: Colors.white70,
                                  size: 14,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  [
                                    pl!.position!,
                                    if (pl.jersey != null) pl.jersey!,
                                  ].join(' · '),
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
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
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(46),
                child: Container(
                  color: context.palette.card,
                  child: TabBar(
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
                      Tab(text: 'Profile'),
                      Tab(text: 'Stats'),
                    ],
                  ),
                ),
              ),
            ),
          ],
          body: async.when(
            loading: () => ListView(
              children: const [
                SizedBox(height: 16),
                SkeletonList(count: 3, height: 110),
              ],
            ),
            error: (e, _) => MessageView.error(
              e,
              onRetry: () => ref.invalidate(playerProvider(playerId)),
            ),
            data: (pl) => TabBarView(children: [_Profile(pl), _Stats(pl)]),
          ),
        ),
      ),
    );
  }
}

class _Profile extends StatelessWidget {
  final PlayerProfile pl;
  const _Profile(this.pl);

  @override
  Widget build(BuildContext context) {
    final tiles = <(IconData, String, String)>[
      if (pl.age != null) (Icons.cake_outlined, 'Age', '${pl.age} years'),
      if (pl.dob != null) (Icons.event_outlined, 'Born', pl.dob!),
      if (pl.height != null) (Icons.height_rounded, 'Height', pl.height!),
      if (pl.weight != null)
        (Icons.monitor_weight_outlined, 'Weight', pl.weight!),
      if (pl.jersey != null) (Icons.checkroom_rounded, 'Shirt', pl.jersey!),
      if (pl.position != null) (Icons.place_outlined, 'Position', pl.position!),
    ];
    final p = context.palette;

    return ListView(
      padding: const EdgeInsets.only(top: 16, bottom: 28),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: EqualGrid(
            columns: 3,
            children: tiles.map((t) {
              return Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.border.withValues(alpha: 0.6)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(t.$1, size: 14, color: AppColors.primary),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            t.$2,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: p.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Spacer(),
                    Text(
                      t.$3,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: p.text,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 4),
        if (pl.team != null || pl.nationality != null) ...[
          const SectionTitle('Club & country'),
          if (pl.team != null)
            AppCard(
              onTap: pl.teamId == null
                  ? null
                  : () => openTeam(
                      context,
                      id: pl.teamId!,
                      name: pl.team!,
                      logo: pl.teamLogo,
                      slug: pl.leagueSlug ?? 'all',
                    ),
              child: Row(
                children: [
                  TeamLogo(pl.teamLogo, name: pl.team!, size: 34),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pl.team!,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: p.text,
                          ),
                        ),
                        if (pl.leagueName != null)
                          Text(
                            pl.leagueName!,
                            style: TextStyle(fontSize: 12, color: p.textMuted),
                          ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: p.textFaint),
                ],
              ),
            ),
          if (pl.nationality != null)
            AppCard(
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: NetImage(pl.flag, width: 34, height: 23),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pl.nationality!,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: p.text,
                          ),
                        ),
                        if (pl.birthPlace != null)
                          Text(
                            'Born in ${pl.birthPlace}',
                            style: TextStyle(fontSize: 12, color: p.textMuted),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
        if (pl.videos.isNotEmpty) ...[
          const SectionTitle('Videos & highlights'),
          ...pl.videos.map(NewsListTile.new),
        ],
      ],
    );
  }
}

class _Stats extends StatelessWidget {
  final PlayerProfile pl;
  const _Stats(this.pl);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (pl.stats.isEmpty) {
      return const MessageView(
        icon: Icons.bar_chart_rounded,
        title: 'No stats this season',
      );
    }
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 28),
      children: [
        SectionTitle(pl.statsTitle ?? 'Season stats'),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
          child: Column(
            children: [
              for (var i = 0; i < pl.stats.length; i++) ...[
                if (i > 0) Divider(color: p.border, height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          pl.stats[i].label,
                          style: TextStyle(fontSize: 13.5, color: p.textMuted),
                        ),
                      ),
                      Text(
                        pl.stats[i].value,
                        style: TextStyle(
                          fontFamily: AppFonts.display,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: p.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
