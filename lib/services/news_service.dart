import 'package:xml/xml.dart';

import '../core/api_client.dart';
import '../core/json.dart';
import '../models/news.dart';

class RssFeed {
  final String url;
  final String source;
  final NewsTopic topic;
  const RssFeed(this.url, this.source, this.topic);
}

class ArticleBody {
  final String? image;
  final List<String> paragraphs;
  const ArticleBody(this.image, this.paragraphs);
}

/// Pulls sports headlines from public RSS feeds and parses them.
class NewsService {
  NewsService(this._api);
  final ApiClient _api;

  static const footballFeeds = [
    RssFeed(
      'https://feeds.bbci.co.uk/sport/football/rss.xml',
      'BBC Sport',
      NewsTopic.football,
    ),
    RssFeed(
      'https://www.skysports.com/rss/11095',
      'Sky Sports',
      NewsTopic.football,
    ),
    RssFeed(
      'https://www.theguardian.com/football/rss',
      'The Guardian',
      NewsTopic.football,
    ),
    RssFeed(
      'https://www.espn.com/espn/rss/soccer/news',
      'ESPN FC',
      NewsTopic.football,
    ),
  ];

  static const cricketFeeds = [
    RssFeed(
      'https://feeds.bbci.co.uk/sport/cricket/rss.xml',
      'BBC Sport',
      NewsTopic.cricket,
    ),
    RssFeed(
      'https://www.skysports.com/rss/12341',
      'Sky Sports',
      NewsTopic.cricket,
    ),
    RssFeed(
      'https://www.theguardian.com/sport/cricket/rss',
      'The Guardian',
      NewsTopic.cricket,
    ),
  ];

  Future<List<NewsArticle>> fetch(
    List<RssFeed> feeds, {
    bool force = false,
  }) async {
    final results = await Future.wait(
      feeds.map((f) => _fetchFeed(f, force).catchError((_) => <NewsArticle>[])),
    );
    final all = results.expand((x) => x).toList();
    if (all.isEmpty) {
      throw const ApiException('Could not load news right now');
    }
    return _dedupeAndSort(all);
  }

  Future<List<NewsArticle>> _fetchFeed(RssFeed feed, bool force) async {
    final body = await _api.getText(
      feed.url,
      ttl: const Duration(minutes: 5),
      force: force,
    );
    final doc = XmlDocument.parse(body);
    return doc
        .findAllElements('item')
        .map((item) => _parseItem(item, feed))
        .whereType<NewsArticle>()
        .toList();
  }

  NewsArticle? _parseItem(XmlElement item, RssFeed feed) {
    final title = _decode(_child(item, 'title'));
    final link = _child(item, 'link') ?? _child(item, 'guid');
    if (title == null || title.isEmpty || link == null) return null;

    // Skip Sky "LIVE!" blog shells and video-only entries without text.
    final description = _decode(_strip(_child(item, 'description')));

    return NewsArticle(
      id: link.split('?').first,
      title: title,
      link: link.trim(),
      summary: (description == null || description.isEmpty)
          ? null
          : description,
      imageUrl: _image(item),
      published: parseRfc822(_child(item, 'pubDate')),
      source: feed.source,
      author: _decode(_child(item, 'dc:creator')),
      topic: feed.topic,
    );
  }

