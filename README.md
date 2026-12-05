# CanvasCraft

A browser-based digital art studio inspired by desktop painting applications.

## Current build

- Layered canvas with brush, pencil, eraser, fill, eyedropper, line, rectangle, ellipse and text tools
- Layer visibility, opacity, duplicate, delete, reorder and rename
- Undo/redo, colour controls, blend modes, import image, PNG export
- Local editable project files (.canvascraft)
- Responsive studio UI
- Local-only gallery preview

## GitHub Pages

The workflow in `.github/workflows/pages.yml` deploys the repository root on pushes to `main`.

In GitHub, open **Settings → Pages**, select **GitHub Actions** as the build and deployment source. The site URL will be:

https://yeoldmutantcarp.github.io/CanvasCraft/

## Community backend (not yet connected)

Real accounts and cross-user publishing require a separate Supabase project. Do not reuse another app's project without explicit permission.

1. Create a dedicated Supabase project for CanvasCraft.
2. Run `supabase/schema.sql` in its SQL editor.
3. Copy the project URL and publishable/anon client key into a future public config module.
4. Configure the Auth redirect URL for the GitHub Pages URL.
5. Enable email sign-up and verify the allowed redirect URLs.

Never put a Supabase service-role key in browser code. The schema enables row-level security and restricts writes to authenticated owners.

## Scope note

This repository is an initial working browser editor, not a complete Krita/GIMP replacement. Advanced pressure curves, masks, selections, transform handles, filters, PSD/ORA support, cloud autosave, and the real multi-user community backend remain future work. No 10,000-line target is met by padding source with meaningless lines; features should earn their code.
