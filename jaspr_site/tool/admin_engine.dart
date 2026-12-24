/// The site's own page code, compiled for the admin (web/admin), so its
/// preview is the page the site will publish and not a copy of it:
///
///     dart compile js -O2 --no-source-maps -o web/admin/engine.js tool/admin_engine.dart
///
/// The deploy workflows run this before building the site.
library;

import 'dart:convert';
import 'dart:js_interop';

import 'package:jaspr_site/d/d_project.dart';
import 'package:jaspr_site/data/projects_repository.dart';
import 'package:jaspr_site/m/m_markup.dart';
import 'package:jaspr_site/sections/projects_section.dart' show projectMaps;

@JS('mInfo')
external set _infoFn(JSFunction f);
@JS('mCasePage')
external set _caseFn(JSFunction f);
@JS('mScenes')
external set _scenesFn(JSFunction f);

/// Projects in the site's order, from Firestore documents with their id as `_id`.
List<MProject> _projects(JSString json) {
  final items = parseProjects((jsonDecode(json.toDart) as List).cast<Map<String, dynamic>>());
  final maps = projectMaps(items);
  return [for (final (i, item) in items.indexed) MProject.of(DProject(item, maps[i]['slug'] as String))];
}

/// What the site shows for each project, for the list and to fill the form.
JSString _info(JSString json) => jsonEncode([
  for (final m in _projects(json))
    {
      'id': m.p.item.id,
      'slug': m.slug,
      'name': m.name,
      'line': m.line,
      'theme': m.theme,
      'colors': m.colors,
      'object': m.object,
      'featured': m.featured,
      'fixed': mFeatured.contains(m.slug),
      'live': m.p.stores.isNotEmpty,
      'proof': m.proof,
      'overview': m.overview,
      'role': m.role,
      'problem': m.problem,
      'outcome': m.outcome,
      'stack': m.stack,
      'story': m.story?.toJson(),
      'shots': [for (final s in m.shots) {'src': s.src, 'name': s.name, 'text': s.text}],
    },
]).toJS;

JSString _case(JSString json, JSString id) {
  final all = _projects(json);
  final i = all.indexWhere((m) => m.p.item.id == id.toDart);
  final n = all.length;
  return mCase(all[i], prev: n > 1 ? all[(i - 1 + n) % n] : null, next: n > 1 ? all[(i + 1) % n] : null).toJS;
}

JSString _scenes(JSString json) {
  final all = _projects(json);
  return '${mFeaturedWork(all)}\n${mMoreWork(all)}'.toJS;
}

void main() {
  _infoFn = _info.toJS;
  _caseFn = _case.toJS;
  _scenesFn = _scenes.toJS;
}
