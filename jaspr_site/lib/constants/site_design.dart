/// Which design the site renders.
enum SiteDesign {
  /// Direction c: the light, product-first design (v3).
  c,

  /// Design D: the scroll-craft build ("the build, taken apart"): living app
  /// stages, inspector labels, store previews, the career as a log.
  d,

  /// Design M: the paper-collage redesign in the owner's mint identity
  /// (lib/m/, web/m/).
  m,
}

/// Chosen at build time with `--dart-define=SITE_DESIGN=c` (or `d`) to bring
/// back an earlier design; M otherwise.
const _requested = String.fromEnvironment('SITE_DESIGN');

const siteDesign = _requested == 'c'
    ? SiteDesign.c
    : _requested == 'd'
    ? SiteDesign.d
    : SiteDesign.m;

const isDesignD = siteDesign == SiteDesign.d;
const isDesignM = siteDesign == SiteDesign.m;

/// Design D's fonts: Geist for text, Geist Mono for the technical details.
const designDFonts = ['https://fonts.googleapis.com/css2?family=Geist:wght@400;500;600&family=Geist+Mono:wght@400;500&display=swap'];
