import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../core/nav.dart';
import '../models/news.dart';
import '../providers/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/blue_header.dart';
import '../widgets/common.dart';

/// Reader view: lead image, headline, and the article text pulled from the
/// source page when possible, with a link out to the full story.
class ArticleScreen extends ConsumerWidget {
  final NewsArticle article;
  const ArticleScreen({super.key, required this.article});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = article;
    final p = context.palette;
    final body = ref.watch(articleBodyProvider(a.link));
    final saved = ref.watch(savedArticlesProvider).any((x) => x.link == a.link);
    final image = a.imageUrl ?? body.valueOrNull?.image;

    return Scaffold(
      backgroundColor: p.card,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: image == null ? null : 260,
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            systemOverlayStyle: SystemUiOverlayStyle.light,
            title: Text(
              a.source,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            actions: [
              HeaderIconButton(
                icon: saved
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                tooltip: saved ? 'Remove from saved' : 'Save',
                onTap: () {
                  ref.read(savedArticlesProvider.notifier).toggle(a);
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        behavior: SnackBarBehavior.floating,
                        content: Text(
                          saved ? 'Removed from saved' : 'Saved for later',
                        ),
                      ),
                    );
                },
              ),
              HeaderIconButton(
                icon: Icons.link_rounded,
                tooltip: 'Copy link',
                onTap: () {
                  Clipboard.setData(ClipboardData(text: a.link));
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      const SnackBar(
                        behavior: SnackBarBehavior.floating,
                        content: Text('Link copied'),
                      ),
                    );
                },
              ),
              const SizedBox(width: 6),
            ],
            flexibleSpace: image == null
                ? const HexBackground(child: SizedBox.expand())
                : FlexibleSpaceBar(
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        NetImage(image),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black45,
                                Colors.transparent,
                                Colors.black26,
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                      switch (a.topic) {
                        NewsTopic.football => 'FOOTBALL',
                        NewsTopic.cricket => 'CRICKET',
                        NewsTopic.general => 'SPORT',
                      },
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    a.title,
                    style: TextStyle(
                      fontFamily: AppFonts.display,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: p.text,
                      height: 1.28,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 14,
                        color: p.textFaint,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        a.published == null
                            ? a.source
                            : '${timeAgo(a.published)} · ${fmtFullDateTime(a.published!)}',
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                    ],
                  ),
                  if (a.author != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'By ${a.author}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.textMuted,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Divider(color: p.border),
                  const SizedBox(height: 16),
                  if (a.summary != null) ...[
                    Text(
                      a.summary!,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: p.text,
                        height: 1.55,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  ...body.when(
                    loading: () => [
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        ),
                      ),
                    ],
                    error: (_, _) => [const SizedBox.shrink()],
                    data: (b) {
                      final paras = b.paragraphs
                          .where(
                            (t) =>
                                a.summary == null ||
                                !a.summary!.startsWith(
                                  t.substring(0, t.length.clamp(0, 60)),
                                ),
                          )
                          .toList();
                      return paras
                          .map(
                            (t) => Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Text(
                                t,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  color: p.text.withValues(alpha: 0.88),
                                  height: 1.65,
                                ),
                              ),
                            ),
                          )
                          .toList();
                    },
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 36),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  onPressed: () => openExternal(a.link),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: Text('Read full story on ${a.source}'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
