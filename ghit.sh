#!/bin/bash
# -*- coding: utf-8, tab-width: 2 -*-
#
# ghit = <g>it <hi>story <t>ree view.
#
# Launch my current favorite git history tree viewer
# with my preferred options and my preferred window icon.


function ghit () {
  export LANG{,UAGE}=en_US.UTF-8  # make error messages search engine-friendly
  local DBGLV="${DEBUGLEVEL:-0}"
  local DBG="echo D: $FUNCNAME:"
  local USI='/usr/share/icons'
  local PNG_ICON="
    $USI/elementary-xfce/categories/48/applications-versioncontrol.png
    "
  for PNG_ICON in $PNG_ICON ''; do
    [ -f "$PNG_ICON" ] && break
  done

  local GG_CMD=(
    gitg
    --standalone
    --all
    )
  [ "$DBGLV" -lt 2 ] || $DBG "fork: ${GG_CMD[*]}" >&2

  ( exec </dev/null &>/dev/null
    exec 4> <(:) # read to see when gitg has quit
    exec "${GG_CMD[@]}"
  ) &
  local GG_PID=$!
  [ "$DBGLV" -lt 2 ] || $DBG "gg_pid='$GG_PID'" >&2
  disown "$GG_PID"

  ghit__fix_gitg_clutter_via_pseudo_remote &

  [ -n "$PNG_ICON" ] || return 3$(echo E: $FUNCNAME: "Found no icon!" >&2)
  local WIN_ID=
  local RETRIES=5
  while [ "$RETRIES" -gt 0 ]; do
    sleep 1s
    WIN_ID="$(wmctrl -xl \
      | sed -nre 's!\s+! !g;s~^(0x\S+) \S+ [Gg]itg.[Gg]itg .*~\1~p')"
    [ "$DBGLV" -lt 2 ] || $DBG "win='$WIN_ID'" >&2
    [ -z "$WIN_ID" ] || break
    (( RETRIES -= 1 ))
  done
  for WIN_ID in $WIN_ID; do
    [ "$DBGLV" -lt 2 ] || $DBG "win='$WIN_ID' icon='$PNG_ICON'" >&2
    xseticon-pmb "$WIN_ID" png "$PNG_ICON"
  done
}


function ghit__fix_gitg_clutter_via_pseudo_remote () {
  # With gitg 3.32.1 and many remotes, your "all branches" tree quickly becomes
  # really cluttered because gitg lacks any useful ignore options for branches
  # or remotes. The only site-based filter it has is to view only a specific
  # remote, your local repo is not a remote, so no way to view just your local
  # branches. However, we can _make_ our local repo _become_ a pseudo remote.
  # The side effect is that in "All branches" view, gitg will now show
  # duplicates of all your local branches, because each local branch now has
  # a twin branch in the pseudo-remote.
  local LRMT_NAME='#.gitg.local_repo'

  # No branches yet => probably no clutter.
  git branch | grep -q . || return 0
  # No remotes yet => probably no clutter.
  git remote | grep -qPe '^\w' || return 0

  # Create/update the pseudo-remote:
  git remote | grep -qxFe "$LRMT_NAME" ||
    git remote add "$LRMT_NAME" . || return $?
  git fetch --quiet -- "$LRMT_NAME" || return $?
  git remote prune -- "$LRMT_NAME" >/dev/null || return $?

  local VAL=
  read -r VAL </proc/"$GG_PID"/fd/4 # wait until gitg quits
  # echo D: "gitg $GG_PID vanished."
  git remote rm "$LRMT_NAME" 2>/dev/null || true
}


ghit "$@"; exit $?
