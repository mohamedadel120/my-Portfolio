import '../d/d_project.dart' show DProject, DStore, appleGlyph, esc, playGlyph;
import '../data/contact_repository.dart';
import '../data/experience_repository.dart';
import '../data/projects_repository.dart' show ShowcaseMode;
import '../data/profile_repository.dart';
import '../sections/about_brief_section.dart' show groupSkills;
import 'm_stories.dart';

// Design M ("cut and paste"): the paper-collage design in the owner's mint
// identity. Same approach as design D: markup as HTML strings, every value
// from Firestore through esc(), styled by web/m/m.css and driven by web/m/m.js.

const _img = '/m/img';

/// Projects with a scene made for them on the home page, in this order. Other
/// projects marked as featured follow them in the general scene.
const mFeatured = ['gomla', 'stock', 'to-let'];

/// Screens the site carries as optimised local copies (web/m/shots), so the
/// pages do not wait on the image host. Anything else keeps its own address.
const _local = {
  'gomla-1', 'gomla-2', 'gomla-3', 'gomla-4', //
  'stock-home', 'stock-list', 'stock-3', 'stock-drawer', 'stock-orders', 'stock-login',
  'albatal', 'albatal-2', 'albatal-3', 'albatal-4',
  'palleta-1', 'palleta-2', 'palleta-3', 'palleta-4',
  'to-let-1', 'to-let-2', 'to-let-3', 'to-let-4', 'to-let-5', 'to-let-6',
  'ureva-1', 'ureva-2', 'ureva-3', 'ureva-4', 'ureva-5',
  'adruse-1', 'adruse-2', 'adruse-3', 'adruse-4', 'adruse-5', 'adruse-6',
  'd645bc907262', '466203b4b2e5', '1b0224edfd70', 'd656e8e90df6', '982866ec1f72', 'eebb61b312bf', 'bb03c0d79179', 'f9c93f69ef17',
  '9eb20c4b9ccf', 'ef5af769b329', '1335fa67efad', '6d536e702696', 'ce9b8309f161', 'dd8ccb2d269c', '35a6a461180f', 'f931d40a876d',
  'icon-gomla-play', 'icon-gomla-ios', 'icon-stock-play', 'icon-stock-ios', 'icon-albatal-play', 'icon-palleta-play', 'icon-palleta-ios',
  'icon-to-let-play', 'icon-to-let-ios', 'icon-drugza-tagpharma-play', //
};

String localImage(String url) {
  final file = url.split('?').first.split('/').last;
  final dot = file.lastIndexOf('.');
  final base = dot > 0 ? file.substring(0, dot) : file;
  return _local.contains(base) ? '/m/shots/$base.webp' : url;
}

/// A screen as this design shows it.
class MShot {
  final String src;
  final String name;
  final String text;

  /// Store artwork rather than a screen: shown whole, never as "a screen".
  final bool art;
  const MShot(this.src, this.name, this.text, {this.art = false});

  /// The walkthrough's heading and line. Captions open with a short label
  /// ("Service fee. The contract closes…"), which reads better as the heading.
  (String, String) get step {
    if (text.isEmpty) return (name, art ? 'Artwork from the app’s store page.' : '');
    if (art) {
      final what = text.replaceFirst('Store artwork: ', '').split(',').first.replaceAll('.', '');
      return ('${what[0].toUpperCase()}${what.substring(1)}', 'Artwork from the app’s store page.');
    }
    final dot = text.indexOf('. ');
    return dot > 0 && dot < 24 ? (text.substring(0, dot), text.substring(dot + 2)) : (name, text);
  }
}

/// A project with its story and its screens.
class MProject {
  final DProject p;
  final MStory? story;
  const MProject(this.p, this.story);

  factory MProject.of(DProject p) => MProject(p, p.item.story == null ? mStories[p.slug] : MStory.fromJson(p.item.story!));

