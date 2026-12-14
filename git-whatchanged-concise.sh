#!/bin/bash
# -*- coding: utf-8, tab-width: 2 -*-
set -o errexit -o pipefail
exec < <(git whatchanged --date=iso --pretty=format:$'%ad %h %s' "$@")
exec < <(sed -nrf <(echo '
  s~\f~~g
  /^[0-9]/{s~^(\S+ \S+) \S+ (\S+) ~\2\t\1\t~p}
  s~^:(\S+ \S+) (\S+ \S+) (\S+)\s+~\t\1\t\2\t\f\3\t~p
  ') )
exec < <(sed -rf <(echo '
  /^\s/{
    s~^(\s*)(\S.*\t)~\1\x1B[2m\2~
    s~\t\f(D)\t~\x1B[0m\t\x1B[31m\1\t~
    s~\t\f(A)\t~\x1B[0m\t\x1B[32m\1\t~
    s~\t\f(M)\t~\x1B[0m\t\x1B[33m\1\t~
    s~$~\x1B[0m~
  }
  ') ) || true
sed -re 's~\f~~g'; exit $?
