import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../core/api_client.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

// ─── Elevation ───────────────────────────────────────────────────────────────

/// Soft, diffuse card shadow. Dark mode relies on a hairline border instead.
List<BoxShadow> cardShadow(BuildContext context, {double strength = 1}) {
  if (Theme.of(context).brightness == Brightness.dark) return const [];
  return [
    BoxShadow(
      color: const Color(0xFF1A2560).withValues(alpha: 0.06 * strength),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: const Color(0xFF1A2560).withValues(alpha: 0.04 * strength),
      blurRadius: 4,
      offset: const Offset(0, 1),
    ),
  ];
}

BoxDecoration cardDecoration(
  BuildContext context, {
  double radius = 18,
  Color? color,
  Color? borderColor,
}) {
  final p = context.palette;
  final dark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    color: color ?? p.card,
    borderRadius: BorderRadius.circular(radius),
    boxShadow: cardShadow(context),
    border: borderColor != null
        ? Border.all(color: borderColor, width: 1.2)
        : dark
        ? Border.all(color: p.border)
        : null,
  );
}

// ─── Images ──────────────────────────────────────────────────────────────────

class NetImage extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? fallback;

  const NetImage(
    this.url, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    final fb =
        fallback ??
        Container(
          width: width,
          height: height,
          color: context.palette.chip,
          alignment: Alignment.center,
          child: Icon(
            Icons.image_outlined,
            color: context.palette.textFaint,
            size: 22,
          ),
        );
    if (url == null || url!.isEmpty) return fb;
    return CachedNetworkImage(
      imageUrl: url!,
      width: width,
      height: height,
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 200),
      placeholder: (_, _) =>
          Container(width: width, height: height, color: context.palette.chip),
      errorWidget: (_, _, _) => fb,
    );
  }
}

/// A club / country badge. Teams without a logo get a coloured shield with
/// their initials, so every team is still recognisable in lists.
class TeamLogo extends StatelessWidget {
  final String? url;
  final String name;
  final double size;

  const TeamLogo(this.url, {super.key, this.name = '', this.size = 32});

  static const _swatches = [
    Color(0xFF2234D4),
    Color(0xFF0E9F6E),
    Color(0xFFE02424),
    Color(0xFFD97706),
    Color(0xFF7E3AF2),
    Color(0xFF0891B2),
    Color(0xFFDB2777),
    Color(0xFF475569),
  ];

  @override
  Widget build(BuildContext context) {
    final words = name
        .replaceAll(RegExp(r'[^A-Za-z0-9 ]'), ' ')
        .split(RegExp(r'\s+'))
        .where(
          (w) =>
              w.isNotEmpty &&
              !const {'FC', 'CF', 'SC', 'AFC', 'The'}.contains(w),
        )
        .toList();
    final initials = words.isEmpty
        ? '?'
        : words.length == 1
        ? words.first.substring(0, words.first.length.clamp(0, 2)).toUpperCase()
        : (words[0][0] + words[1][0]).toUpperCase();
    final color = _swatches[name.hashCode.abs() % _swatches.length];

    final fallback = SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.shield_rounded,
            size: size,
            color: color.withValues(alpha: 0.14),
          ),
          Padding(
            padding: EdgeInsets.only(bottom: size * 0.06),
            child: Text(
              initials,
              style: AppFonts.heading(
                size * 0.3,
                weight: FontWeight.w700,
                color: color,
                letterSpacing: 0,
              ),
            ),
          ),
        ],
      ),
    );
    if (url == null || url!.isEmpty) return fallback;
    return SizedBox(
      width: size,
      height: size,
      child: CachedNetworkImage(
        imageUrl: url!,
        fit: BoxFit.contain,
        fadeInDuration: const Duration(milliseconds: 150),
        placeholder: (_, _) => fallback,
        errorWidget: (_, _, _) => fallback,
      ),
    );
  }
}

/// Logo sitting on a soft circular plate.
class LogoPlate extends StatelessWidget {
  final String? url;
  final String name;
  final double size;
  final Color? color;
  const LogoPlate(
    this.url, {
    super.key,
    this.name = '',
    this.size = 48,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.17),
      decoration: BoxDecoration(
        color: color ?? context.palette.cardAlt,
        shape: BoxShape.circle,
      ),
      child: TeamLogo(url, name: name, size: size * 0.66),
    );
  }
}

// ─── Layout ──────────────────────────────────────────────────────────────────

