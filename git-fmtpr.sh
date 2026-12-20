#!/bin/bash
# -*- coding: utf-8, tab-width: 2 -*-
#
# fmtpr = format pull request
#
[ "$#" != 0 ] || set -- 'HEAD@{upstream}..HEAD'
exec git format-patch --stdout "$@"; exit $?
