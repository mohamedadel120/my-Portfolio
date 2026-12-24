import 'package:jaspr/dom.dart';
import 'package:jaspr/server.dart';

import '../components/contact_form.dart' show web3FormsAccessKey;
import '../components/page_meta.dart';
import '../d/d_pages.dart' show fetchDProjects;
import '../data/contact_repository.dart';
import '../data/experience_repository.dart';
import '../data/profile_repository.dart';
import 'm_markup.dart';

Future<List<MProject>> fetchMProjects() async => [for (final p in await fetchDProjects()) MProject.of(p)];

/// The home page: hero, highlights, featured work, experience, more work,
/// about, contact.
class MHome extends AsyncStatelessComponent {
  const MHome({super.key});

  @override
  Future<Component> build(BuildContext context) async {
    final projects = await fetchMProjects();
    final jobs = await fetchExperiences();
    final about = await fetchAboutData();
    final contact = await fetchContactData();
    return Component.fragment([
      const PageMeta(
        path: '/',
        title: 'Mohamed Adel - Flutter Developer Portfolio',
        description:
            'Mohamed Adel, Flutter developer in Cairo with 3+ years shipping iOS and Android apps. Gomla and Stock: 10,000+ downloads each. Download the CV or get in touch.',
      ),
      RawText([
        mHero(contact.location.isEmpty ? 'Cairo, Egypt' : contact.location),
        mHighlights(projects, jobs),
        mFeaturedWork(projects),
        mExperience(jobs),
        mMoreWork(projects),
        mAbout(about),
        mContact(contact, formKey: web3FormsAccessKey),
      ].join('\n')),
    ]);
  }
}

enum MSectionPage { projects, about, contact }

/// /projects, /about and /contact.
class MSection extends AsyncStatelessComponent {
  final MSectionPage page;
  const MSection(this.page, {super.key});

  @override
  Future<Component> build(BuildContext context) async {
    switch (page) {
      case MSectionPage.projects:
        final projects = await fetchMProjects();
        return Component.fragment([
          const PageMeta(path: '/projects', title: 'Projects - Mohamed Adel, Flutter Developer', description: 'Flutter apps by Mohamed Adel for Android and iOS, with their real screens, stacks and store listings.'),
          RawText('<div class="sub">${mFeaturedWork(projects, standalone: true)}\n${mMoreWork(projects)}</div>'),
        ]);
      case MSectionPage.about:
        return Component.fragment([
          const PageMeta(path: '/about', title: 'About - Mohamed Adel, Flutter Developer', description: 'Mohamed Adel, Flutter developer in Cairo: experience, skills and the stack behind the apps.'),
          RawText('<div class="sub">${mAbout(await fetchAboutData(), standalone: true)}\n${mExperience(await fetchExperiences())}</div>'),
        ]);
      case MSectionPage.contact:
        return Component.fragment([
          const PageMeta(path: '/contact', title: 'Contact - Mohamed Adel, Flutter Developer', description: 'Get in touch with Mohamed Adel about a Flutter app for Android and iOS.'),
          RawText('<div class="sub">${mContact(await fetchContactData(), formKey: web3FormsAccessKey, standalone: true)}</div>'),
        ]);
    }
  }
}

/// One project's case study page.
class MCasePage extends StatelessComponent {
  final MProject project;
  final MProject? previous;
  final MProject? next;
  const MCasePage({required this.project, this.previous, this.next, super.key});

  static String pageTitle(MProject m) => '${m.p.title} case study - Mohamed Adel';

  @override
  Component build(BuildContext context) {
    final text = '${project.name}: ${project.line}';
    return Component.fragment([
      PageMeta(path: '/projects/${project.slug}', title: pageTitle(project), description: text.length > 160 ? '${text.substring(0, 157)}...' : text),
      RawText(mCase(project, prev: previous, next: next)),
    ]);
  }
}

/// The page shell around every route.
Component mShell({required String cvUrl, required ContactData contact, required Component content, String? current}) => Component.fragment([
  RawText(mHeader(cvUrl: cvUrl, current: current)),
  main_(id: 'main', [content]),
  RawText(mFooter(contact)),
]);
