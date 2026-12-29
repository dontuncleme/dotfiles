# Reviewing existing screens

Default is a report with no edits. Fix only when the user asked for fixes.

1. Open every screen in scope before reading code, at 320px, a common phone width and a laptop width, in light and dark if both exist. Include empty, loading, failed load, filtered to nothing, one item, a failed save and a form with an error. Then use hard data: a list of 10 or more rows, a long name, a long word with no spaces, a broken image, an unknown ID in the address.
2. Put the main screens side by side. Some faults only show between them.
3. Measure with the script below. Numbers that should match and don't are the finding. In every numbered list compare the left edge of the text in rows 9 and 10. Hover each kind of clickable element (button, row, card, photo, icon) and compare its computed styles before and after.
4. Check text contrast in each theme, placeholders and disabled-looking text included: 4.5:1, or 3:1 for text from 24px (bold from 18.66px). Compute it from the rendered colors.
5. Walk each screen by keyboard only: Tab, Enter, Escape, with focus visible at every stop. Measure the clickable area of small controls. Look for controls, bars and toasts that cover content, at every width.
6. Go through SKILL.md in order, rule by rule. Decoration and words come first, so nobody aligns what is about to go. Each section ends with findings or with "checked" and how: the screens, widths and data used. "Edges match" or "no sideways scroll" needs the measurement behind it, hard data included.
7. Run the searches. A hit is a place to look, not a finding.
8. When fixing: delete first, fix the rest, then ask of each element left whether anyone would miss it. Check the same widths and states again, and that no control or accessible name was lost.

If you can't open the screens, say so at the top and mark every finding as read from code only.

## Measure

Run in the page, with the selector set to the siblings you are comparing:

```js
[...document.querySelectorAll('main form > *')].map((el, i, all) => {
  const r = el.getBoundingClientRect();
  const prev = all[i - 1]?.getBoundingClientRect();
  const s = getComputedStyle(el);
  return { el: el.tagName + '.' + el.className, left: r.left, right: r.right,
    gapAbove: prev ? r.top - prev.bottom : null, radius: s.borderRadius, font: s.fontSize };
});
```

Usual causes of uneven gaps: an empty wrapper that still takes part in `gap`, a `min-height` kept for something hidden, paddings from two parents adding up, a 1-2px optical nudge.

## Searches

| Looking for | Search for |
| --- | --- |
| Stripes | `border-left:`, `border-inline-start`, `border-l-` |
| Gradients, glows, grids | `linear-gradient`, `radial-gradient`, `bg-gradient`, `background-clip: text`, `blur-3xl` |
| Default looks | `#F4F1EA`, `#FAF7F2`, `#D97757`, `Inter`, `lucide`, `Sparkles` |
| Too many sizes or corners | distinct `font-size`, `border-radius` and `rounded-` values, counted |
| Capitals | `text-transform: uppercase`, `tracking-wide` |
| Separators and symbols | `·`, `•`, `→`, `\x{2728}` (sparkles, in rg), a spaced `\|`, `.join(' · ')` |
| False steps | `padStart(2`, `01` near an index |
| Vague buttons and errors | `>Submit<`, `>OK<`, `>Confirm<`, `Something went wrong`, `Oops` |
| Greetings | `Good morning`, `Welcome back` |
| Needless messages | `toast.success(`, `successfully` |
| Fade-ins | `whileInView`, `IntersectionObserver`, `data-aos`, `fade-in-up` |
| Loose numbers | amounts in tables without `tabular-nums` |
| Stacked dialogs | each place that opens a dialog, and what may already be open there |
| Lost filters | filter state that never reaches `URLSearchParams` or the router |
| Mixed formats | `toLocaleDateString` options that differ, `min` and `minutes` |

## Report

Sort findings into three levels, by what happens to the user and not by how easy the fix is:

1. Blocks: content or a control can't be read, reached or used, or work is lost. Failed contrast and keyboard access belong here.
2. Slows down: people hesitate, misread, repeat a step or can't tell where they are.
3. Taste: looks generic or uneven, but nobody is held up. One line each, at most five, last.

Dead code is not a UI finding. Put it in one line at the end. A choice the project documents as intended still gets reported when it blocks or slows people down, marked as needing the user's decision.

Inside a level, group by screen. Each finding has the place (`file:line` or the element), what is wrong with the measured value, and the fix.

Then one line per SKILL.md section: the number of findings, or what was checked and how. A rule you did not check goes under not checked, never under fine.

End with what you left alone and why, and what you could not check, such as real devices or states you could not reach.