  String? _child(XmlElement e, String name) {
    final el = e.findElements(name).firstOrNull;
    final t = el?.innerText.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  String? _image(XmlElement item) {
    // Prefer the widest <media:content>.
    String? best;
    var bestW = -1;
    for (final m in item.findElements('media:content')) {
      final url = m.getAttribute('url');
      if (url == null) continue;
      final w = int.tryParse(m.getAttribute('width') ?? '') ?? 0;
      if (w > bestW) {
        bestW = w;
        best = url;
      }
    }
    best ??= item
        .findElements('media:thumbnail')
        .firstOrNull
        ?.getAttribute('url');
    best ??= item.findElements('enclosure').firstOrNull?.getAttribute('url');
    if (best == null) return null;
    // BBC serves 240px thumbnails; ask for a sharper rendition.
    return best.replaceFirst(
      RegExp(r'ichef\.bbci\.co\.uk/ace/standard/\d+/'),
      'ichef.bbci.co.uk/ace/standard/976/',
    );
  }

  List<NewsArticle> _dedupeAndSort(List<NewsArticle> items) {
    final seen = <String>{};
    final out = <NewsArticle>[];
    for (final a in items) {
      final key = a.title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
      if (seen.add(key)) out.add(a);
    }
    out.sort((a, b) {
      final da = a.published ?? DateTime(2000);
      final db = b.published ?? DateTime(2000);
      return db.compareTo(da);
    });
    return out;
  }

  // ─── In-app reader ────────────────────────────────────────────────────────

  /// Best-effort extraction of the article's paragraphs and lead image.
  Future<ArticleBody> fetchArticle(String url) async {
    final html = await _api.getText(url, ttl: const Duration(minutes: 30));
    final og = RegExp(
      r'''<meta[^>]+property=["']og:image["'][^>]+content=["']([^"']+)''',
    ).firstMatch(html)?.group(1);

    var scope = html;
    final articleMatch = RegExp(r'<article[\s\S]*?</article>')
        .allMatches(html)
        .fold<String>('', (best, m) {
          final s = m.group(0)!;
          return s.length > best.length ? s : best;
        });
    if (articleMatch.length > 2000) scope = articleMatch;

    final paragraphs = <String>[];
    for (final m in RegExp(r'<p\b[^>]*>([\s\S]*?)</p>').allMatches(scope)) {
      final text = _decode(_strip(m.group(1)))?.trim() ?? '';
      if (text.length < 40 || text.length > 1500) continue;
      final spaces = ' '.allMatches(text).length;
      if (spaces / text.length < 0.08) continue; // collapsed nav junk
      final lower = text.toLowerCase();
      if (lower.contains('skip to content') ||
          lower.contains('cookie') ||
          lower.contains('sign up to') ||
          lower.contains('newsletter') ||
          lower.startsWith('image source') ||
          lower.startsWith('image caption') ||
          lower.contains('download the') ||
          lower.contains('currently unavailable') ||
          lower.contains('please try again later')) {
        continue;
      }
      if (paragraphs.isNotEmpty && paragraphs.last == text) continue;
      paragraphs.add(text);
      if (paragraphs.length >= 40) break;
    }
    return ArticleBody(og == null ? null : _decode(og), paragraphs);
  }

  // ─── Text helpers ─────────────────────────────────────────────────────────

  static String? _strip(String? raw) =>
      raw?.replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(RegExp(r'\s+'), ' ');

  static String? _decode(String? s) {
    if (s == null) return null;
    return s
        .replaceAllMapped(
          RegExp(r'&#x([0-9a-fA-F]+);'),
          (m) => String.fromCharCode(int.parse(m.group(1)!, radix: 16)),
        )
        .replaceAllMapped(
          RegExp(r'&#(\d+);'),
          (m) => String.fromCharCode(int.parse(m.group(1)!)),
        )
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll('&rsquo;', '’')
        .replaceAll('&lsquo;', '‘')
        .replaceAll('&ldquo;', '“')
        .replaceAll('&rdquo;', '”')
        .replaceAll('&ndash;', '–')
        .replaceAll('&mdash;', '—')
        .replaceAll('&hellip;', '…')
        .trim();
  }
}

const _months = {
  'jan': 1,
  'feb': 2,
  'mar': 3,
  'apr': 4,
  'may': 5,
  'jun': 6,
  'jul': 7,
  'aug': 8,
  'sep': 9,
  'oct': 10,
  'nov': 11,
  'dec': 12,
};

const _zones = {
  'GMT': 0,
  'UT': 0,
  'UTC': 0,
  'Z': 0,
  'EST': -5,
  'EDT': -4,
  'CST': -6,
  'CDT': -5,
  'MST': -7,
  'MDT': -6,
  'PST': -8,
  'PDT': -7,
  'BST': 1,
  'CET': 1,
  'CEST': 2,
  'IST': 5,
};

/// Parses RFC-822 dates such as `Tue, 24 Nov 2026 05:39:36 EST`.
DateTime? parseRfc822(String? raw) {
  if (raw == null) return null;
  final m = RegExp(
    r'(\d{1,2})\s+([A-Za-z]{3})[a-z]*\s+(\d{2,4})\s+(\d{1,2}):(\d{2})(?::(\d{2}))?\s*([A-Za-z]+|[+-]\d{4})?',
  ).firstMatch(raw);
  if (m == null) return parseDate(raw);
  final month = _months[m.group(2)!.toLowerCase()];
  if (month == null) return null;
  var year = int.parse(m.group(3)!);
  if (year < 100) year += 2000;
  final utc = DateTime.utc(
    year,
    month,
    int.parse(m.group(1)!),
    int.parse(m.group(4)!),
    int.parse(m.group(5)!),
    int.tryParse(m.group(6) ?? '0') ?? 0,
  );
  final zone = m.group(7) ?? 'GMT';
  Duration offset;
  if (zone.startsWith('+') || zone.startsWith('-')) {
    final sign = zone.startsWith('-') ? -1 : 1;
    final h = int.parse(zone.substring(1, 3));
    final mm = int.parse(zone.substring(3, 5));
    offset = Duration(minutes: sign * (h * 60 + mm));
  } else {
    offset = Duration(hours: _zones[zone.toUpperCase()] ?? 0);
  }
  return utc.subtract(offset).toLocal();
}
