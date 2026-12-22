#!/bin/sh
input=$(cat)

dir=$(printf '%s\n' "$input" | jq -r '.workspace.current_dir // .cwd')
root=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null || echo "$dir")
branch=$(git -C "$dir" branch --show-current 2>/dev/null)

# The diff stat is the slow call in a big repo, so a result is reused for 5 seconds.
cache="${TMPDIR:-/tmp}/claude-statusline-$(printf '%s' "$root" | tr / _)"
now=$(date +%s)
if [ -f "$cache" ] && [ $((now - $(stat -f %m "$cache"))) -lt 5 ]; then
    read -r added removed <"$cache"
elif shortstat=$(git -C "$dir" diff HEAD --shortstat 2>/dev/null); then
    read -r added removed <<EOF
$(printf '%s\n' "$shortstat" |
        awk '{ for (i = 1; i <= NF; i++) { if ($i ~ /^insertion/) a = $(i - 1); if ($i ~ /^deletion/) d = $(i - 1) } } END { print a + 0, d + 0 }')
EOF
    echo "$added $removed" >"$cache"
fi

# used_percentage counts against the auto-compact window, but the input only carries the model window.
compact=$(jq '.autoCompactWindow | numbers' "$HOME/.claude/settings.json" 2>/dev/null)

printf '%s\n' "$input" | jq -r --argjson compact "${compact:-null}" --arg name "$(basename "$root")" --arg branch "$branch" --argjson added "${added:-0}" --argjson removed "${removed:-0}" '
  def tint($code; $text): "\u001b[\($code)m\($text)\u001b[0m";
  def paint($pct; $label; $text):
    tint(1; $label) + " " + (
      if $pct >= 90 then tint(31; $text)
      elif $pct >= 70 then tint(33; $text)
      else $text end);
  def part($n; $unit): if $n > 0 then " \($n)\($unit)" else "" end;
  def span: if . < 3600 then "\(. / 60 | floor)m"
    elif . < 86400 then "\(. / 3600 | floor)h\(part(. % 3600 / 60 | floor; "m"))"
    else "\(. / 86400 | floor)d\(part(. % 86400 / 3600 | floor; "h"))" end;
  def tokens: if . >= 1000000 then "\(. / 100000 | round / 10)M" else "\(. / 1000 | round)K" end;
  def limit($label; $w): if $w.used_percentage == null then empty else
    ($w.used_percentage | round) as $p
    | paint($p; "\($label):"; "\($p)%\(if $w.resets_at then " (\([$w.resets_at - now, 0] | max | floor | span))" else "" end)") end;
  def money: (. * 100 | round) as $c | "$\($c / 100 | floor).\(if $c % 100 < 10 then "0" else "" end)\($c % 100)";

  (.context_window.used_percentage // 0) as $used
  | (.context_window.total_input_tokens // 0) as $tokens
  | (.context_window.context_window_size // 0) as $model
  | ([$model, $compact // $model] | min) as $size
  | (.cost // {}) as $cost
  | [ tint(1; .model.display_name) + (if .effort.level then " " + tint(2; .effort.level) else "" end),
      (tint(36; $name) + (if $branch != "" then " " + tint(32; "⎇ \($branch)") else "" end)),
      limit("5h"; .rate_limits.five_hour // {}),
      limit("7d"; .rate_limits.seven_day // {}),
      paint($used; "ctx:"; "\($tokens | tokens)/\($size | tokens) \($used | floor)%"),
      (tint(94; "\($cost.total_cost_usd // 0 | money) \(($cost.total_duration_ms // 0) / 1000 | floor | span)")
        + (if $added + $removed > 0
          then " \(tint(32; "+\($added)"))/\(tint(31; "-\($removed)"))" else "" end))
    ] | join(tint(2; " | "))'
