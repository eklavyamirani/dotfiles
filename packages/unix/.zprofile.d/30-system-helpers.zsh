# Every command you are meant to type yourself is named my-*, so `my-<TAB>`
# finds them and my-help explains them. Each one carries a
# `# my-name: description` comment on the line above it; that comment is
# what my-help prints. Wrappers that shadow a real command (brew, nvim, ls,
# claude, codex) keep the real name -- that is the point of them -- and the
# scripts reapply.sh runs are plumbing, not commands.

# my-help: list the my-* commands and what each does
my-help() {
  local -A desc
  local line name
  for line in ${(f)"$(command grep -hE '^# my-[A-Za-z0-9-]+: ' \
      "$HOME"/.zprofile.d/*.zsh(N) "$HOME"/.local/bin/my-*(N) 2>/dev/null)"}; do
    name=${${line#\# }%%:*}
    desc[$name]=${line#*: }
  done
  # Defined functions, aliases and PATH commands rather than the comments,
  # so a command that lost its comment still shows up instead of vanishing.
  local -aU names=(${(k)functions[(I)my-*]} ${(k)aliases[(I)my-*]} ${(k)commands[(I)my-*]})
  for name in ${(o)names}; do
    printf '%-22s %s\n' "$name" "${desc[$name]:-(no description)}"
  done
}

# my-diskcheck: free space, plus the largest folders and files under a path
my-diskcheck() {
  local target="$HOME"
  local limit=15
  local min_mb=100
  local path_set=0

  while (( $# )); do
    case "$1" in
      --limit)
        shift
        if (( $# == 0 )) || [[ "$1" != <-> ]]; then
          echo "--limit requires a positive integer." >&2
          return 2
        fi
        limit="$1"
        ;;
      --min-mb)
        shift
        if (( $# == 0 )) || [[ "$1" != <-> ]]; then
          echo "--min-mb requires a positive integer." >&2
          return 2
        fi
        min_mb="$1"
        ;;
      --path)
        shift
        if (( $# == 0 )); then
          echo "--path requires a directory." >&2
          return 2
        fi
        target="$1"
        path_set=1
        ;;
      --help|-h)
        echo "Usage: my-diskcheck [limit] [path] [--limit N] [--path PATH] [--min-mb N]"
        echo "Lists the largest folders directly under PATH (default \$HOME) and the"
        echo "largest files anywhere beneath it that are over N MB (default 100)."
        echo "Neither listing crosses into other mounted filesystems."
        return
        ;;
      -*)
        echo "Unknown option: $1" >&2
        return 2
        ;;
      <->)
        limit="$1"
        ;;
      *)
        if (( path_set )); then
          echo "Only one path may be specified." >&2
          return 2
        fi
        target="$1"
        path_set=1
        ;;
    esac
    shift
  done

  if (( limit < 1 )); then
    echo "Limit must be greater than zero." >&2
    return 2
  fi

  if [[ ! -d "$target" ]]; then
    echo "Directory not found: $target" >&2
    return 2
  fi

  # macOS reports the real user-data capacity for the synthesised
  # /System/Volumes/Data volume, not for /; on Linux the root filesystem is
  # the honest answer and that path does not exist at all.
  local storage_volume="/"
  local storage_label="Disk storage"
  if [[ "$OSTYPE" == darwin* ]]; then
    storage_volume="/System/Volumes/Data"
    storage_label="Mac storage"
  fi

  echo "$storage_label:"
  df -h "$storage_volume" | awk 'NR == 1 || NR == 2'

  echo
  echo "Largest folders in $target:"
  du -xhd 1 "$target" 2>/dev/null | sort -hr | head -n "$limit"

  # find -size with an M suffix, -xdev and -exec ... + behave the same in BSD
  # and GNU find, so this needs no OS branch. Avoid -printf: it is GNU-only.
  echo
  echo "Largest files over ${min_mb}M in $target:"
  find "$target" -xdev -type f -size +"${min_mb}"M -exec du -h {} + 2>/dev/null \
    | sort -hr | head -n "$limit"
}