  String get slug => p.slug;
  String get name => p.name;
  /// The theme classes and, for a project with its own colours, their values.
  /// 'deep' marks a dark ground, so the header above it turns light.
  String get theme {
    final known = mStories.containsKey(slug);
    final bg = story?.colors['bg'];
    final deep = bg != null && _dark(bg);
    return '${known ? 't-$slug' : 't-plain'}${story != null && !known ? ' t-own' : ''}${deep ? ' deep' : ''}';
  }
  String get colors => (story?.colors ?? const {}).isEmpty ? '' : ' style="${story!.colors.entries.map((e) => '--${e.key}:${e.value}').join(';')}"';
  String? get object => story?.objects.firstOrNull;
  bool get featured => story != null && (mFeatured.contains(slug) || p.item.featured);
  String get line => story?.line ?? _first(p.overview);
  /// The overview, without the line when it only repeats it.
  String get overview {
    final text = tidyText(story?.overview ?? p.overview);
    return text.startsWith(line) && text.length > line.length ? text.substring(line.length).trim() : text;
  }
  List<String> get stack => [for (final t in p.stack) tidyTag(t)];
  String? get role => p.item.role == null ? story?.role : tidyText(p.item.role!);
  String? get problem => p.item.problem == null ? story?.problem : tidyText(p.item.problem!);
  String? get outcome => p.item.outcome == null ? story?.outcome : tidyText(p.item.outcome!);

  List<MShot> get shots {
    // Captions written in the admin win over the ones in the story file.
    final written = mStories[slug]?.screens ?? const <String>[];
    String text(int i, [String? own]) => own ?? (i < written.length ? written[i] : '');
    final art = p.item.story != null && p.item.showcase.mode == ShowcaseMode.art;
    if (slug == 'gomla') {
      return [
        MShot('/m/shots/gomla-scan.webp', 'Skin scan', text(0)),
        for (final (i, s) in p.screens.indexed) MShot(localImage(s.url), s.caption, text(i + 1, s.text), art: true),
      ];
    }
    if (slug == 'drugza-tagpharma' && p.screens.isEmpty) {
      const names = ['Home', 'Categories', 'Cart', 'Order', 'Order history'];
      return [for (final (i, n) in names.indexed) MShot('/m/shots/drugza-${i + 1}.webp', n, text(i))];
    }
    return [for (final (i, s) in p.screens.indexed) MShot(localImage(s.url), s.caption, text(i, s.text), art: art)];
  }

  /// '10,000+ downloads', the owner's status words, or null.
  String? get proof {
    final n = p.downloads;
    if (n != null) return '${_num(n)}+ downloads';
    return p.status;
  }
}

bool _dark(String hex) {
  final n = int.parse(hex.substring(1), radix: 16);
  return (n >> 16) * .299 + (n >> 8 & 255) * .587 + (n & 255) * .114 < 140;
}

