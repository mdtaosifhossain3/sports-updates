import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/nav.dart';
import '../models/news.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'common.dart';

String _topicLabel(NewsTopic t) => switch (t) {
  NewsTopic.football => 'FOOTBALL',
  NewsTopic.cricket => 'CRICKET',
  NewsTopic.general => 'SPORT',
};

/// Lead story: headline set over the photo, summary underneath.
class NewsHeroCard extends StatelessWidget {
  final NewsArticle article;
  const NewsHeroCard(this.article, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final a = article;
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: () => openArticle(context, a),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: Stack(
              fit: StackFit.expand,
              children: [
                NetImage(a.imageUrl, fallback: _ImageFallback(a)),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.35, 1],
                      colors: [Colors.transparent, Color(0xD9000000)],
                    ),
                  ),
                ),
                Positioned(
                  left: 14,
                  top: 14,
                  child: Row(
                    children: [
                      _Tag(a.source, dark: true),
                      const SizedBox(width: 6),
                      _Tag(_topicLabel(a.topic)),
                    ],
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 14,
                  child: Text(
                    a.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.heading(
                      18,
                      color: Colors.white,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (a.summary != null) ...[
                  Text(
                    a.summary!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: p.textMuted,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                _Meta(a),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact story card: thumbnail left, topic + headline right.
class NewsListTile extends StatelessWidget {
  final NewsArticle article;
  const NewsListTile(this.article, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final a = article;
    return AppCard(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.all(10),
      onTap: () => openArticle(context, a),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 92,
              height: 84,
              child: NetImage(
                a.imageUrl,
                fallback: _ImageFallback(a, small: true),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _topicLabel(a.topic),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  a.title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.heading(
                    13.5,
                    color: p.text,
                    height: 1.3,
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 6),
                _Meta(a),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  final NewsArticle a;
  const _Meta(this.a);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = TextStyle(fontSize: 11, color: p.textMuted);
    return Row(
      children: [
        Icon(Icons.schedule_rounded, size: 12, color: p.textFaint),
        const SizedBox(width: 4),
        Text(timeAgo(a.published), style: style),
        Text('  ·  ', style: style),
        Flexible(
          child: Text(
            a.source,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final bool dark;
  const _Tag(this.text, {this.dark = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: dark ? Colors.black.withValues(alpha: 0.5) : AppColors.accent,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: dark ? Colors.white : const Color(0xFF3B2F00),
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: dark ? 0 : 0.5,
        ),
      ),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  final NewsArticle a;
  final bool small;
  const _ImageFallback(this.a, {this.small = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryLight, AppColors.primaryDeep],
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        a.topic == NewsTopic.cricket
            ? Icons.sports_cricket_rounded
            : Icons.sports_soccer_rounded,
        color: Colors.white.withValues(alpha: 0.5),
        size: small ? 26 : 48,
      ),
    );
  }
}
