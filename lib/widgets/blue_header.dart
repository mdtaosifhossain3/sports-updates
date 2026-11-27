import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Royal-blue gradient with a faint honeycomb texture.
class HexBackground extends StatelessWidget {
  final Widget child;
  final BorderRadius? borderRadius;
  const HexBackground({super.key, required this.child, this.borderRadius});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.zero,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primaryLight,
              AppColors.primary,
              AppColors.primaryDeep,
            ],
          ),
        ),
        child: CustomPaint(painter: _HexPainter(), child: child),
      ),
    );
  }
}

class _HexPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.045)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    const r = 22.0;
    final w = math.sqrt(3) * r;
    const h = 1.5 * r;
    var row = 0;
    for (double y = -r; y < size.height + r; y += h) {
      final offset = row.isOdd ? w / 2 : 0.0;
      for (double x = -w + offset; x < size.width + w; x += w) {
        final path = Path();
        for (var i = 0; i < 6; i++) {
          final a = math.pi / 180 * (60 * i - 30);
          final px = x + r * math.cos(a);
          final py = y + r * math.sin(a);
          i == 0 ? path.moveTo(px, py) : path.lineTo(px, py);
        }
        path.close();
        canvas.drawPath(path, paint);
      }
      row++;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// App bar used across the app: blue hex background, optional tab strip.
class BlueAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget? title;
  final String? titleText;
  final Widget? leading;
  final List<Widget> actions;
  final List<String>? tabs;
  final TabController? controller;
  final bool showBack;
  final bool scrollableTabs;

  const BlueAppBar({
    super.key,
    this.title,
    this.titleText,
    this.leading,
    this.actions = const [],
    this.tabs,
    this.controller,
    this.showBack = false,
    this.scrollableTabs = false,
  });

  @override
  Size get preferredSize => Size.fromHeight(56 + (tabs == null ? 0 : 46));

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: HexBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 56,
                child: Row(
                  children: [
                    const SizedBox(width: 4),
                    if (leading != null)
                      leading!
                    else if (showBack)
                      HeaderIconButton(
                        icon: Icons.arrow_back_rounded,
                        onTap: () => Navigator.of(context).maybePop(),
                        tooltip: 'Back',
                      )
                    else
                      const SizedBox(width: 12),
                    const SizedBox(width: 4),
                    Expanded(
                      child:
                          title ??
                          Text(
                            titleText ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.heading(19, color: Colors.white),
                          ),
                    ),
                    ...actions,
                    const SizedBox(width: 6),
                  ],
                ),
              ),
              if (tabs != null)
                SizedBox(
                  height: 46,
                  child: HeaderTabs(
                    tabs: tabs!,
                    controller: controller,
                    scrollable: scrollableTabs,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class HeaderTabs extends StatelessWidget {
  final List<String> tabs;
  final TabController? controller;
  final bool scrollable;

  const HeaderTabs({
    super.key,
    required this.tabs,
    this.controller,
    this.scrollable = false,
  });

  @override
  Widget build(BuildContext context) {
    return TabBar(
      controller: controller,
      isScrollable: scrollable,
      tabAlignment: scrollable ? TabAlignment.start : TabAlignment.fill,
      dividerColor: Colors.transparent,
      labelColor: Colors.white,
      unselectedLabelColor: Colors.white.withValues(alpha: 0.6),
      labelStyle: AppFonts.heading(14, letterSpacing: 0),
      unselectedLabelStyle: AppFonts.heading(
        14,
        weight: FontWeight.w500,
        letterSpacing: 0,
      ),
      indicatorSize: TabBarIndicatorSize.label,
      indicator: const UnderlineTabIndicator(
        borderSide: BorderSide(color: AppColors.accent, width: 3),
        borderRadius: BorderRadius.vertical(top: Radius.circular(3)),
        insets: EdgeInsets.symmetric(horizontal: 2),
      ),
      overlayColor: WidgetStateProperty.all(Colors.white10),
      labelPadding: EdgeInsets.symmetric(horizontal: scrollable ? 14 : 4),
      tabs: tabs.map((t) => Tab(text: t, height: 44)).toList(),
    );
  }
}

class HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final bool filled;

  const HeaderIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.tooltip,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final btn = Material(
      color: filled ? Colors.white.withValues(alpha: 0.16) : Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}
