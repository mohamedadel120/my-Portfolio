/// The case-study copy that Firestore has no fields for: audience, technical
/// challenge, decision, screen captions and the diagram.
///
/// Every statement here comes from one of three places: the project's own
/// Firestore text, the owner's experience entries, or what is visible in the
/// app's real screens. Nothing is estimated. Where Firestore has `problem`,
/// `role` or `outcome`, those win over this file, and a project saved in the
/// admin (web/admin) brings its whole story from Firestore instead.
class MStory {
  /// One line under the title.
  final String? line;

  /// Replaces the Firestore description when that text is not presentable.
  final String? overview;
  final String? audience;

  /// Used only when Firestore has no `problem`.
  final String? problem;
  final String? role;

  /// Concrete contributions, from the owner's experience entries.
  final List<String> did;
  final String? challenge;
  final String? decision;
  final String? build;

  /// Used only when Firestore has no `outcome`.
  final String? outcome;

  /// What each screen shows, in the order of the Firestore showcase.
  final List<String> screens;

  /// Halftone cut-outs, the largest first: names in web/m/img, or addresses.
  final List<String> objects;

  /// The app's own Arabic name, set large in the artwork.
  final String? arabic;
  final MDiagram? diagram;

  /// The project's colours: bg, ink, ac, on, paper and pink as '#rrggbb'.
  /// Empty for the projects m.css has a theme for.
  final Map<String, String> colors;

  const MStory({
    this.line,
    this.overview,
    this.audience,
    this.problem,
    this.role,
    this.did = const [],
    this.challenge,
    this.decision,
    this.build,
    this.outcome,
    this.screens = const [],
    this.objects = const [],
    this.arabic,
    this.diagram,
    this.colors = const {},
  });

  /// A story as the admin saves it. Anything missing or malformed is left out.
  factory MStory.fromJson(Map<String, dynamic> json) {
    String? text(String key) => switch (json[key]) {
      final String s when s.trim().isNotEmpty => s.trim(),
      _ => null,
    };
    List<String> list(String key) => [
      if (json[key] case final List raw)
        for (final s in raw.whereType<String>())
          if (s.trim().isNotEmpty) s.trim(),
    ];
    final colors = json['colors'];
    return MStory(
      line: text('line'),
      audience: text('audience'),
      did: list('did'),
      challenge: text('challenge'),
      decision: text('decision'),
      build: text('build'),
      objects: list('objects'),
      arabic: text('arabic'),
      diagram: MDiagram.fromJson(json['diagram']),
      colors: {
        if (colors is Map)
          for (final key in const ['bg', 'ink', 'ac', 'on', 'paper', 'pink'])
            if (colors[key] case final String hex when RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(hex)) key: hex,
      },
    );
  }

  Map<String, dynamic> toJson() => {
    'line': line,
    'audience': audience,
    'did': did,
    'challenge': challenge,
    'decision': decision,
    'build': build,
    'objects': objects,
    'arabic': arabic,
    'diagram': diagram?.toJson(),
    'colors': colors,
  };
}

/// A diagram drawn in HTML: a title and a list of nodes, arranged by [kind]
/// ('bridge', 'layers', 'flow', 'bars', 'rule', 'pulse', 'steps', 'offline', 'hub').
class MDiagram {
  final String kind;
  final String caption;
  final List<(String, String)> nodes;
  const MDiagram(this.kind, this.caption, this.nodes);

  /// The fewest nodes each arrangement can be drawn with.
  static const least = {'flow': 2, 'layers': 2, 'steps': 2, 'hub': 2, 'rule': 2, 'bars': 1, 'offline': 4, 'bridge': 5, 'pulse': 5};

  /// Null when the diagram cannot be drawn: an unknown kind, too few nodes, or
  /// a bar without its percentage.
  static MDiagram? fromJson(Object? raw) {
    if (raw is! Map || raw['nodes'] is! List) return null;
    final nodes = [
      for (final n in raw['nodes'] as List)
        if (n is Map && n['title'] is String && (n['title'] as String).trim().isNotEmpty)
          ((n['title'] as String).trim(), n['text'] is String ? (n['text'] as String).trim() : ''),
    ];
    final kind = raw['kind'];
    if (nodes.length < (least[kind] ?? 1 << 20)) return null;
    if (kind == 'bars' && nodes.any((n) => !RegExp(r'\|\d{1,3}$').hasMatch(n.$2))) return null;
    return MDiagram(kind as String, raw['caption'] is String ? (raw['caption'] as String).trim() : '', nodes);
  }

  Map<String, dynamic> toJson() => {
    'kind': kind,
    'caption': caption,
    'nodes': [for (final (title, text) in nodes) {'title': title, 'text': text}],
  };
}

