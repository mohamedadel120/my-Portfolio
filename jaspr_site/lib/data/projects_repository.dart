import 'experience_repository.dart';
import 'firestore_rest.dart';

const _firestore = FirestoreRest('my-website-bf9e6');

class ProjectItem {
  /// The document's own id, only set by the admin (its key is `_id`).
  final String? id;
  final String title;
  final String description;
  final List<String> tech;
  final int color;
  final String downloads;
  final String? imageUrl;
  final String? logoUrl;
  final List<String>? galleryImages;
  final String? androidStoreUrl;
  final String? iosStoreUrl;
  final String? videoUrl;

  /// Store rating (0-5) supplied by the owner in Firestore (`rating`). Null
  /// until real data exists; nothing may display or derive a rating from
  /// anything else.
  final double? rating;

  /// Optional case-study copy written by the owner in Firestore. Never
  /// generated: when a field is absent the UI simply omits it.
  final String? role;
  final String? problem;
  final String? outcome;

  /// Owner-controlled emphasis (Firestore `featured` and `highlight`): a
  /// featured project is listed first and carries a "Featured" label; the
  /// highlight is one short headline claim shown before the description.
  final bool featured;
  final String? highlight;

  /// Owner-chosen URL name of the case study page (Firestore `slug`). When
  /// absent the site makes one from the title (see data/project_slug.dart).
  final String? slug;

  /// Position set by dragging in the admin dashboard (Firestore `sortOrder`);
  /// 0 when never set.
  final int sortOrder;

  /// How the project is shown (Firestore `showcase`, edited in the
  /// dashboard): the chosen screens with their inspector labels, or store
  /// artwork, or the screen recording. Empty when not set up yet.
  final Showcase showcase;

  /// The app's listings as the stores show them (Firestore `storeListings`):
  /// title, developer and icon per store, for the store previews.
  final List<StoreListing> storeListings;

  /// The case-study copy, cut-outs and colours the admin saves (Firestore
  /// `story`), read by design M. Null until the project is saved there.
  final Map<String, dynamic>? story;

  const ProjectItem({
    this.id,
    this.story,
    required this.title,
    required this.description,
    required this.tech,
    required this.color,
    required this.downloads,
    this.imageUrl,
    this.logoUrl,
    this.galleryImages,
    this.androidStoreUrl,
    this.iosStoreUrl,
    this.videoUrl,
    this.rating,
    this.role,
    this.problem,
    this.outcome,
    this.featured = false,
    this.highlight,
    this.slug,
    this.sortOrder = 0,
    this.showcase = const Showcase(),
    this.storeListings = const [],
  });

  bool get hasAndroid => _isUsable(androidStoreUrl);
  bool get hasIos => _isUsable(iosStoreUrl);

  /// Live on at least one store.
  bool get isLive => hasAndroid || hasIos;

  factory ProjectItem.fromJson(Map<String, dynamic> json) {
    return ProjectItem(
      id: _string(json['_id']),
      story: json['story'] is Map ? Map<String, dynamic>.from(json['story'] as Map) : null,
      title: _string(json['title']) ?? '',
      description: _string(json['description']) ?? '',
      tech: _stringList(json['tech']) ?? const [],
      color: parseColor(json['color']),
      downloads: _string(json['downloads']) ?? '',
      imageUrl: _string(json['imageUrl']),
      logoUrl: _string(json['logoUrl']),
      galleryImages: _stringList(json['galleryImages']),
      androidStoreUrl: _string(json['androidStoreUrl']),
      iosStoreUrl: _string(json['iosStoreUrl']),
      videoUrl: _string(json['videoUrl']),
      rating: parseRating(json['rating']),
      role: _nonBlank(json['role']),
      problem: _nonBlank(json['problem']),
      outcome: _nonBlank(json['outcome']),
      featured: parseFlag(json['featured']),
      highlight: _nonBlank(json['highlight']),
      slug: _nonBlank(json['slug']),
      sortOrder: json['sortOrder'] is num ? (json['sortOrder'] as num).toInt() : 0,
      showcase: Showcase.fromJson(json['showcase']),
      storeListings: [
        if (json['storeListings'] case final List list)
          for (final raw in list)
            if (StoreListing.fromJson(raw) case final listing?) listing,
      ],
    );
  }

  /// The listing for a store ('play' or 'ios'), if the owner added one.
  StoreListing? listing(String store) {
    for (final l in storeListings) {
      if (l.store == store) return l;
    }
    return null;
  }
}

/// How a project is shown on its stage.
enum ShowcaseMode {
  /// Real app screens in a phone, with inspector labels.
  screens,

  /// Store artwork only: shown in a plain frame, with no device claims.
  art,

  /// The screen recording (`videoUrl`) playing in the phone.
  video,
}

class Showcase {
  final ShowcaseMode? mode;
  final List<ShowcaseScreen> screens;

  const Showcase({this.mode, this.screens = const []});

  /// Unknown or missing data gives an empty showcase rather than an error.
  factory Showcase.fromJson(Object? raw) {
    if (raw is! Map) return const Showcase();
    final mode = switch (raw['mode']) {
      'screens' => ShowcaseMode.screens,
      'art' => ShowcaseMode.art,
      'video' => ShowcaseMode.video,
      _ => null,
    };
    return Showcase(
      mode: mode,
      screens: [
        if (raw['screens'] case final List list)
          for (final s in list)
            if (ShowcaseScreen.fromJson(s) case final screen?) screen,
      ],
    );
  }
}

class ShowcaseScreen {
  final String url;
  final String caption;
  final List<ScreenNote> notes;