String _first(String text) => text.split(RegExp(r'(?<=\.)\s')).first;
String _num(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
String _ar(String text, [String cls = '']) => '<span class="ar $cls" lang="ar" dir="rtl">${esc(text)}</span>';

// ----------------------------------------------------------------- pieces

String _wordmark(String tone, {String cls = ''}) => '<img class="$cls" src="$_img/Logo-$tone-trace.svg" alt="Mohamed Adel, محمد عادل" width="254" height="78">';

String _torn(String cls) => '<span class="torn $cls" aria-hidden="true"></span>';

/// Swipeable phone: a native scroll-snap track, so touch, trackpad, keyboard
/// and mouse drag all work, with arrows and a caption beside it.
String _deck(MProject m, {bool eager = false, bool shared = true}) {
  final shots = [for (final s in m.shots) if (!s.art) s];
  final list = shots.length > 1 ? shots : m.shots;
  final load = eager ? ' fetchpriority="high"' : ' loading="lazy"';
  return '''<div class="deck" data-deck role="group" aria-roledescription="carousel" aria-label="${esc(m.name)} screens">
  <div class="phone"${shared ? ' style="view-transition-name:p-${m.slug}"' : ''}><div class="track" tabindex="0">${[
    for (final (i, s) in list.indexed) '<div class="slide${s.art ? ' art' : ''}"><img src="${esc(s.src)}" alt="${esc('${m.name}: ${s.name}')}" draggable="false" decoding="async"${i == 0 ? load : ' loading="lazy"'}></div>',
  ].join()}</div></div>
  ${list.length < 2 ? '' : '''<div class="deck-bar"><button type="button" class="round" data-dir="-1" aria-label="Previous screen">←</button><p class="deck-cap" aria-live="polite"><b>${esc(list.first.name)}</b><span>1 / ${list.length}</span></p><button type="button" class="round" data-dir="1" aria-label="Next screen">→</button></div>'''}
  <script type="application/json">[${[for (final s in list) '"${esc(s.name)}"'].join(',')}]</script>
</div>''';
}

String _object(String file, {String cls = '', String? name, bool eager = false}) =>
    '<img class="obj $cls" src="${esc(file.contains('/') ? file : '$_img/$file.webp')}" alt=""${eager ? '' : ' loading="lazy"'} decoding="async" draggable="false"${name == null ? '' : ' style="view-transition-name:$name"'}>';

String _store(DStore s, String app) =>
    '<a class="store" href="${esc(s.url)}" target="_blank" rel="noopener noreferrer" aria-label="${esc(app)} on ${s.label}">${s.store == 'play' ? playGlyph : appleGlyph}<span>${s.label}</span></a>';

String _stores(MProject m) => m.p.stores.isEmpty ? '' : '<div class="stores">${m.p.stores.map((s) => _store(s, m.name)).join()}</div>';

String _tags(List<String> tags) => tags.isEmpty ? '' : '<ul class="tags" aria-label="Built with">${tags.map((t) => '<li>${esc(t)}</li>').join()}</ul>';

// ------------------------------------------------------------------ shell

String mHeader({required String cvUrl, String? current}) {
  String link(String href, String text, String key) => '<a href="$href"${current == key ? ' aria-current="page"' : ''}>$text</a>';
  final links = [
    link('/#work', 'Work', 'projects'),
    link('/#experience', 'Experience', 'experience'),
    link('/#about', 'About', 'about'),
    link('/#contact', 'Contact', 'contact'),
  ].join();
  final cv = cvUrl.trim().isEmpty ? '' : '<a class="cv" href="${esc(cvUrl)}" target="_blank" rel="noopener noreferrer">Download CV</a>';
  return '''<a class="skip" href="#main">Skip to content</a>
<header class="top" data-top>
  <a class="brand" href="/#top">${_wordmark('Petrol')}</a>
  <nav class="links" aria-label="Main">$links$cv</nav>
  <button class="burger" type="button" aria-expanded="false" aria-controls="menu"><span class="burger-t">Menu</span></button>
</header>
<div class="menu" id="menu" hidden><nav aria-label="Menu">$links$cv</nav><img src="$_img/Icon-Mint-trace.svg" alt="" width="120" height="100"></div>''';
}

String mFooter(ContactData c) {
  final socials = [
    for (final s in c.socialLinks)
      if (s.url.startsWith('http')) '<a href="${esc(s.url)}" target="_blank" rel="noopener noreferrer">${esc(s.name)}</a>',
  ].join();
  return '''<footer class="foot">${_torn('t1')}
  ${_wordmark('Mint', cls: 'foot-logo')}
  <div class="foot-row"><p>© 2026 Mohamed Adel. Built with Dart and Jaspr.</p><nav aria-label="Elsewhere">$socials<a href="mailto:${esc(c.email)}">Email</a></nav></div>
</footer>''';
}

// ------------------------------------------------------------------- hero

String mHero(String location) => '''<section class="hero" id="top">
  <span class="dots" aria-hidden="true"></span>
  <div class="hero-copy">
    <h1><span class="strip s1"><span>Flutter apps</span></span> <span class="strip s2"><span>people actually</span></span> <span class="strip s3"><span>download.</span></span></h1>
    <p class="hero-sub">I’m Mohamed Adel, a Flutter developer in ${esc(location)}. I take Android and iOS apps from the first screen to the store listing.</p>
    <div class="acts"><a class="btn dark" href="#work">See the work</a><a class="btn" href="#contact">Get in touch</a></div>
  </div>
  <div class="collage" data-collage>
    <span class="scrap sc-a" aria-hidden="true"></span>
    <span class="scrap sc-b" aria-hidden="true"></span>
    <div class="piece pc-1" data-depth="-.10"><div class="grab"><img src="/m/shots/stock-home.webp" alt="Stock, home screen" width="600" height="1147" draggable="false"></div></div>
    <div class="piece pc-2" data-depth="-.16"><div class="grab"><img src="/m/shots/to-let-2.webp" alt="to-let, listing details" width="375" height="863" draggable="false"></div></div>
    <div class="piece pc-3" data-depth="-.05"><div class="grab"><img src="/m/shots/gomla-scan.webp" alt="Gomla, skin scan" width="600" height="1374" draggable="false"></div></div>
    <div class="piece pc-me" data-depth=".04"><img src="$_img/mohamed.webp" alt="Mohamed Adel" width="640" height="591" fetchpriority="high" draggable="false"></div>
    <div class="piece pc-code" data-depth="-.2"><div class="grab"><span class="code-card" aria-hidden="true">&lt;/&gt;</span></div></div>
    <div class="piece pc-ar" data-depth="-.02"><div class="grab">${_ar('أنا محمد عادل', 'name-ar')}</div></div>
  </div>
</section>''';

// ------------------------------------------------------------- highlights

String mHighlights(List<MProject> projects, List<ExperienceItem> jobs) {
  final live = [for (final m in projects) if (m.p.stores.isNotEmpty) m];
  final top = [for (final m in projects) if ((m.p.downloads ?? 0) >= 10000) m];
  final since = earliestStartYear(jobs);
  final icons = [
    for (final m in live)
      if (m.p.stores.map((s) => s.listing?.iconUrl).whereType<String>().firstOrNull case final icon?)
        '<li><a href="/projects/${m.slug}"><img src="${esc(localImage(icon))}" alt="" width="72" height="72" loading="lazy"><span>${esc(m.name)}</span></a></li>'
      else
        '<li><a href="/projects/${m.slug}"><span class="ico-t" lang="ar">${esc(m.story?.arabic ?? m.name)}</span><span>${esc(m.name)}</span></a></li>',
  ].join();
  return '''<section class="nums" aria-labelledby="nums-h">${_torn('t1')}
  <h2 id="nums-h">Numbers you can check in the stores</h2>
  <div class="nums-grid">
    ${top.isEmpty ? '' : '<div class="num n1 rv"><p class="fig">${_num(top.first.p.downloads!)}+</p><p>downloads ${top.length > 1 ? 'each on ${top.map((m) => esc(m.name)).join(' and ')}' : 'on ${esc(top.first.name)}'}</p></div>'}
    <div class="num n2 rv"><p class="fig">${live.length}</p><p>apps in this portfolio are live today</p></div>
    ${since == null ? '' : '<div class="num n3 rv"><p class="fig">$since</p><p>the year my work as a Flutter developer began</p></div>'}
  </div>
  <ul class="icons rv" aria-label="Live apps">$icons</ul>
</section>''';
}

// ----------------------------------------------------------------- scenes

String _sceneCopy(MProject m) => '''<div class="scene-copy">
    <h3 class="rv">${esc(m.name)}</h3>
    <p class="scene-line rv">${esc(m.line)}</p>
    <p class="rv">${esc(m.problem ?? m.overview)}</p>
    ${m.story!.did.isEmpty ? '' : '<div class="mine rv"><h4>What I did</h4><ul>${m.story!.did.take(3).map((d) => '<li>${esc(d)}</li>').join()}</ul></div>'}
    ${m.proof == null ? '' : '<p class="proof rv">${esc(m.proof!)}</p>'}
    <div class="scene-acts rv"><a class="btn big" href="/projects/${m.slug}">Open the ${esc(m.name)} case study</a>${_stores(m)}</div>
  </div>''';

String _scene(MProject m) {
  final stage = switch (m.slug) {
    'gomla' =>
      '''<div class="stage" data-plx-root>
    <div class="scan-face" data-scan>${_object('o-gomla', name: 'o-gomla')}<span class="brackets" aria-hidden="true"></span><span class="beam" aria-hidden="true"></span></div>
    ${_deck(m)}
  </div>''',
    'stock' =>
      '''<div class="stage" data-plx-root>
    ${_ar('ستوك', 'giant')}
    <div class="shelf" aria-hidden="true">${_object('o-stock-can', cls: 'g1', name: 'o-stock')}${_object('o-stock-pepper', cls: 'g2')}${_object('o-stock-jar', cls: 'g3')}<span class="plank"></span></div>
    ${_deck(m)}
  </div>''',
    'to-let' =>
      '''<div class="stage" data-plx-root>
    ${_ar(m.story!.arabic ?? m.name, 'giant')}
    <div class="drive">${m.object == null ? '' : _object(m.object!, name: 'o-${m.slug}')}</div>
    ${_deck(m)}
    <dl class="ticket" aria-label="From the contract screen"><div><dt>Term</dt><dd>Monthly</dd></div><div><dt>Starts</dt><dd>5 May 2025</dd></div><div><dt>Ends</dt><dd>8 May 2025</dd></div><div><dt>Deposit</dt><dd>0 SAR</dd></div></dl>
  </div>''',
    _ =>
      '''<div class="stage" data-plx-root>
    ${m.story!.arabic == null ? '' : _ar(m.story!.arabic!, 'giant')}
    ${m.object == null ? '' : '<div class="prop">${_object(m.object!, name: 'o-${m.slug}')}</div>'}
    ${_deck(m)}
  </div>''',
  };
  return '<article class="scene ${m.theme}"${m.colors} id="w-${m.slug}">${_torn('t1')}${_sceneCopy(m)}$stage</article>';
}

String mFeaturedWork(List<MProject> projects, {bool standalone = false}) {
  final h = standalone ? 'h1' : 'h2';
  final featured = [
    for (final slug in mFeatured)
      for (final m in projects)
        if (m.slug == slug && m.story != null) m,
    for (final m in projects)
      if (m.featured && !mFeatured.contains(m.slug)) m,
  ];
  const words = ['', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine'];
  final n = featured.length;
  final title = n > 1 && n < words.length ? '${words[n]} apps, ${words[n].toLowerCase()} different problems' : 'Featured work';
  return '''<section class="work" id="work" aria-labelledby="work-h">
  <div class="work-head">${standalone ? '' : _torn('t2')}<$h id="work-h" class="rv">$title</$h></div>
  ${featured.map(_scene).join('\n')}
</section>''';
}

String mMoreWork(List<MProject> projects) {
  final rest = [for (final m in projects) if (!m.featured) m];
  return '''<section class="more" id="more" aria-labelledby="more-h">${_torn('t2')}
  <h2 id="more-h" class="rv">More apps from the same desk</h2>
  <div class="wall">${[
    for (final (i, m) in rest.indexed)
      '''
    <a class="tile w${i % 6} ${m.theme} rv"${m.colors} href="/projects/${m.slug}">
      <span class="tile-t"><b>${esc(m.name)}</b><span>${esc(m.line)}</span>${m.proof == null ? '' : '<em>${esc(m.proof!)}</em>'}</span>
      ${m.object == null ? '' : _object(m.object!, name: 'o-${m.slug}')}
      ${m.shots.isEmpty ? '' : '<span class="tile-p"><img src="${esc(m.shots.first.src)}" alt="" loading="lazy" draggable="false"></span>'}
    </a>''',
  ].join()}
  </div>
</section>''';
}

// ------------------------------------------------------------- experience

String mExperience(List<ExperienceItem> jobs) => '''<section class="exp" id="experience" aria-labelledby="exp-h">${_torn('t1')}
  <h2 id="exp-h" class="rv">Where I’ve worked</h2>
  <ol class="jobs">${[
  for (final j in jobs)
    '''
    <li class="job"><div class="job-h rv"><h3>${esc(j.company)}</h3><p>${esc(j.role)}<br><time>${esc(j.period.replaceAll(' - ', ' – ').replaceAll('now', 'today'))}</time></p></div>
      <ul class="rv">${j.achievements.map((a) => '<li>${esc(tidyText(a))}</li>').join()}</ul></li>''',
].join()}
  </ol>
</section>''';

// ------------------------------------------------------------------ about

String mAbout(AboutData about, {bool standalone = false}) {
  final h = standalone ? 'h1' : 'h2';
  final groups = groupSkills(about.skills);
  return '''<section class="about" id="about" aria-labelledby="about-h">${standalone ? '' : _torn('t2')}
  <div class="about-copy">
    <$h id="about-h" class="rv">The developer behind the apps</$h>
    <p class="lead rv">${esc(about.professionalSummary)}</p>
    <div class="skills">${[
    for (final g in groups) '<div class="rv"><h3>${esc(g.area)}</h3><ul>${g.skills.map((s) => '<li>${esc(s)}</li>').join()}</ul></div>',
  ].join()}</div>
  </div>
  <div class="receipt" aria-hidden="true" data-plx-root><img src="$_img/hand.webp" alt="" loading="lazy" width="700" height="965" data-plx="-.06"><div class="receipt-t"><b>Always in the bag</b><span>Flutter &amp; Dart</span><span>Bloc, Cubit</span><span>Clean Architecture</span><span>Firebase, REST</span><span>CI/CD</span></div></div>
</section>''';
}

// ---------------------------------------------------------------- contact

String mContact(ContactData c, {required String formKey, bool standalone = false}) {
  final h = standalone ? 'h1' : 'h2';
  final digits = c.phone.replaceAll(RegExp(r'[^\d+]'), '');
  return '''<section class="contact" id="contact" aria-labelledby="contact-h">${standalone ? '' : _torn('t1')}
  <img class="eye" src="$_img/eye.webp" alt="" loading="lazy" width="900" height="645">
  <div class="contact-copy">
    <$h id="contact-h"><span class="strip s1"><span>Got an app</span></span> <span class="strip s3"><span>in mind?</span></span></$h>
    <p class="lead">Tell me what it should do and who it is for. I’ll reply as soon as I can.</p>
    <ul class="ways">
      <li><a href="mailto:${esc(c.email)}">${esc(c.email)}</a><button type="button" class="copy" data-copy="${esc(c.email)}">Copy</button></li>
      ${c.phone.trim().isEmpty ? '' : '<li><a href="tel:${esc(digits)}">${esc(c.phone)}</a></li>'}
      ${c.location.trim().isEmpty ? '' : '<li>${esc(c.location)}</li>'}
    </ul>
  </div>
  <form class="note" novalidate data-key="${esc(formKey)}" data-to="${esc(c.email)}">
    <span class="tape" aria-hidden="true"></span>
    <div class="field"><label for="f-name">Your name</label><input id="f-name" name="name" autocomplete="name" required></div>
    <div class="field"><label for="f-email">Your email</label><input id="f-email" name="email" type="email" autocomplete="email" required></div>
    <div class="field"><label for="f-msg">What are you building?</label><textarea id="f-msg" name="message" rows="5" required></textarea></div>
    <button class="btn dark" type="submit">Send message</button>
    <p class="status" role="status"></p>
  </form>
</section>''';
}

// ---------------------------------------------------------------- diagram

String _diagram(MDiagram d) {
  String node(int i, [String cls = '']) => '<div class="nd $cls" style="--i:$i"><b>${esc(d.nodes[i].$1)}</b>${d.nodes[i].$2.isEmpty ? '' : '<span>${esc(d.nodes[i].$2)}</span>'}</div>';
  final wire = '<i class="wire" aria-hidden="true"></i>';
  final body = switch (d.kind) {
    'bridge' => '${node(0, 'end')}$wire${node(1, 'mid')}$wire<div class="pair">${node(2)}${node(3)}</div>$wire${node(4, 'end')}',
    'bars' => [
      for (final (i, n) in d.nodes.indexed)
        '<div class="bar" style="--i:$i;--v:${n.$2.split('|').last}"><b>${esc(n.$1)}</b><span>${esc(n.$2.split('|').first)}</span><i role="img" aria-label="${n.$2.split('|').last}% used"><u></u></i><em>${n.$2.split('|').last}% used</em></div>',
    ].join(),
    'rule' => '${[for (final (i, n) in d.nodes.indexed) '<div class="ln" style="--i:$i"><span>${esc(n.$1)}</span><b>${esc(n.$2)}</b></div>'].join()}<div class="go">Checkout</div>',
    'pulse' => '${node(0, 'end')}$wire${node(1, 'mid')}$wire<div class="pair three">${node(2)}${node(3)}${node(4)}</div>',
    'offline' => '${node(0, 'end')}$wire<div class="pair">${node(1)}${node(2)}</div><i class="wire dash" aria-hidden="true"></i>${node(3, 'far')}',
    'hub' => '${node(0, 'end')}<div class="pair four">${[for (var i = 1; i < d.nodes.length; i++) node(i)].join()}</div>',
    _ => [for (var i = 0; i < d.nodes.length; i++) node(i)].join(d.kind == 'layers' ? '' : wire),
  };
  return '<figure class="dia k-${d.kind} rv"><div class="dia-b">$body</div><figcaption>${esc(d.caption)}</figcaption></figure>';
}

// ------------------------------------------------------------- case study

String mCase(MProject m, {required MProject? prev, required MProject? next}) {
  final s = m.story;
  final shots = m.shots;
  // The walkthrough tells the story in a handful of screens; the gallery has all.
  final pick = m.slug == 'damany' ? [0, 1, 4, 6, 7, 10, 14] : [for (var i = 0; i < shots.length; i++) if (!shots[i].art || m.slug == 'gomla') i].take(8).toList();
  final steps = [for (final i in pick) if (i < shots.length) shots[i]];
  final back = shots.length > 1 && !shots[1].art ? shots[1] : null;
  final objects = s?.objects ?? const <String>[];
  final video = m.slug == 'drugza-tagpharma';
  final facts = [
    if (m.p.platforms.isNotEmpty) ('Runs on', m.p.platforms.replaceAll(' · ', ' and ')),
    if (m.p.downloads != null) ('Downloads', '${_num(m.p.downloads!)}+'),
    if (m.p.status != null) ('Status', m.p.status!),
  ];
  return '''<article class="case ${m.theme}"${m.colors}>
<header class="ch" data-plx-root>
  ${s?.arabic == null ? '' : _ar(s!.arabic!, 'giant')}
  <div class="ch-copy">
    <a class="back" href="/#work">← All work</a>
    <h1 dir="auto">${esc(m.name)}</h1>
    <p class="ch-line">${esc(m.line)}</p>
    ${_stores(m)}
  </div>
  <div class="ch-art">
    ${[for (final (i, o) in objects.indexed) '<span class="ob ob$i" data-plx="${[-.12, .08, -.2][i % 3]}">${_object(o, name: i == 0 ? 'o-${m.slug}' : null, eager: true)}</span>'].join()}
    ${back == null ? '' : '<div class="phone ph-b" aria-hidden="true"><img src="${esc(back.src)}" alt=""></div>'}
    ${shots.isEmpty ? '' : '<div class="phone ph-a" style="view-transition-name:p-${m.slug}">${video ? '<video src="/m/drugza.mp4" poster="${shots.first.src}" muted loop playsinline preload="metadata" data-video aria-label="Screen recording of DrugZa"></video>' : '<img src="${esc(shots.first.src)}" alt="${esc('${m.name}: ${shots.first.name}')}" fetchpriority="high">'}</div>'}
    ${video ? '<button type="button" class="round play" data-play aria-label="Pause the recording">❚❚</button>' : ''}
  </div>
</header>

<section class="ov">${_torn('t1')}
  <div class="ov-main"><h2 class="rv">What it is</h2><p class="lead rv" dir="auto">${esc(m.overview)}</p></div>
  ${facts.isEmpty ? '' : '<dl class="facts rv">${facts.map((f) => '<div><dt>${f.$1}</dt><dd>${esc(f.$2)}</dd></div>').join()}</dl>'}
  <div class="who">
    ${s?.audience == null ? '' : '<div class="paper p1 rv"><h3>Who it’s for</h3><p>${esc(s!.audience!)}</p></div>'}
    ${m.problem == null ? '' : '<div class="paper p2 rv"><h3>The problem</h3><p dir="auto">${esc(m.problem!)}</p></div>'}
    ${m.role == null && (s?.did ?? const []).isEmpty ? '' : '<div class="paper p3 rv"><h3>My part</h3>${m.role == null ? '' : '<p dir="auto">${esc(m.role!)}</p>'}${(s?.did ?? const []).isEmpty ? '' : '<ul>${s!.did.map((d) => '<li>${esc(d)}</li>').join()}</ul>'}</div>'}
  </div>
</section>

${steps.length < 2 ? '' : '''<section class="walk" data-walk>${_torn('t2')}
  <h2 class="rv">Walk through the app</h2>
  <div class="walk-in">
    <div class="walk-stage" aria-hidden="true"><div class="phone">${[for (final (i, x) in steps.indexed) '<img class="${i == 0 ? 'on' : ''}${x.art ? ' art' : ''}" src="${esc(x.src)}" alt="" loading="lazy">'].join()}</div></div>
    <ol class="walk-steps" tabindex="0" aria-label="Screens, one by one">${[
          for (final x in steps)
            '<li class="step"><div class="phone step-p"><img${x.art ? ' class="art"' : ''} src="${esc(x.src)}" alt="${esc('${m.name}: ${x.name}')}" loading="lazy"></div><div><h3>${esc(x.step.$1)}</h3>${x.step.$2.isEmpty ? '' : '<p>${esc(x.step.$2)}</p>'}</div></li>',
        ].join()}</ol>
  </div>
</section>'''}

${s == null || (s.diagram ?? s.challenge ?? s.decision ?? s.build) == null ? '' : '''<section class="eng">${_torn('t1')}
  <h2 class="rv">How it’s built</h2>
  ${s.diagram == null ? '' : _diagram(s.diagram!)}
  <div class="eng-t">
    ${[
          for (final (title, text) in [('The hard part', s.challenge), ('The decision', s.decision), ('The implementation', s.build)])
            if (text != null) '<div class="rv"><h3>$title</h3><p>${esc(text)}</p></div>',
        ].join('\n    ')}
  </div>
  ${_tags(m.stack)}
</section>'''}

${m.outcome == null ? '' : '''<section class="out">${_torn('t2')}
  <h2 class="rv">Where it landed</h2>
  ${m.p.downloads != null && m.p.downloads! >= 1000 ? '<p class="fig rv">${_num(m.p.downloads!)}+<small>downloads</small></p>' : ''}
  <p class="lead rv" dir="auto">${esc(m.outcome!)}</p>
</section>'''}

${shots.length < 2 ? '' : '''<section class="gal" data-gal>${_torn('t1')}
  <div class="gal-h"><h2 class="rv">Every screen</h2><div class="gal-n"><button type="button" class="round" data-dir="-1" aria-label="Scroll back">←</button><button type="button" class="round" data-dir="1" aria-label="Scroll forward">→</button></div></div>
  <ul class="rail" tabindex="0" aria-label="${esc(m.name)} screens. Scroll sideways.">${[
          for (final (i, x) in shots.indexed) '<li><button type="button" data-open="$i" aria-label="Enlarge: ${esc(x.name)}"><img src="${esc(x.src)}" alt="${esc('${m.name}: ${x.name}')}" loading="lazy" draggable="false"></button><span>${esc(x.name)}</span></li>',
        ].join()}</ul>
</section>
<dialog class="box" aria-label="${esc(m.name)} screens"><div class="box-t" tabindex="0"></div><p class="box-c" aria-live="polite"></p><button type="button" class="round box-p" data-dir="-1" aria-label="Previous">←</button><button type="button" class="round box-n" data-dir="1" aria-label="Next">→</button><button type="button" class="round box-x" aria-label="Close">✕</button></dialog>'''}
</article>
${prev == null || next == null ? '' : '''<nav class="pn" aria-label="More projects">
  <a class="pn-p ${prev.theme}"${prev.colors} href="/projects/${prev.slug}" rel="prev"><span>Previous</span><b>${esc(prev.name)}</b></a>
  <a class="pn-n ${next.theme}"${next.colors} href="/projects/${next.slug}" rel="next"><span>Next project</span><b>${esc(next.name)}</b>${next.object == null ? '' : _object(next.object!, name: 'o-${next.slug}')}</a>
</nav>'''}
<section class="ask"><h2>Have an app in mind?</h2><a class="btn dark big" href="/#contact">Let’s talk about it</a></section>''';
}