const mStories = <String, MStory>{
  'gomla': MStory(
    line: 'Find out your skin type, try the makeup on, then order it.',
    audience: 'People buying skincare and makeup who want to know what suits their skin before they pay for it.',
    role: 'Flutter developer on the Gomla team, part time.',
    did: [
      'Integrated the AI skin analysis through native Android and iOS SDKs',
      'Redesigned screens and improved the look of the app',
      'Cut app load time through performance work',
    ],
    challenge: 'The skin analysis ships as native SDKs, one for Android and one for iOS. Flutter cannot call either of them directly.',
    decision: 'Leave the analysis native and bridge it with platform channels, instead of rebuilding it in Dart.',
    build: 'Flutter owns the interface. It asks the platform for an analysis, each platform runs its own SDK, and the result comes back over the same channel.',
    screens: [
      'Skin scan. The frame locks on the face while the native SDK reads the skin.',
      'Store artwork: the shop side of the app.',
      'Store artwork: skin analysis, the feature the app is known for.',
      'Store artwork: AI meets the shopping cart.',
      'Store artwork: virtual try-on.',
    ],
    objects: ['o-gomla'],
    diagram: MDiagram('bridge', 'One request, two native SDKs, one answer.', [
      ('Flutter', 'Interface and state'),
      ('Platform channel', 'Request out, result back'),
      ('Android SDK', 'Runs the analysis'),
      ('iOS SDK', 'Runs the analysis'),
      ('Result', 'Skin type, what you need, what to avoid'),
    ]),
  ),
  'stock': MStory(
    line: 'Wholesale orders for shops across Egypt, without the chaos.',
    audience: 'Shops that buy in bulk, and the supervisors who keep their orders moving.',
    role: 'Flutter developer at Stock Tech.',
    did: [
      'Led the design and maintenance of the app',
      'Fixed the critical bugs that were disrupting daily work',
      'Built a dedicated supervisor version',
      'Cut app load time through performance work with Bloc',
    ],
    challenge: 'The app was already carrying a high volume of orders every day, and its bugs were stopping people from working. It had to be repaired while in use.',
    decision: 'Separate the screens, the business rules and the data with Clean Architecture, so a fix in one place does not break another.',
    build: 'Bloc holds the state of every screen. Rules live in the domain layer, and REST APIs and Firebase stay behind repositories.',
    screens: [
      'Home. Search, categories, and a cart bar that never leaves: 92 items, 1,118 EGP.',
      'Products. Pick the unit, see the price and the profit on each one, add it with one tap.',
      'Category. Spices, filtered by brand.',
      'Side menu. Account, orders, notifications, points and support.',
      'My orders. Current orders on one tab, past orders on the other.',
      'Sign in. A phone number and a password, nothing else.',
    ],
    objects: ['o-stock-can', 'o-stock-jar', 'o-stock-pepper'],
    arabic: 'ستوك',
    diagram: MDiagram('layers', 'Each layer only knows the one below it.', [
      ('Screens', 'Home, products, cart, orders'),
      ('Bloc', 'State for every screen'),
      ('Domain', 'Ordering rules'),
      ('Data', 'REST APIs and Firebase'),
    ]),
  ),
  'to-let': MStory(
    line: 'Rent smarter, move faster.',
    audience: 'People on the move who need a car, a home or a device for a while, and the owners who rent them out.',
    role: 'Flutter developer at The First-Agency.',
    did: ['Led the design of the mobile app', 'Led its implementation for Android and iOS'],
    challenge: 'A rental has two sides. The renter browses, asks and pays. The owner posts, edits and tracks. Both needed to feel like the main user.',
    decision: 'One app for both sides, with one tab bar: home, search, new ad, my ads and messages.',
    build: 'Cubit drives the screens and Firebase sits behind them. The layouts are responsive and adaptive, so the same listing works on any screen size.',
    outcome: 'Live on Google Play and the App Store.',
    screens: [
      'My ads. Active and expired listings, each with its views, edit and delete.',
      'Listing details. Photos, price and rating, then the contract terms line by line.',
      'Browse. Filter by cars, property or devices, then by region and city.',
      'Payment. Card, stc pay or Apple Pay.',
      'Service fee. The contract closes once the 5% fee is paid.',
      'Sign in. Phone number, the Nafath national login, or browse without an account.',
    ],
    objects: ['o-to-let'],
    arabic: 'تولت',
    diagram: MDiagram('flow', 'The path of one rental through the app.', [
      ('Browse', 'By type, region and city'),
      ('Listing', 'Photos, price, terms'),
      ('Chat', 'Renter and owner'),
      ('Contract', 'Dates and deposit'),
      ('Fee', '5% of the rent'),
      ('Paid', 'Card, stc pay, Apple Pay'),
    ]),
  ),
  'damany': MStory(
    line: 'The receipt you will need in two years, kept.',
    overview: 'An app that keeps your invoices and warranties in one place, so they are there when something breaks. Extra features unlock with a subscription.',
    audience: 'Anyone who has lost a receipt, and companies that need a whole team to find one.',
    role: 'Flutter developer, building the mobile app.',
    did: ['Built the Flutter app for Android and iOS', 'Added premium features through in-app purchase subscriptions'],
    challenge: 'An invoice is one piece of paper, but each product on it has its own warranty with its own end date.',
    decision: 'Treat the invoice as a container. Every product inside it carries its own countdown.',
    build: 'Cubit manages the state, Firebase sits behind the app, and subscriptions go through the stores’ own in-app purchase.',
    screens: [
      'Home. Add an invoice, then see how many warranties are active, ending soon or over.',
      'My warranties. Search and filter by category or status.',
      'Advanced filter. Price range, shop type and dates.',
      'Advanced filter, further down: pick the warranty states to include.',
      'New invoice. Photograph it or pick it from the gallery, then fill in the details.',
      'My invoices. The number of invoices and what they add up to.',
      'Invoice details. The original paper, one tap from full size.',
      'Products on the invoice, each with the time left on its warranty.',
      'Edit or share an invoice, or report a problem to the ministry of commerce.',
      'Settings. Invoices, statistics, subscriptions and storage.',
      'Switch between a personal account and a company account.',
      'Company account, with its own settings.',
      'Company profile. Team, departments and an activity log.',
      'Company details, including VAT and commercial registration numbers.',
      'Team management. Members and their roles.',
      'New member. Set exactly what each person is allowed to do.',
    ],
    objects: ['o-damany'],
    arabic: 'ضماني',
    diagram: MDiagram('bars', 'One invoice from the app, three warranties. The bar is the time already used.', [
      ('Power bank', '1 year|37'),
      ('AirPods', '2 years|18'),
      ('MacBook Air', '3 years|12'),
    ]),
  ),
  'albatal': MStory(
    line: 'A marketplace where companies sell and customers fill the cart.',
    audience: 'Sellers who need to reach customers, and customers who want groceries from several companies in one cart.',
    role: 'Flutter developer on the mobile app.',
    challenge: 'Wholesale sellers have conditions. An order needs a minimum value and a minimum number of products before it can go out.',
    decision: 'Show the rule in the cart itself, next to the total, before the customer presses checkout.',
    build: 'Built with Flutter and Bloc on top of REST APIs, with a seller dashboard for inventory, orders and analytics.',
    screens: [
      'Home. Companies first, then categories, then what sells most.',
      'Most sold. Price, name and add to cart on every card.',
      'Cart. Change quantities and see delivery added to the total.',
      'Checkout. The minimum order, the minimum number of products, and what is still missing.',
    ],
    objects: ['o-albatal-rice', 'o-albatal-milk'],
    arabic: 'البطل',
    diagram: MDiagram('rule', 'The check behind the checkout button, with the values on the screen above.', [
      ('Total price', '450.00'),
      ('Minimum order value', '20.00'),
      ('Minimum number of products', '2'),
      ('Remaining', '0.00'),
    ]),
  ),
  'palleta': MStory(
    line: 'Everything the shop needs to order, from a phone.',
    overview: 'A B2B ordering app for shops. The banner on its home screen says it best: “Complete all your shop’s orders from your phone.” It is live on both stores and still in active development.',
    audience: 'Shop owners who order stock from many companies.',
    role: 'Flutter developer at Stock Tech.',
    did: ['Led the design of the mobile app', 'Led its implementation'],
    challenge: 'Ordering is only half of a wholesale relationship. The other half is the account: what you owe, what you saved and what you earned.',
    decision: 'Give the account its own place in the menu, one tap away from any screen, and let people browse before they sign in.',
    build: 'Clean Architecture with Bloc for state, REST APIs for the catalogue, and Firebase services.',
    screens: [
      'Home. Search for a product or a company, or start from a category.',
      'Categories. The whole catalogue in one grid, with the cart always in reach.',
      'Side menu. Orders, account statement, balance, discount wallet and points.',
      'Sign up. Name, phone number and a password.',
    ],
    objects: ['o-palleta'],
    arabic: 'بالتة',
    diagram: MDiagram('hub', 'What the menu keeps next to every order.', [
      ('Order', ''),
      ('Account statement', ''),
      ('Balance', ''),
      ('Discount wallet', ''),
      ('Points', ''),
    ]),
  ),
  'ureva': MStory(
    line: 'Gold at the price it is right now.',
    audience: 'Buyers of gold and diamonds in Saudi Arabia.',
    role: 'Flutter developer on the mobile app.',
    challenge: 'The price of gold does not wait. A product page that is a minute old can show the wrong price.',
    decision: 'Treat the price as a live value, not as a field on the product. It updates second by second.',
    build: 'Clean Architecture with Cubit, Firebase for notifications, Google Maps, and automated CI/CD pipelines.',
    outcome: 'Coming soon.',
    screens: [
      'Welcome. Fast, safe delivery to your door.',
      'Cart. Products, 15% tax and the total.',
      'Wallet. The balance and the latest payments.',
      'Search. Every product with today’s gram price next to it.',
      'Product. A 24-karat Swiss bar: weight, stock and price.',
    ],
    objects: ['o-ureva'],
    diagram: MDiagram('pulse', 'One price source, every screen in step.', [
      ('Gold price', 'Every second'),
      ('Cubit', 'Holds the latest value'),
      ('Search', ''),
      ('Product', ''),
      ('Cart', ''),
    ]),
  ),
  'adruse': MStory(
    line: 'School, on the student’s own schedule.',
    audience: 'Students, and the parents who want to see how they are doing.',
    role: 'Flutter developer on the mobile app.',
    challenge: 'A curriculum is deep: a stage, a grade, a subject, a unit, a lesson, a quiz. A child should never get lost in it.',
    decision: 'One path down and one path back, with the same three tabs at the bottom of every screen.',
    build: 'Built with Flutter, Firebase and Bloc: lessons, progress tracking and a portal for parents.',
    screens: [
      'Home. Pick a stage, check the week, start a skill.',
      'Schedule. Exams and holidays on one calendar.',
      'Lesson. The video, the explanation, the teacher and the files.',
      'Units. The subject broken into short, numbered steps.',
      'Quiz. One question at a time, with the rest a tap away.',
      'Results. The score, then the option to see the answers.',
    ],
    objects: ['o-adruse'],
    arabic: 'أدرس',
    diagram: MDiagram('steps', 'The way down to a result.', [
      ('Stage', 'Primary, prep'),
      ('Unit', 'Numbered'),
      ('Lesson', 'Video and files'),
      ('Quiz', 'One by one'),
      ('Result', 'Seen by parents too'),
    ]),
  ),
  'drugza-tagpharma': MStory(
    line: 'Everything a pharmacy needs, in one order.',
    audience: 'Pharmacies ordering medicine, cosmetics and medical supplies.',
    role: 'Flutter developer at Stock Tech.',
    did: ['Delivered the Tag-pharma and DrugZa mobile apps'],
    challenge: 'Medical information has to open even when the connection does not.',
    decision: 'Keep a copy on the device. The app stores its data locally, so the screens still have something to show offline.',
    build: 'SQLite and Hive hold the local data, Bloc manages the state, and Firebase connects the rest.',
    outcome: 'Live on Google Play.',
    screens: [
      'Home. Account statements first, then the categories.',
      'Categories. Medicine sorted by form, or found with a barcode scan.',
      'Cart. The consumer price and the pharmacy price, side by side.',
      'Order. Change the quantity, add a coupon, send it.',
      'Order history. Every order with its status.',
    ],
    objects: ['o-drugza'],
    diagram: MDiagram('offline', 'With or without a signal, the screen reads from the device.', [
      ('Screen', 'Bloc'),
      ('SQLite', 'On the device'),
      ('Hive', 'On the device'),
      ('Firebase', 'When online'),
    ]),
  ),
};

/// Tag and text clean-up for what the dashboard currently holds. Display
/// only: Firestore stays as the owner wrote it.
const _tags = {
  'cubit': 'Cubit',
  'clean archeticture': 'Clean Architecture',
  'clean archetchture': 'Clean Architecture',
  'responsive': 'Responsive layouts',
  'adaptive': 'Adaptive layouts',
  'chat': 'Chat',
  'in app purchase': 'In-app purchase',
};

String tidyTag(String tag) => _tags[tag.trim().toLowerCase()] ?? tag.trim();

String tidyText(String text) => text
    .trim()
    .replaceFirst(RegExp(r'^nvoices '), 'Invoices ')
    .replaceAll(RegExp(r',\s*\.'), '.')
    .replaceAll(' — ', ': ')
    .replaceAll('RiverPod', 'Riverpod')
    .replaceAll('Tolet Mobile App', 'to-let mobile app')
    .replaceAll('Tag-pharma & DrugZa Mobile App', 'Tag-pharma and DrugZa mobile apps')
    .replaceAll('Gomla-Mobile App', 'Gomla mobile app')
    .replaceAll('Mobile App', 'mobile app');
