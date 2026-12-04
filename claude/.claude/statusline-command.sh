#!/bin/bash
# Statusline: cwd | branch | model (effort) | ctx tokens/window | ac percent

# One jq pass for all fields, joined with \x1f: read on a whitespace IFS
# would collapse empty fields and shift everything after them. Fields jq
# leaves off the end (no usage yet, auto-compact off) read as empty.
IFS=$'\x1f' read -r cwd model effort ctx_pct ctx ac_pct < <(
    jq -r '
        def fmt: if . >= 1000000 then "\(. / 100000 | floor / 10)M"
                 elif . >= 1000 then "\(. / 1000 | floor)k"
                 else "\(.)" end;
        # ctx is input tokens over the model context window. ac is
        # used_percentage, which Claude Code measures against the auto-compact
        # window (https://code.claude.com/docs/en/statusline). With auto-compact
        # off the two are equal, so ac is dropped.
        .context_window as $c |
        ($c.total_input_tokens // 0) as $used |
        ($c.context_window_size // 0) as $size |
        [.workspace.current_dir // "unknown",
         (.model.display_name // "unknown" | ascii_downcase),
         .effort.level // ""]
        + if $used > 0 and $size > 0 then
              ($used * 100 / $size | round) as $ctx_pct |
              [$ctx_pct, "\($used | fmt)/\($size | fmt)",
               ($c.used_percentage | values | select(. != $ctx_pct))]
          else [] end
        | map(tostring) | join("\u001f")'
)

# Branch, repo root, and cwd-relative-to-root in one git call
# (line order matches flag order; --show-prefix sidesteps symlinked cwds)
{ read -r branch; read -r top; read -r prefix; } < <(
    cd "$cwd" 2>/dev/null &&
        git --no-optional-locks rev-parse --abbrev-ref HEAD --show-toplevel --show-prefix 2>/dev/null
)

# In a repo, anchor the path at the repo name; otherwise tilde-shorten.
if [ -n "$top" ]; then
    dir="${top##*/}/$prefix"
    dir="${dir%/}"
    keep=1 # repo name alone is anchor enough
else
    dir="${cwd/#$HOME/\~}"
    keep=2 # bare ~ isn't; keep one dir after it
fi
dir=$(tr '[:upper:]' '[:lower:]' <<< "$dir")

# Long paths: shrink the dir after ~ to three chars (~/dev../) and elide the
# middle, keeping the anchor and the last two components.
if [ ${#dir} -gt 30 ]; then
    IFS=/ read -r -a parts <<< "$dir"
    n=${#parts[@]}
    [ "${parts[0]}" = '~' ] && [ ${#parts[1]} -gt 5 ] && parts[1]="${parts[1]:0:3}.."
    [ "$n" -gt $((keep + 2)) ] && parts=("${parts[@]:0:keep}" '…' "${parts[@]:n-2}")
    dir=$(IFS=/; printf '%s' "${parts[*]}")
fi

model=${model% (*)} # drop suffixes like "(1M context)"

R=$'\033[0m' DIM=$'\033[2m' BLUE=$'\033[94m' CYAN=$'\033[96m' GRAY=$'\033[37m'
GREEN=$'\033[32m' YELLOW=$'\033[33m' RED=$'\033[31m'

pct_color() {
    if   [ "$1" -lt 50 ]; then printf '%s' "$GREEN"
    elif [ "$1" -lt 80 ]; then printf '%s' "$YELLOW"
    else                       printf '%s' "$RED"
    fi
}

seg=("$BLUE$dir$R")
[ -n "$branch" ] && seg+=("$CYAN$branch$R")
seg+=("$GRAY$model$R${effort:+ $DIM($effort)$R}")
[ -n "$ctx" ] && seg+=("${DIM}ctx$R $(pct_color "$ctx_pct")$ctx$R")
[ -n "$ac_pct" ] && seg+=("${DIM}ac$R $(pct_color "$ac_pct")$ac_pct%$R")

printf '%s' "${seg[0]}"
for s in "${seg[@]:1}"; do printf '%s' " $DIM|$R $s"; done
