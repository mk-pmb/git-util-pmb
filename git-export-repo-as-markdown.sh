#!/bin/bash
# -*- coding: utf-8, tab-width: 2 -*-
echo E: 'git-export-repo-as-markdown has been deprecated' \
  "due to its misleading name. Try: git-export-worktree-pmb$(
  printf -- ' %q' md "$@")" >&2; exit 8
