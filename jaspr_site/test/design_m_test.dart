import 'dart:io';

import 'package:jaspr_site/d/d_project.dart';
import 'package:jaspr_site/data/projects_repository.dart';
import 'package:jaspr_site/m/m_markup.dart';
import 'package:jaspr_site/m/m_stories.dart';
import 'package:test/test.dart';

MProject project(String slug, {Map<String, dynamic> json = const {}, int screens = 0}) => MProject.of(
  DProject(
    ProjectItem.fromJson({
      'title': slug,
      'description': 'An app.',
      'tech': <String>['Flutter'],
      'downloads': '',
      'showcase': {
        'mode': 'screens',
        'screens': [for (var i = 0; i < screens; i++) {'url': 'https://img.test/$i.webp', 'caption': 'Screen $i'}],
      },
      ...json,
    }),
    slug,
  ),
);

void main() {
  test('screens with a local copy use it, anything else keeps its own address', () {
    expect(localImage('https://i.ibb.co/x/stock-home.webp?v=1'), '/m/shots/stock-home.webp');
    expect(localImage('https://i.ibb.co/x/new-screen.png'), 'https://i.ibb.co/x/new-screen.png');
  });

  test('every local file the design names is in web/', () {
    for (final file in ['stock-home', 'to-let-2', 'gomla-scan']) {
      expect(File('web/m/shots/$file.webp').existsSync(), isTrue, reason: file);
    }
    for (final e in mStories.entries) {
      for (final o in e.value.objects) {
        expect(File('web/m/img/$o.webp').existsSync(), isTrue, reason: '${e.key}: $o');
      }
    }
  });

  test('owner text in Firestore wins over the story file', () {
    final m = project('to-let', json: {'role': 'Lead', 'problem': 'P', 'outcome': 'O'});
    expect((m.role, m.problem, m.outcome), ('Lead', 'P', 'O'));
  });

  test('a caption label becomes the step heading', () {
    expect(const MShot('', 'Fees paid', 'Service fee. The contract closes.').step, ('Service fee', 'The contract closes.'));
    expect(const MShot('', 'Products', 'Products on the invoice, each with time left.').step.$1, 'Products');
  });

  test('a project without a story still gets a complete, escaped page', () {
    final m = project('brand-new', json: {'title': '<b>New</b>', 'description': 'Fast & <i>small</i>.'}, screens: 3);
    final html = mCase(m, prev: null, next: null);
    expect(html, contains('t-plain'));
    expect(html, contains('Fast &amp; &lt;i&gt;small'));
    expect(html, isNot(contains('<i>small')));
    expect(html, contains('Every screen'));
    expect(html, isNot(contains('How it’s built')));
  });

  test('each case study carries its sections, and names each shared element once', () {
    for (final slug in mStories.keys) {
      final html = mCase(project(slug, screens: 5), prev: project('gomla'), next: project(slug == 'stock' ? 'gomla' : 'stock'));
      for (final h in ['What it is', 'Who it’s for', 'My part', 'Walk through the app', 'How it’s built', 'Every screen']) {
        expect(html, contains(h), reason: '$slug: $h');
      }
      final names = RegExp(r'view-transition-name:([\w-]+)').allMatches(html).map((m) => m[1]).toList();
      expect(names.toSet().length, names.length, reason: slug);
    }
  });

  test('the home sections name each shared element once', () {
    final all = [for (final s in mStories.keys) project(s, screens: 3)];
    final names = RegExp(r'view-transition-name:([\w-]+)').allMatches(mFeaturedWork(all) + mMoreWork(all)).map((m) => m[1]).toList();
    expect(names.toSet().length, names.length);
  });

  group('a project saved in the admin', () {
    test('stays off the site while it is a draft', () {
      expect([for (final d in published([{'title': 'a', 'draft': true}, {'title': 'b', 'draft': false}, {'title': 'c'}])) d['title']], ['b', 'c']);
    });

    final story = {
      'line': 'Book a court in two taps.',
      'audience': 'Padel players.',
      'did': ['Built the booking flow'],
      'challenge': 'Two people tapping the same slot.',
      'objects': ['https://img.test/ball.webp'],
      'arabic': 'ملعب',
      'colors': {'bg': '#0a2f57', 'ink': '#fff4de', 'ac': 'red;}<', 'nope': '#ffffff'},
      'diagram': {
        'kind': 'flow',
        'caption': 'One booking.',
        'nodes': [
          {'title': 'Pick', 'text': 'A slot'},
          {'title': 'Pay', 'text': ''},
        ],
      },
    };
    MProject own([Map<String, dynamic> more = const {}]) => project('padel', json: {'story': story, ...more}, screens: 3);

    test('gets the full page in its own colours', () {
      final html = mCase(own(), prev: null, next: null);
      for (final part in ['Book a court in two taps.', 'Padel players.', 'Built the booking flow', 'Two people tapping', 'k-flow', 'ملعب', 'src="https://img.test/ball.webp"', 't-own deep', '--bg:#0a2f57;--ink:#fff4de"']) {
        expect(html, contains(part), reason: part);
      }
      expect(html, isNot(contains('red;')));
      expect(html, isNot(contains('The decision')));
    });

    test('gets a scene of its own only when featured', () {
      expect(mFeaturedWork([own()]), isNot(contains('w-padel')));
      expect(mMoreWork([own()]), contains('/projects/padel'));
      expect(mFeaturedWork([own({'featured': true})]), contains('w-padel'));
      expect(mMoreWork([own({'featured': true})]), isNot(contains('/projects/padel')));
    });

    test('an empty story renders everywhere', () {
      final bare = project('bare', json: {'story': <String, dynamic>{}, 'featured': true});
      final html = mCase(bare, prev: bare, next: bare) + mFeaturedWork([bare]) + mMoreWork([bare]);
      expect(html, isNot(contains('null')));
      expect(html, isNot(contains('How it’s built')));
    });

    test('a diagram that cannot be drawn is left out', () {
      MDiagram? d(String kind, int n) => MDiagram.fromJson({'kind': kind, 'nodes': [for (var i = 0; i < n; i++) {'title': 'n$i', 'text': ''}]});
      expect(d('bridge', 4), isNull);
      expect(d('bridge', 5), isNotNull);
      expect(d('bars', 2), isNull);
      expect(d('unknown', 9), isNull);
    });

    test('its screen text wins over the story file, even when cleared', () {
      final m = project('stock', json: {
        'showcase': {'mode': 'screens', 'screens': [{'url': 'a.png', 'caption': 'Home', 'text': 'Mine.'}, {'url': 'b.png', 'caption': 'List', 'text': ''}, {'url': 'c.png', 'caption': 'Third'}]},
      });
      expect([for (final s in m.shots) s.text], ['Mine.', '', mStories['stock']!.screens[2]]);
    });

    test('saving a story unchanged gives the same page', () {
      for (final e in mStories.entries) {
        final before = project(e.key, screens: 5);
        final after = project(e.key, json: {'story': e.value.toJson(), 'role': before.role, 'problem': before.problem, 'outcome': before.outcome, 'description': before.overview}, screens: 5);
        expect(mCase(after, prev: null, next: null), mCase(before, prev: null, next: null), reason: e.key);
      }
    });
  });
}
