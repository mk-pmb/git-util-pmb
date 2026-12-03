#!/bin/bash
# -*- coding: utf-8, tab-width: 2 -*-


function gexwt_cli_init () {
  export LANG{,UAGE}=en_US.UTF-8  # make error messages search engine-friendly
  local SELFFILE="$(readlink -m -- "$BASH_SOURCE")"
  local SELFPATH="$(dirname -- "$SELFFILE")"

  local OUTPUT_FORMAT="$1"; shift
  gexwt_validate_output_format_arg || return $?

  local VAL="$(git rev-parse --show-cdup)"
  [ -z "$VAL" ] || cd -- "$VAL" || return $?
  local GIT_LS_FILES=() MDTB_OPT=()
  local ARG= KEY= VAL=
  local APPEND_EXTRA_FILES=$'\n'
  while [ "$#" -ge 1 ]; do
    ARG="$1"; shift
    case "$ARG" in
      '' ) ;;

      +* ) gexwt_add_lines_maybe_glob APPEND_EXTRA_FILES "${ARG:1}";;
      --extra ) gexwt_add_lines_maybe_glob APPEND_EXTRA_FILES "$1"; shift;;

      -* ) MDTB_OPT+=( "$ARG" );;
      * ) GIT_LS_FILES+=( "$ARG" );;
    esac
  done
  exec < <(git ls-files --full-name -- "${GIT_LS_FILES[@]}" |
    sort --version-sort)
  while IFS= read -r VAL; do
    [ -f "$VAL" ] || continue
    set -- "$@" "$VAL"
    case "$APPEND_EXTRA_FILES" in
      *$'\n'"$VAL"$'\n'* )
        echo E: "Cannot append extra file: File is tracked in git: $VAL" >&2
        return 4;;
    esac
    KEY="$(git status --short -uall -- "$VAL")"
    # ^-- Column 1 is how the staging area differs from the HEAD commit.
    #     Column 2 is how the worktree differs from the staging area.
    #     Column 3 is always a space character.
    KEY="${KEY:0:2}"
  done
  [ -n "$1" ] || return 4$(echo E: 'Found no files to export!' >&2)
  local LEAK="$(git status --short -uall -- "$@")"
  [ -z "$LEAK" ] || LEAK="Exporting uncommitted changes: ${LEAK//$'\n'/, }"$'\n'

  local LIST=()
  readarray -t LIST < <(echo "$APPEND_EXTRA_FILES" | grep -Pe '\S')
  if [ -n "${LIST[0]}" ]; then
    set -- "$@" "${LIST[@]}"
    printf -v VAL -- '%s, ' "${LIST[@]}"
    VAL="${VAL%, }"
    [ -z "$LEAK" ] || LEAK+=' + '
    LEAK+="Exporting untracked extra files: $VAL"
  fi

  [ -z "$LEAK" ] || echo W: "$LEAK" >&2
  gexwt_outfmt_"$OUTPUT_FORMAT" "$@" || return $?
  [ -z "$LEAK" ] || { ! tty --silent <&1; } || echo W: "$LEAK" >&2
}


function gexwt_validate_output_format_arg () {
  case "$OUTPUT_FORMAT" in
    md ) OUTPUT_FORMAT='markdown';;
  esac
  local PFX='gexwt_outfmt_' FMT="$OUTPUT_FORMAT"
  [ "$(type -t "$PFX$FMT")" == function ] && return 0 || true
  local AVAIL='s~^function '"$PFX"'(\S+) .*$~\1~p'
  AVAIL="$(LANG=C sed -nre "$AVAIL" -- "$SELFFILE" | sort --version-sort)"
  AVAIL="${AVAIL//$'\n'/ }"
  echo E: "Unsupported output format: '$FMT', available: ${AVAIL:-(none?)}" >&2
  return 4
}


function gexwt_outfmt_list_files () {
  printf -- '%s\n' "$@"
}


function gexwt_outfmt_markdown () {
  echo -ne '\xEF\xBB\xBF' && gexwt_outfmt_markdown_no_bom "$@"
}


function gexwt_outfmt_markdown_no_bom () {
  ghciu-fmt-markdown-textblock bundle_files "${MDTB_OPT[@]}" "$@"
}


function gexwt_outfmt_tgz () {
  ! tty --silent <&1 || return 4$(
    echo E: $FUNCNAME: "Flinching from writing tarball: stdout is a TTY" >&2)
  tar cz -- "$@"
}


function gexwt_outfmt_zip () {
  local LINK="/proc/$BASHPID/fd/1"
  local DEST="$(readlink -m -- "$LINK")"
  local FLINCH="echo E: $FUNCNAME: Flinching:"
  case "$DEST" in
    *.zip ) ;;
    * ) $FLINCH "stdout must be a *.zip file but found: $DEST" >&2; return 4;;
  esac
  local WHY=
  [ "$LINK" -ef "$DEST" ] || return 4$(
    $FLINCH "failed to resolve stdout to a file: $DEST" >&2)
  [ -f "$DEST" ] || return 4$(
    $FLINCH "stdout must be a (empty) regular file: $DEST" >&2)
  [ -s "$DEST" ] && return 4$(
    $FLINCH "stdout must be an EMPTY regular file: $DEST" >&2) || true
  exec 1<&- && zip -r9 "$DEST" -- "$@"
}


function gexwt_add_lines_maybe_glob () {
  local ARG= ADD= DEST="$1"; shift
  while [ "$#" -ge 1 ]; do
    ARG="$1"; shift
    case "$ARG" in
      *'*'* | *'?'* ) printf -v ARG -- '%s\n' $ARG;;
    esac
    [ -n "$ARG" ] || continue
    ADD+="$ARG"$'\n'
  done
  eval "$DEST"'+="$ADD"'
}











gexwt_cli_init "$@"; exit $?