  /// What the screen shows, for the case study's walkthrough. Null when it
  /// was never written; empty when the owner cleared it.
  final String? text;

  const ShowcaseScreen({required this.url, required this.caption, this.notes = const [], this.text});

  static ShowcaseScreen? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final url = _nonBlank(raw['url']);
    if (url == null) return null;
    return ShowcaseScreen(
      url: url,
      caption: _nonBlank(raw['caption']) ?? 'Screen',
      text: _string(raw['text'])?.trim(),
      notes: [
        if (raw['notes'] case final List list)
          for (final n in list)
            if (ScreenNote.fromJson(n) case final note?) note,
      ],
    );
  }
}

/// One inspector label: the widget name and where it sits, as a share of
/// the screen's height (0-100).
class ScreenNote {
  final String label;
  final int y;

  const ScreenNote({required this.label, required this.y});

  static ScreenNote? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final label = _nonBlank(raw['label']);
    final y = raw['y'];
    if (label == null || y is! num) return null;
    return ScreenNote(label: label, y: y.toInt().clamp(0, 100));
  }
}

class StoreListing {
  /// 'play' or 'ios'.
  final String store;
  final String title;
  final String developer;
  final String? iconUrl;

  const StoreListing({required this.store, required this.title, required this.developer, this.iconUrl});

  static StoreListing? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final store = raw['store'];
    final title = _nonBlank(raw['title']);
    if ((store != 'play' && store != 'ios') || title == null) return null;
    return StoreListing(store: store as String, title: title, developer: _nonBlank(raw['developer']) ?? '', iconUrl: _nonBlank(raw['iconUrl']));
  }
}

bool _isUsable(String? url) => url != null && url.trim().isNotEmpty;

String? _string(Object? value) => value is String ? value : null;

String? _nonBlank(Object? value) {
  final text = _string(value)?.trim();
  return text == null || text.isEmpty ? null : text;
}

List<String>? _stringList(Object? value) =>
    value is List ? value.whereType<String>().toList() : null;

/// Accepts the formats seen in Firestore: an int, `"0xFF00D9FF"`, or a plain
/// decimal string. Anything else falls back to opaque black.
int parseColor(Object? raw) {
  const fallback = 0xFF000000;
  if (raw is int) return raw;
  if (raw is String) {
    final text = raw.trim();
    if (text.startsWith('0x') || text.startsWith('0X')) {
      return int.tryParse(text.substring(2), radix: 16) ?? fallback;
    }
    return int.tryParse(text) ?? fallback;
  }
  return fallback;
}

/// A rating is only valid between 0 (exclusive) and 5 (inclusive). Anything
/// else (missing, zero, out of range, wrong type) is treated as "no rating".
double? parseRating(Object? raw) {
  final value = switch (raw) {
    num n => n.toDouble(),
    String s => double.tryParse(s.trim()),
    _ => null,
  };
  if (value == null || value.isNaN || value <= 0 || value > 5) return null;
  return value;
}

/// Accepts a real boolean or the strings "true" / "false" (any case).
bool parseFlag(Object? raw) => switch (raw) {
  bool b => b,
  String s => s.trim().toLowerCase() == 'true',
  _ => false,
};

/// Featured projects first, everything else keeping its Firestore order
/// (the sort is stable, so featured projects also keep their relative order).
List<ProjectItem> featuredFirst(List<ProjectItem> projects) => [
  ...projects.where((p) => p.featured),
  ...projects.where((p) => !p.featured),
];

/// The dashboard's order (`sortOrder`), then featured projects first. Both
/// steps are stable, so projects with the same `sortOrder` (all of them,
/// until the owner reorders) keep their Firestore order.
List<ProjectItem> parseProjects(List<Map<String, dynamic>> docs) {
  final indexed = docs.map(ProjectItem.fromJson).indexed.toList()
    ..sort((a, b) {
      final byOrder = a.$2.sortOrder.compareTo(b.$2.sortOrder);
      return byOrder != 0 ? byOrder : a.$1.compareTo(b.$1);
    });
  return featuredFirst([for (final (_, p) in indexed) p]);
}

/// Projects the owner has not published yet (Firestore `draft`) stay off the
/// site.
List<Map<String, dynamic>> published(List<Map<String, dynamic>> docs) => [for (final d in docs) if (!parseFlag(d['draft'])) d];

Future<List<ProjectItem>> fetchProjects() async {
  final docs = await _firestore.getCollection('projects');
  return parseProjects(published(docs));
}

/// Facts the proof strip may show. Every field is derived from data the owner
/// controls; a field that cannot be derived is null/empty and is not shown.
class ProofSummary {
  final int totalProjects;
  final int liveApps;
  final bool android;
  final bool ios;
  final int? buildingSinceYear;
  final double? averageRating;
  final int ratedApps;

  const ProofSummary({
    required this.totalProjects,
    required this.liveApps,
    required this.android,
    required this.ios,
    required this.buildingSinceYear,
    required this.averageRating,
    required this.ratedApps,
  });

  List<String> get platforms => [if (android) 'Android', if (ios) 'iOS'];
}

ProofSummary computeProofSummary(
  List<ProjectItem> projects,
  List<ExperienceItem> experiences,
) {
  final rated = [for (final p in projects) if (p.rating != null) p.rating!];
  return ProofSummary(
    totalProjects: projects.length,
    liveApps: projects.where((p) => p.isLive).length,
    android: projects.any((p) => p.hasAndroid),
    ios: projects.any((p) => p.hasIos),
    buildingSinceYear: earliestStartYear(experiences),
    averageRating:
        rated.isEmpty ? null : rated.reduce((a, b) => a + b) / rated.length,
    ratedApps: rated.length,
  );
}
