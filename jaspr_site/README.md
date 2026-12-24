# jaspr_site

A new Jaspr project

## Running the project

Run your project using `jaspr serve`.

The development server will be available on `http://localhost:8080`.

## Building the project

Build your project using `jaspr build`.

The output will be located inside the `build/jaspr/` directory.

## Admin

`/admin/` (source in `web/admin/`) adds and edits projects, experience and profile details in Firestore.
Its preview runs the site's own page code, compiled from `tool/admin_engine.dart`. Run this before a local
build, and again after changing anything in `lib/m/`; the deploy workflows do it themselves:

    dart compile js -O2 --no-source-maps -o web/admin/engine.js tool/admin_engine.dart

On localhost the sign-in page also offers a demo that reads the real data and saves nothing.
