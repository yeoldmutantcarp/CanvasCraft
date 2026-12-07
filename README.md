# CanvasCraft

CanvasCraft is a browser-based drawing studio published with GitHub Pages. It supports a layered drawing workflow, local editable projects, image import, PNG export and a public community gallery.

## Open the app

https://yeoldmutantcarp.github.io/CanvasCraft/

The app is a static HTML/CSS/JavaScript site. GitHub Actions deploys the repository root from the `main` branch using `.github/workflows/pages.yml`.

## Studio features

- 100 drawing tools: the original 50 plus 25 additional painterly and texture brushes and 25 additional geometry, curve and decorative shape tools.
- Every tool has two individually named settings that change its strength/opacity and its size, scale, density or geometry, depending on the tool.
- Searchable, scrollable tool palette with keyboard shortcuts for common tools.
- Layers with visibility, opacity, per-layer blend modes, lock/unlock, duplicate, delete, reorder and rename.
- Undo and redo for drawing and layer changes.
- Foreground and secondary colours, hex input, swatches, opacity, hardness, smoothing, blend modes and shape fill/outline options.
- White, transparent, light-grey and dark document backgrounds.
- Import PNG, JPEG/JPG and WebP images as a new layer.
- Export a flattened PNG or download an editable `.canvascraft` project.
- Open a saved `.canvascraft` project.
- Public community gallery with search, compact 480-pixel previews, lazy loading of full artwork only when downloaded, author profile pictures, watermarked downloads and owner delete controls.
- Professional illustration controls: pressure-sensitive stylus size and opacity (for compatible tablets), editable brush presets, horizontal/vertical/four-way/radial brush symmetry, 1/2/3-point perspective and composition guides, an isometric grid and a movable reference-image board that stays outside exports.
- Responsive layout, including an options drawer on narrow screens.

## Accounts and community gallery

The deployed app uses Supabase Auth and the CanvasCraft Supabase project. Users sign up with an email, password, username and required profile picture. Email confirmation may be required before the first sign-in. Published artwork is visible in the public gallery as soon as the publish request succeeds. Each post stores a small compressed gallery thumbnail so gallery browsing does not need to fetch the full-resolution artwork; the original is fetched only when a visitor downloads it. Older posts receive thumbnails when their owner next opens the gallery. Every gallery download adds the artist's saved profile picture and username as a watermark; the original published artwork is not modified by the download process.

The browser contains only the Supabase project URL and a publishable key. **Never put a Supabase service-role key or secret key in this repository.**

## Recreate the backend in a new Supabase project

The live website is already connected. These steps are only for setting up a separate replacement/test project:

1. Create a new Supabase project.
2. Run `supabase/schema.sql` in that project's SQL Editor. It creates the two tables, profile-creation trigger, row-level policies, restricted table grants and the public `profile-pictures` Storage bucket.
3. In `index.html`, replace the Supabase URL and publishable key passed to `createClient` with the new project's URL and publishable key.
4. In Supabase Auth, enable email sign-up and set the site's GitHub Pages URL as an allowed redirect URL.
5. Confirm the profile-pictures bucket and policies were created, then test signup, email confirmation, profile-picture upload, publish, gallery read and owner delete.

The SQL is a clean bootstrap for a new project. `CREATE TABLE IF NOT EXISTS` does not convert a different pre-existing schema; use a proper migration when adapting an existing database.

## Known limitations

CanvasCraft is a lightweight browser drawing studio, not a complete Krita or GIMP replacement. It does not currently provide PSD/ORA compatibility, vector editing, masks, selection/transform handles, pressure-curve configuration, cloud project autosave or collaborative live editing. Some specialist brushes are procedural approximations and may not behave like their counterparts in desktop painting applications.

## Development checks

The inline JavaScript can be syntax-checked with a JavaScript runtime. The GitHub Actions workflow publishes the static site; a successful workflow confirms deployment, but it does not replace real browser testing of every drawing tool and account flow.
