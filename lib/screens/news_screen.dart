import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/nav.dart';
import '../models/news.dart';
import '../providers/providers.dart';
import '../theme/app_colors.dart';
import '../widgets/blue_header.dart';
import '../widgets/common.dart';
import '../widgets/news_tiles.dart';

class NewsScreen extends ConsumerWidget {
  const NewsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 6,
      child: Scaffold(
        appBar: BlueAppBar(
          titleText: 'News',
          actions: [
            HeaderIconButton(
              icon: Icons.refresh_rounded,
              tooltip: 'Refresh',
              onTap: () => _refresh(ref),
            ),
          ],
          tabs: const [
            'For you',
            'Latest',
            'Football',
            'Cricket',
            'Transfers',
            'Saved',
          ],
          scrollableTabs: true,
        ),
        body: const TabBarView(
          children: [
            _ForYou(),
            _Feed(_Kind.latest),
            _Feed(_Kind.football),
            _Feed(_Kind.cricket),
            _Feed(_Kind.transfers),
            _Saved(),
          ],
        ),
      ),
    );
  }
}

Future<void> _refresh(WidgetRef ref) async {
  clearHttpCache(ref);
  ref.invalidate(footballNewsProvider);
  ref.invalidate(cricketNewsProvider);
  ref.invalidate(allNewsProvider);
  await ref.read(allNewsProvider.future).catchError((_) => <NewsArticle>[]);
}

class _ForYou extends ConsumerWidget {
  const _ForYou();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(allNewsProvider);
    return RefreshIndicator(
      onRefresh: () => _refresh(ref),
      child: async.when(
        loading: () => ListView(
          children: const [
            SizedBox(height: 16),
            SkeletonList(count: 1, height: 300),
            SkeletonList(count: 4, height: 84),
          ],
        ),
        error: (e, _) => ListView(
          children: [MessageView.error(e, onRetry: () => _refresh(ref))],
        ),
        data: (all) {
          final withImages = all.where((a) => a.imageUrl != null).toList();
          final hero = withImages.isNotEmpty ? withImages.first : all.first;
          final top = withImages.where((a) => a != hero).take(6).toList();
          final football = all
              .where(
                (a) =>
                    a.topic == NewsTopic.football &&
                    a != hero &&
                    !top.contains(a),
              )
              .take(5);
          final cricket = all
              .where(
                (a) =>
                    a.topic == NewsTopic.cricket &&
                    a != hero &&
                    !top.contains(a),
              )
              .take(5);
          final p = context.palette;

          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 16, 10),
                child: Row(
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      color: AppColors.danger,
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Trending news',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: p.text,
                      ),
                    ),
                  ],
                ),
              ),
              NewsHeroCard(hero),
              if (top.isNotEmpty) ...[
                const SectionTitle('Top stories'),
                SizedBox(
                  height: 214,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: top.length,
                    itemBuilder: (_, i) => _StoryCard(top[i]),
                  ),
                ),
              ],
              if (football.isNotEmpty) ...[
                const SectionTitle('Football'),
                ...football.map(NewsListTile.new),
              ],
              if (cricket.isNotEmpty) ...[
                const SectionTitle('Cricket'),
                ...cricket.map(NewsListTile.new),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _StoryCard extends StatelessWidget {
  final NewsArticle a;
  const _StoryCard(this.a);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: 220,
      margin: const EdgeInsets.only(right: 12),
      child: Material(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openArticle(context, a),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 118, width: 220, child: NetImage(a.imageUrl)),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                child: Text(
                  a.title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.text,
                    height: 1.3,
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

enum _Kind { latest, football, cricket, transfers }

class _Feed extends ConsumerWidget {
  final _Kind kind;
  const _Feed(this.kind);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = switch (kind) {
      _Kind.latest => ref.watch(allNewsProvider),
      _Kind.football || _Kind.transfers => ref.watch(footballNewsProvider),
      _Kind.cricket => ref.watch(cricketNewsProvider),
    };
    return RefreshIndicator(
      onRefresh: () => _refresh(ref),
      child: async.when(
        loading: () => ListView(
          children: const [
            SizedBox(height: 16),
            SkeletonList(count: 7, height: 84),
          ],
        ),
        error: (e, _) => ListView(
          children: [MessageView.error(e, onRetry: () => _refresh(ref))],
        ),
        data: (items) {
          final list = kind == _Kind.transfers
              ? items.where((a) => a.isTransfer).toList()
              : items;
          if (list.isEmpty) {
            return ListView(
              children: const [
                MessageView(
                  icon: Icons.swap_horiz_rounded,
                  title: 'No transfer stories right now',
                  subtitle: 'Pull down to check again.',
                ),
              ],
            );
          }
          final lead = list.firstWhere(
            (a) => a.imageUrl != null,
            orElse: () => list.first,
          );
          return ListView(
            padding: const EdgeInsets.only(top: 16, bottom: 24),
            children: [
              NewsHeroCard(lead),
              ...list.where((a) => a != lead).map(NewsListTile.new),
            ],
          );
        },
      ),
    );
  }
}

class _Saved extends ConsumerWidget {
  const _Saved();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedArticlesProvider);
    if (saved.isEmpty) {
      return const MessageView(
        icon: Icons.bookmark_border_rounded,
        title: 'No saved stories',
        subtitle: 'Tap the bookmark on any article to read it later.',
      );
    }
    return ListView(
      padding: const EdgeInsets.only(top: 12, bottom: 24),
      children: saved.map(NewsListTile.new).toList(),
    );
  }
}
