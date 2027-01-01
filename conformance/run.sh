#!/bin/bash
# Copyright 2027 The collate contributors
# SPDX-License-Identifier: Apache-2.0

# Makes collate's files, runs CLDR's tests of the root's order, and compares collate with Node.js on every order.
#
#   conformance/run.sh           makes the files of CLDR 49 in conformance/data/files, and compares
#   conformance/run.sh --files   only makes the files
#
# The comparison is made with the data that Node.js has, CLDR 48, so that what differs is the code. It needs the `node` of Node.js with
# ICU 78, which record/record.js checks. DATA names a folder for what is downloaded and made, which takes 30 MB; by default it is
# conformance/data, which git leaves alone.

set -euo pipefail
cd "$(dirname "$(realpath "$0")")"
[ $# = 0 ] || [ "$*" = --files ] || { echo "usage: $0 [--files]" >&2; exit 2; }
data=${DATA:-$PWD/data}
mkdir -p "$data"
../tools/bazel.sh build //make //:conformance
./fetch.sh 49 "$data/cldr-49"
bazel-bin/make/make "$data/cldr-49" languages.txt "$data/files"
[ "$*" != --files ] || exit 0

bazel-bin/conformance root "$data/files" "$data"/cldr-49/common/uca/CollationTest_CLDR_*_SHORT.txt

./fetch.sh 48.2 "$data/cldr-48.2"
bazel-bin/make/make "$data/cldr-48.2" languages.txt "$data/files-48.2" > /dev/null
work=$(mktemp -d)
trap 'rm -r "$work"' EXIT
ls "$data/files-48.2" > "$work/names"
split --number=r/4 "$work/names" "$work/part."
running=()
for part in "$work"/part.??; do
  mapfile -t names < "$part"
  { node record/record.js "$data/cldr-48.2" "${names[@]}" > "$part.recorded" &&
    bazel-bin/conformance recorded "$data/files-48.2" "$part.recorded" > "$part.result"; } &
  running+=($!)
done
failed=0
for process in "${running[@]}"; do
  wait "$process" || failed=1
done
cat "$work"/*.result
exit $failed
