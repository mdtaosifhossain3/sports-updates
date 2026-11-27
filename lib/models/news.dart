enum NewsTopic { football, cricket, general }

class NewsArticle {
  final String id;
  final String title;
  final String link;
  final String? summary;
  final String? imageUrl;
  final DateTime? published;
  final String source;
  final String? author;
  final NewsTopic topic;

  const NewsArticle({
    required this.id,
    required this.title,
    required this.link,
    required this.source,
    required this.topic,
    this.summary,
    this.imageUrl,
    this.published,
    this.author,
  });

  static final _transferWords = RegExp(
    r'\b(transfer|signs?|signing|signed|loan|bid|deal|move|target|swoop|contract|fee|joins?|agree[sd]?|release clause)\b',
    caseSensitive: false,
  );

  bool get isTransfer => _transferWords.hasMatch('$title ${summary ?? ''}');

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'link': link,
    'summary': summary,
    'imageUrl': imageUrl,
    'published': published?.toIso8601String(),
    'source': source,
    'author': author,
    'topic': topic.name,
  };

  factory NewsArticle.fromJson(Map<String, dynamic> j) => NewsArticle(
    id: j['id'] as String,
    title: j['title'] as String,
    link: j['link'] as String,
    summary: j['summary'] as String?,
    imageUrl: j['imageUrl'] as String?,
    published: j['published'] == null
        ? null
        : DateTime.tryParse(j['published'] as String),
    source: j['source'] as String? ?? '',
    author: j['author'] as String?,
    topic: NewsTopic.values.firstWhere(
      (t) => t.name == j['topic'],
      orElse: () => NewsTopic.general,
    ),
  );
}
