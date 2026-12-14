# UI prototype

Generate **several structurally different variants** of a screen, let the user flip between
them, pick one (or take parts from several), and throw the rest away.

If the question is about logic or state rather than looks, use [LOGIC.md](LOGIC.md).

## Pick the shape

- **A. Variants inside an existing page (preferred when the app exists).** Same route, a
  `?variant=` search param picks the variant, and the real data fetching, auth and layout
  stay. A variant judged next to the real header, sidebar and data shows problems that an
  empty page hides. Something that would naturally live inside an existing page (a new
  card, section or step) is still this shape.
- **B. A throwaway route.** Only when nothing existing could host it. Follow the project's
  routing convention, put `prototype` in the path, and use the same `?variant=` switch.
- **C. Standalone HTML files.** When there is no app yet, the work is a client mock, or
  the user asks for HTML layouts directly. One self-contained file per variant
  (`prototype-<name>-1.html`, `-2.html`, ...) with inline CSS and realistic sample content,
  plus an `index.html` that links them. Put them in a `prototype-<name>/` folder at the
  project root, or the current folder when there is no project. Open the index with
  `open -a Safari`.

## Process

1. **State the question and the count.** One line at the top of the prototype, for
   example "Three variants of the pricing page on `/pricing`, switch with `?variant=`".
   Default to 3 variants and use the number the user gives if there is one. Past 5,
   variants stop being different and turn into noise, so say so.
2. **Make them structurally different.** Different layout, information hierarchy and
   primary action, not different colours or copy. If two drafts come out alike, redo one
   with the shared structure explicitly ruled out. Use the project's own component library
   and styling in shapes A and B.
3. **Wire a switcher (A and B).** One switcher component renders `VariantA`, `VariantB`,
   ... from the search param, with all data fetching above it. Add a small fixed bar at
   the bottom centre: previous arrow, current variant label, next arrow, plus the `←` and
   `→` keys (ignored while an input, textarea or contenteditable has focus). Clicking
   updates the URL so a variant is shareable and survives a reload. Style the bar so it is
   plainly not part of the design (a high-contrast pill with a shadow), and hide it in
   production builds.
4. **Hand it over.** Give the URL or file path and the variant keys. The useful feedback is
   usually "the header from B with the sidebar from C", which is the real design.
5. **Combine and iterate.** When the user asks to merge variants ("combine 4 and 5 as 6"),
   add the combination as a new variant and keep the originals until one is locked.
6. **Clean up.** Once a variant wins, rebuild it properly in the real page or route with
   tests and error handling, then remove the other variants and the switcher from the
   branch going to `develop`. For shape C the winning file is the spec the real build
   follows; delete the folder once that build exists.

## Avoid

- Variants that differ only in colour or copy.
- A shared layout component across variants. Shared small pieces are fine; each variant
  must be free to change the layout.
- Variants wired to real mutations. Point them at a stub.
- Promoting prototype code straight to production. It was written without tests or error
  handling.
