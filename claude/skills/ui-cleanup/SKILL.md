---
name: ui-cleanup
description: Rules that keep an interface from looking generic or AI-generated, plus a review of existing screens against them. Covers decoration, copy, hierarchy, alignment, tables, loading and error states. Use when building, restyling, reviewing or cleaning up a screen, or when the user says a UI looks sloppy, templated, cluttered, misaligned or inconsistent. For motion use the animation skills.
---

# UI cleanup

Remove what isn't useful, keep the rest consistent, and make it fit the product.

Building or restyling: apply the rules below as you write, then look at the result and delete once more.
Reviewing or cleaning up: read [review.md](review.md) first. It reports without editing unless the user asked for fixes.

What the user chose wins, then the project's own design rules, then this file. Mention a conflict, don't override it. Never remove information, a feature or an accessible name to look cleaner. Propose it.

## Decoration

- No colored stripe on the left of rows or cards. Fine when the color is a real key, like a calendar's.
- No gradients, glows or colored shadows. Fine as a mask that hints at more to scroll.
- No grid lines or dots behind a page. Fine on a canvas or chart.
- Color means one thing: selected, urgent, wrong. Icons, tags and subtitles are neutral. Fine when color is the data.
- Icons come from one set with one size and stroke. No emoji as icons, no sparkle icon for AI features, no icon that only decorates.
- Group with space and a heading. Use the fewest borders possible and never nest them. A dense table may keep its rules.
- A pulsing dot shows only real state that updates.
- Take colors and type from the subject. Cream with a serif and terracotta, or untouched Inter and Lucide, are defaults. Fine when it is the brand's look, or a system font in a native-feeling app.
- Use a real photo or an empty space that offers to add one, never a generated stand-in.
- Monospace is only for code, commands and IDs.

## Words

- Delete text nobody needs in order to act. A field has one label, with no helper line that repeats it. Keep help that prevents a common mistake, and put secondary detail in a tooltip that also works by keyboard and touch.
- Headings name the thing: Storage, Backups. No slogans, greetings, hype words or "X, not Y".
- No pill or small label above a heading, no all caps, no 01/02/03 unless they are ordered steps.
- Buttons say verb plus object: "Send invite", not "Submit". No arrow after the words. Cancel and Close are fine, and so is a chevron on a row or an external-link mark.
- Use the customer's words, one term per concept. No device IDs, error codes or internal names, unless the readers are experts and the term is theirs.
- An error says what happened, marks the field at fault and always offers the way out, not-found screens included: "This photo is over 10 MB", then "Choose another photo". Cause unknown: say what is safe.
- Never invent stats or testimonials.
- Show each fact once per page, and write dates, money and units one way everywhere.
- Facts people compare, like price or date, get their own column or line. A short pair joined by a dot is fine while it reads easily.
- No decorative characters such as pilcrows or section signs.

## Hierarchy

- Each view has one filled button and one strong anchor made of real content. Lists, settings and forms need no anchor.
- The main content comes first, above the fold on a 14-inch laptop.
- Cut stats, counts, timestamps and filters the user can't act on. Keep a filter that is how people find things.
- Badge only the exceptions. Fine on every row when people scan for that status.
- Use three or four font sizes, then weight and color. Inputs on phones stay at 16px or more, or iOS zooms in.
- Put a control next to what it changes, not in a "Quick actions" box. Fine when it acts on the whole page or a selection.
- Use one component for one kind of job, and reuse the project's existing one.
- Show well-known brands as official logos with an accessible name. Add the text name when the logo isn't widely known.
- Hide a section that doesn't apply. An empty state says what the user will get and how to add the first item.
- Promotional UI may use color and repeat its button. Don't hide locked features.

## Alignment

- Each column has one left edge and one right edge, with zero difference. Stacked blocks share them, so a form above a table lines up with its columns.
- Every page uses the same container width, side margins, title size and place, row height and button shape.
- Take gaps from a short scale (4, 8, 12, 16, 24, 32): small inside a pair, medium between items, large between groups.
- Put padding on the parent, not on each child.
- Inner radius is the outer radius minus the gap. If the gap is wider than the outer radius, use one small radius.
- Give text the width before wrapping or truncating it. Move or shrink the control beside it. Keep long prose under about 80 characters a line.

## Tables

- Numbers align right with equal decimals and `font-variant-numeric: tabular-nums`. Phone and order numbers are names, so they align left.
- Size columns to content and give the spare width to one, without pushing a row's action far from its value.
- Names, dates, amounts and statuses don't wrap. Widen the column, or truncate and keep the full value reachable.
- Editable cells look like text with a caret, and get their border on hover and focus.
- Routine delete buttons in rows stay neutral. Red belongs to the final step.

## Behavior

- The whole row or card opens the item, controls inside still work, and it is reachable by keyboard. Show a cue before hover, and a quiet fill on hover for devices that have it.
- No dialog on top of a dialog. Do the step in place.
- Prefer undo for risky actions. Confirm only what can't be undone, and name what will be lost.
- Reserve space for what is sure to come, and for hover and selected states. Never change font weight on selection. What may never come takes no space.
- Show one placeholder shaped like the content, then the content. The empty state appears only after loading ends.
- No success message for what the user just saw happen. Fine when the result is out of sight, can be undone or failed.
- No fade-in on scroll. Motion answers something the person did.
- Tabs, filters and search live in the URL, survive reload and work with Back. Never put private text there. Native apps remember the last view.
- Cap long lists with "Show more". Inner scrollbars are thin and don't push content sideways.

## Access

- Everything clickable works by keyboard, in reading order, with a visible focus ring. A dialog takes focus, closes on Escape and gives focus back.
- Tap targets are at least 24 by 24px, and 44 by 44px for main controls on phones. Don't shrink them to make a row fit.
- Text contrast is at least 4.5:1, or 3:1 for large text, placeholders included.
- Every field keeps a visible label after the user types. A placeholder is not a label.
- Controls never cover content people came to see, such as arrows over a photo.

## Before you finish

Apply the change to sibling screens, or name the ones you left. After removing UI, remove the code, styles and queries only it used.
