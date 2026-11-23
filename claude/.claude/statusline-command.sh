#!/bin/bash
# Statusline: cwd | branch | model (effort) | context usage

# One jq pass for all fields, joined with \x1f: read on a whitespace IFS
# would collapse empty fields and shift everything after them.
IFS=$'\x1f' read -r cwd model effort pct tokens < <(
    jq -r '
        def fmt: if . >= 1000000 then "\(. / 100000 | floor / 10)M"
                 elif . >= 1000 then "\(. / 1000 | floor)k"
                 else "\(.)" end;
        (.context_window // {}) as $c |
        (($c.current_usage // {}) | (.input_tokens // 0)
            + (.cache_creation_input_tokens // 0)
            + (.cache_read_input_tokens // 0)) as $used |
        [
            .workspace.current_dir // "unknown",
            .model.display_name // "Unknown",
            .effort.level // "",
            (if   $c.remaining_percentage then 100 - ($c.remaining_percentage | floor)
             elif $c.used_percentage      then $c.used_percentage | floor
             else "" end),
            (if $used > 0 and ($c.context_window_size // 0) > 0
             then " (\($used | fmt)/\($c.context_window_size | fmt))"
             else "" end)
        ] | map(tostring) | join("\u001f")'
)

# Branch, repo root, and cwd-relative-to-root in one git call
# (line order matches flag order; --show-prefix sidesteps symlinked cwds)
{ read -r branch; read -r top; read -r prefix; } < <(
    cd "$cwd" 2>/dev/null && git --no-optional-locks rev-parse --abbrev-ref HEAD --show-toplevel --show-prefix 2>/dev/null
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
SEP='|'

seg=("$BLUE$dir$R")
[ -n "$branch" ] && seg+=("$CYAN$branch$R")
[ -n "$effort" ] && effort=" $DIM($effort)$R"
seg+=("$GRAY$model$R$effort")

if [ -n "$pct" ]; then
    if   [ "$pct" -lt 50 ]; then color=$'\033[32m'
    elif [ "$pct" -lt 80 ]; then color=$'\033[33m'
    else                         color=$'\033[31m'
    fi
    seg+=("$color$pct%$tokens$R")
fi

printf '%s' "${seg[0]}"
for s in "${seg[@]:1}"; do printf '%s' " $DIM$SEP$R $s"; done