/// Grid whose rows grow to fit their tallest tile, so text never clips
/// on small screens or with large accessibility font sizes.
class EqualGrid extends StatelessWidget {
  final int columns;
  final double spacing;
  final List<Widget> children;

  const EqualGrid({
    super.key,
    required this.columns,
    required this.children,
    this.spacing = 10,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += columns) {
      final slice = children.sublist(
        i,
        (i + columns).clamp(0, children.length),
      );
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: spacing),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var k = 0; k < columns; k++) ...[
                  if (k > 0) SizedBox(width: spacing),
                  Expanded(
                    child: k < slice.length ? slice[k] : const SizedBox(),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

// ─── Containers ──────────────────────────────────────────────────────────────

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final Color? borderColor;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.fromLTRB(16, 0, 16, 12),
    this.onTap,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: cardDecoration(context, borderColor: borderColor),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Small rounded caption (e.g. competition name).
class Pill extends StatelessWidget {
  final String text;
  final Widget? leading;
  final bool expand;

  const Pill(this.text, {super.key, this.leading, this.expand = false});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: p.cardAlt,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 6)],
          Flexible(
            child: Text(
              text,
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
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final IconData? icon;
  final EdgeInsetsGeometry padding;

  const SectionTitle(
    this.title, {
    super.key,
    this.action,
    this.onAction,
    this.icon,
    this.padding = const EdgeInsets.fromLTRB(20, 20, 16, 12),
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: primary),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(title, style: AppFonts.heading(16, color: p.text)),
          ),
          if (action != null)
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(
                  children: [
                    Text(
                      action!,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: primary,
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, size: 18, color: primary),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Status badges ───────────────────────────────────────────────────────────

class LiveBadge extends StatefulWidget {
  final String text;
  const LiveBadge(this.text, {super.key});

  @override
  State<LiveBadge> createState() => _LiveBadgeState();
}

class _LiveBadgeState extends State<LiveBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.live.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FadeTransition(
            opacity: Tween(begin: 0.3, end: 1.0).animate(_c),
            child: Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: AppColors.live,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            widget.text,
            style: const TextStyle(
              color: AppColors.live,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color? color;
  const StatusChip(this.text, {super.key, this.icon, this.color});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = color ?? p.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color != null ? c.withValues(alpha: 0.1) : p.chip,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: c),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: c,
            ),
          ),
        ],
      ),
    );
  }
}

class FormBadge extends StatelessWidget {
  final String result;
  final double size;
  const FormBadge(this.result, {super.key, this.size = 22});

  @override
  Widget build(BuildContext context) {
    final color = switch (result.toUpperCase()) {
      'W' => AppColors.win,
      'L' => AppColors.loss,
      _ => AppColors.draw,
    };
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Text(
        result.toUpperCase(),
        style: AppFonts.heading(
          size * 0.5,
          weight: FontWeight.w700,
          color: Colors.white,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

/// Small rounded icon tile used beside info rows.
class IconTile extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final double size;
  const IconTile(this.icon, {super.key, this.color, this.size = 34});

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, size: size * 0.5, color: c),
    );
  }
}

// ─── Async states ────────────────────────────────────────────────────────────

class SkeletonList extends StatelessWidget {
  final int count;
  final double height;
  const SkeletonList({super.key, this.count = 5, this.height = 118});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Shimmer.fromColors(
      baseColor: dark ? const Color(0xFF1B2242) : const Color(0xFFE6E9F2),
      highlightColor: dark ? const Color(0xFF283057) : const Color(0xFFF7F8FC),
      child: Column(
        children: List.generate(
          count,
          (_) => Container(
            height: height,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
      ),
    );
  }
}

class MessageView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  factory MessageView.error(Object error, {VoidCallback? onRetry}) {
    final msg = error is ApiException
        ? error.message
        : 'Something went wrong while loading.';
    return MessageView(
      icon: Icons.wifi_off_rounded,
      title: 'Couldn’t load this',
      subtitle: msg,
      actionLabel: onRetry == null ? null : 'Try again',
      onAction: onRetry,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final primary = Theme.of(context).colorScheme.primary;
    // Scrollable so the message never clips in short spaces (e.g. under
    // a tall collapsing header on small phones).
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: c.maxHeight.isFinite ? c.maxHeight : 0,
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 48),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 32, color: primary),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppFonts.heading(17, color: p.text),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      subtitle!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: p.textMuted,
                        height: 1.45,
                      ),
                    ),
                  ],
                  if (actionLabel != null) ...[
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: onAction,
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(actionLabel!),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
