import 'package:flutter/material.dart';

import '../core/nav.dart';
import '../models/details.dart';
import '../theme/app_colors.dart';

/// Vertical pitch with the starting XI laid out by formation.
class PitchView extends StatelessWidget {
  final Lineup lineup;
  final Color kitColor;
  const PitchView({
    super.key,
    required this.lineup,
    this.kitColor = AppColors.primaryDeep,
  });

  /// Splits starters into lines (GK first) using the formation string and
  /// each player's position label for depth / side ordering.
  static List<List<LineupPlayer>> lines(Lineup l) {
    final starters = [...l.starters];
    if (starters.isEmpty) return const [];
    final counts = (l.formation ?? '')
        .split('-')
        .map((s) => int.tryParse(s.trim()) ?? 0)
        .where((n) => n > 0)
        .toList();
    final total = counts.fold<int>(0, (a, b) => a + b);

    starters.sort((a, b) {
      final d = _depth(a.position).compareTo(_depth(b.position));
      return d != 0 ? d : a.formationPlace.compareTo(b.formationPlace);
    });

    final gk = starters.first;
    final outfield = starters.skip(1).toList();
    final result = <List<LineupPlayer>>[
      [gk],
    ];
    if (counts.isEmpty || total != outfield.length) {
      // Unknown formation: chunk by depth groups.
      final byDepth = <int, List<LineupPlayer>>{};
      for (final p in outfield) {
        byDepth.putIfAbsent(_depth(p.position).round(), () => []).add(p);
      }
      final keys = byDepth.keys.toList()..sort();
      for (final k in keys) {
        result.add(
          byDepth[k]!
            ..sort((a, b) => _side(a.position).compareTo(_side(b.position))),
        );
      }
      return result;
    }
    var i = 0;
    for (final c in counts) {
      final line = outfield.sublist(i, i + c)
        ..sort((a, b) => _side(a.position).compareTo(_side(b.position)));
      result.add(line);
      i += c;
    }
    return result;
  }

  static double _depth(String pos) {
    final p = pos.toUpperCase();
    if (p == 'G' || p == 'GK') return 0;
    if (p.contains('WB')) return 1.6;
    if (p == 'D' ||
        p.startsWith('CD') ||
        p == 'RB' ||
        p == 'LB' ||
        p == 'SW' ||
        p == 'CB') {
      return 1;
    }
    if (p.startsWith('DM')) return 2;
    if (p.startsWith('AM')) return 4;
    if (p == 'M' || p.startsWith('CM') || p == 'LM' || p == 'RM') return 3;
    if (p == 'F' ||
        p.startsWith('CF') ||
        p == 'LW' ||
        p == 'RW' ||
        p == 'ST' ||
        p == 'S' ||
        p.startsWith('LF') ||
        p.startsWith('RF')) {
      return 5;
    }
    return 3;
  }

  /// Negative = left side of the pitch (from the team's perspective).
  static int _side(String pos) {
    final p = pos.toUpperCase();
    if (p.endsWith('-L') || p.startsWith('L')) return -1;
    if (p.endsWith('-R') || p.startsWith('R')) return 1;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final rows = lines(lineup);
    return AspectRatio(
      aspectRatio: 0.72,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: CustomPaint(
          painter: _PitchPainter(),
          child: LayoutBuilder(
            builder: (context, c) {
              final children = <Widget>[];
              final n = rows.length;
              for (var r = 0; r < n; r++) {
                final y = n == 1 ? 0.5 : 0.07 + (r / (n - 1)) * 0.84;
                final line = rows[r];
                for (var k = 0; k < line.length; k++) {
                  // Mirror so the team's left appears on the viewer's right
                  // (GK at the top, attacking downwards).
                  final x = (line.length - k) / (line.length + 1);
                  children.add(
                    Positioned(
                      left: x * c.maxWidth - 40,
                      top: y * c.maxHeight - 26,
                      width: 80,
                      child: _PitchPlayer(line[k], kitColor: kitColor),
                    ),
                  );
                }
              }
              return Stack(children: children);
            },
          ),
        ),
      ),
    );
  }
}

class _PitchPlayer extends StatelessWidget {
  final LineupPlayer p;
  final Color kitColor;
  const _PitchPlayer(this.p, {required this.kitColor});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => openPlayer(context, id: p.id, name: p.name),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.position == 'G' ? AppColors.accent : kitColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  p.jersey,
                  style: TextStyle(
                    color: p.position == 'G' ? Colors.black87 : Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              if (p.goals > 0)
                Positioned(
                  right: -8,
                  top: -4,
                  child: _Marker(
                    color: Colors.white,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.sports_soccer,
                          size: 11,
                          color: Colors.black87,
                        ),
                        if (p.goals > 1)
                          Padding(
                            padding: const EdgeInsets.only(left: 1, right: 2),
                            child: Text(
                              '${p.goals}',
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              if (p.red > 0 || p.yellow > 0)
                Positioned(
                  left: -5,
                  top: -3,
                  child: Container(
                    width: 8,
                    height: 11,
                    decoration: BoxDecoration(
                      color: p.red > 0
                          ? AppColors.redCard
                          : AppColors.yellowCard,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              if (p.subbedOut)
                const Positioned(
                  right: -6,
                  bottom: -4,
                  child: _Marker(
                    color: Colors.white,
                    child: Icon(
                      Icons.south_rounded,
                      size: 10,
                      color: AppColors.danger,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              p.shortName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Marker extends StatelessWidget {
  final Widget child;
  final Color color;
  const _Marker({required this.child, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(1.5),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(10),
    ),
    child: child,
  );
}

class _PitchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    // Grass stripes
    final stripes = 8;
    for (var i = 0; i < stripes; i++) {
      canvas.drawRect(
        Rect.fromLTWH(0, s.height / stripes * i, s.width, s.height / stripes),
        Paint()..color = i.isEven ? AppColors.pitch : AppColors.pitchDark,
      );
    }
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    const m = 10.0;
    final r = Rect.fromLTWH(m, m, s.width - 2 * m, s.height - 2 * m);
    canvas.drawRect(r, line);
    canvas.drawLine(
      Offset(r.left, s.height / 2),
      Offset(r.right, s.height / 2),
      line,
    );
    canvas.drawCircle(Offset(s.width / 2, s.height / 2), s.width * 0.14, line);
    // Penalty areas
    final boxW = s.width * 0.58;
    final boxH = s.height * 0.14;
    final smallW = s.width * 0.28;
    final smallH = s.height * 0.05;
    canvas.drawRect(
      Rect.fromLTWH((s.width - boxW) / 2, r.top, boxW, boxH),
      line,
    );
    canvas.drawRect(
      Rect.fromLTWH((s.width - smallW) / 2, r.top, smallW, smallH),
      line,
    );
    canvas.drawRect(
      Rect.fromLTWH((s.width - boxW) / 2, r.bottom - boxH, boxW, boxH),
      line,
    );
    canvas.drawRect(
      Rect.fromLTWH((s.width - smallW) / 2, r.bottom - smallH, smallW, smallH),
      line,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
