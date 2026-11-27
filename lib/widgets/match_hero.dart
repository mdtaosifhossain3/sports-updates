import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/nav.dart';
import '../models/match.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'blue_header.dart';
import 'common.dart';

/// Scaffold with a tall blue hero that collapses into a compact title bar,
/// and a white tab strip pinned underneath.
class HeroTabScaffold extends StatelessWidget {
  final Widget hero;
  final double heroHeight;
  final String compactTitle;
  final List<String> tabs;
  final List<Widget> views;
  final List<Widget> actions;
  final bool scrollableTabs;

  const HeroTabScaffold({
    super.key,
    required this.hero,
    required this.heroHeight,
    required this.compactTitle,
    required this.tabs,
    required this.views,
    this.actions = const [],
    this.scrollableTabs = false,
  });

  static const _tabHeight = 48.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverAppBar(
              pinned: true,
              expandedHeight: heroHeight + _tabHeight,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              systemOverlayStyle: SystemUiOverlayStyle.light,
              leading: HeaderIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Back',
                onTap: () => Navigator.of(context).maybePop(),
              ),
              actions: [...actions, const SizedBox(width: 6)],
              flexibleSpace: LayoutBuilder(
                builder: (context, c) {
                  final top = MediaQuery.paddingOf(context).top;
                  final minH = top + kToolbarHeight + _tabHeight;
                  final maxH = top + heroHeight + _tabHeight;
                  final t = ((c.maxHeight - minH) / (maxH - minH)).clamp(
                    0.0,
                    1.0,
                  );
                  return HexBackground(
                    child: Stack(
                      children: [
                        Positioned(
                          left: 16,
                          right: 16,
                          top: top + kToolbarHeight - 6,
                          bottom: _tabHeight + 14,
                          child: IgnorePointer(
                            ignoring: t < 0.5,
                            child: Opacity(
                              opacity: Curves.easeIn.transform(t),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.topCenter,
                                child: SizedBox(
                                  width: MediaQuery.sizeOf(context).width - 32,
                                  child: hero,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: top,
                          left: 64,
                          right: 64,
                          height: kToolbarHeight,
                          child: Opacity(
                            opacity: (1 - t * 2).clamp(0.0, 1.0),
                            child: Center(
                              child: Text(
                                compactTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppFonts.heading(
                                  16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(_tabHeight),
                child: Container(
                  height: _tabHeight,
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  child: TabBar(
                    isScrollable: scrollableTabs,
                    tabAlignment: scrollableTabs
                        ? TabAlignment.start
                        : TabAlignment.fill,
                    labelColor: Theme.of(context).colorScheme.primary,
                    unselectedLabelColor: p.textMuted,
                    labelStyle: AppFonts.heading(13.5, letterSpacing: 0),
                    unselectedLabelStyle: AppFonts.heading(
                      13.5,
                      weight: FontWeight.w500,
                      letterSpacing: 0,
                    ),
                    indicatorColor: AppColors.accent,
                    indicatorWeight: 3,
                    indicatorSize: TabBarIndicatorSize.label,
                    dividerColor: p.border,
                    labelPadding: EdgeInsets.symmetric(
                      horizontal: scrollableTabs ? 16 : 4,
                    ),
                    tabs: tabs.map((t) => Tab(text: t)).toList(),
                  ),
                ),
              ),
            ),
          ],
          body: TabBarView(children: views),
        ),
      ),
    );
  }
}

/// Team block used inside the hero: white logo plate + name.
class HeroTeam extends StatelessWidget {
  final TeamSide team;
  final String slug;
  final bool tappable;
  const HeroTeam(
    this.team, {
    super.key,
    this.slug = 'all',
    this.tappable = true,
  });

  @override
  Widget build(BuildContext context) {
    final body = Column(
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: LogoPlate(
            team.logo,
            name: team.name,
            size: 66,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          team.name,
          maxLines: 2,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: AppFonts.heading(14, color: Colors.white, height: 1.25),
        ),
      ],
    );
    if (!tappable) return body;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => openTeam(
        context,
        id: team.id,
        name: team.name,
        logo: team.logo,
        slug: slug,
      ),
      child: body,
    );
  }
}

/// Translucent pill for text on the blue hero.
class HeroPill extends StatelessWidget {
  final String text;
  final Color? color;
  final IconData? icon;
  const HeroPill(this.text, {super.key, this.color, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color ?? Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: Colors.white),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
