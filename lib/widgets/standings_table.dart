import 'package:flutter/material.dart';

import '../core/nav.dart';
import '../models/details.dart';
import '../theme/app_colors.dart';
import 'common.dart';

/// League table card. Highlights [highlightIds] (e.g. the two match teams).
class StandingsTable extends StatelessWidget {
  final StandingGroup group;
  final Set<String> highlightIds;
  final String slug;
  final bool cricket;
  final int? limit;

  const StandingsTable({
    super.key,
    required this.group,
    this.highlightIds = const {},
    this.slug = 'all',
    this.cricket = false,
    this.limit,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final primary = Theme.of(context).colorScheme.primary;
    final rows = limit == null ? group.rows : group.rows.take(limit!).toList();
    final head = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      color: p.textFaint,
    );
    final cell = TextStyle(
      fontSize: 12.5,
      color: p.text,
      fontWeight: FontWeight.w500,
    );

    Widget num(String v, TextStyle st, {double w = 28}) => SizedBox(
      width: w,
      child: Text(v, textAlign: TextAlign.center, style: st),
    );

    final legend = <String, String>{};
    for (final r in rows) {
      if (r.noteColor != null && r.noteText != null) {
        legend[r.noteText!] = r.noteColor!;
      }
    }

    return AppCard(
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (group.name.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Pill(group.name),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                SizedBox(width: 30, child: Text('#', style: head)),
                Expanded(child: Text('Team', style: head)),
                num('P', head),
                num('W', head),
                num(cricket ? 'NR' : 'D', head),
                num('L', head),
                num(cricket ? 'NRR' : 'GD', head, w: cricket ? 44 : 34),
                num('Pts', head, w: 34),
              ],
            ),
          ),
          ...rows.map((r) {
            final hl = highlightIds.contains(r.teamId);
            final noteColor = _parseColor(r.noteColor);
            return InkWell(
              onTap: cricket
                  ? null
                  : () => openTeam(
                      context,
                      id: r.teamId,
                      name: r.team,
                      logo: r.logo,
                      slug: slug,
                    ),
              child: Container(
                color: hl ? primary.withValues(alpha: 0.07) : null,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 30,
                      child: Row(
                        children: [
                          Container(
                            width: 3,
                            height: 16,
                            color: noteColor ?? Colors.transparent,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              '${r.rank == 0 ? '-' : r.rank}',
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.clip,
                              style: cell.copyWith(
                                color: p.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    TeamLogo(r.logo, name: r.team, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        r.team,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: cell.copyWith(
                          fontWeight: hl ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                    num('${r.played}', cell),
                    num('${r.won}', cell),
                    num('${r.drawn}', cell),
                    num('${r.lost}', cell),
                    num(r.goalDiff, cell, w: cricket ? 44 : 34),
                    num(
                      '${r.points}',
                      cell.copyWith(fontWeight: FontWeight.w800),
                      w: 34,
                    ),
                  ],
                ),
              ),
            );
          }),
          if (legend.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
              child: Wrap(
                spacing: 14,
                runSpacing: 6,
                children: legend.entries.map((e) {
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _parseColor(e.value),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        e.key,
                        style: TextStyle(fontSize: 11, color: p.textMuted),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  static Color? _parseColor(String? hex) {
    if (hex == null) return null;
    final h = hex.replaceAll('#', '');
    if (h.length != 6) return null;
    final v = int.tryParse(h, radix: 16);
    return v == null ? null : Color(0xFF000000 | v);
  }
}
