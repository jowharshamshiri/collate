#!/bin/bash
# Copyright 2027 The collate contributors
# SPDX-License-Identifier: Apache-2.0

# Puts the files of a version of Unicode CLDR that make/ and the tests read in FOLDER:
#
#   conformance/fetch.sh VERSION FOLDER
#
# VERSION is 49, which collate's orders are made from, or 48.2, which Node.js has, for the comparison with it. The archive, about
# 35 MB, is checked against its SHA-256 and not kept.

set -euo pipefail
[ $# = 2 ] || { echo "usage: $0 VERSION FOLDER" >&2; exit 2; }
case $1 in
  49) sum=78403d8d6fb1fed6e208bf9001bf5be00bb5abfd9f8110dae062bf49309d6a89 ;;
  48.2) sum=d2844f9dbf6124d11a7b047f5381a467902d82a673be3d658f4c0791ffa0b83b ;;
  *) echo "error: $1 is no version that this script knows" >&2; exit 2 ;;
esac
here=$(dirname "$(realpath "$0")")
mkdir -p "$2"
cd "$2"
stamp=$(sha256sum < "$here/fetch.sh")
[ ! -f complete ] || [ "$(cat complete)" != "$stamp" ] || exit 0
rm -f complete

# CLDR_ARCHIVES names a folder that may have the archive already.
archive=cldr-common-$1.zip
if [ -n "${CLDR_ARCHIVES:-}" ] && [ -f "$CLDR_ARCHIVES/$archive" ]; then
  ln -sf "$(realpath "$CLDR_ARCHIVES/$archive")" "$archive"
else
  curl --fail --silent --show-error --location --output "$archive" "https://www.unicode.org/Public/cldr/$1/$archive"
fi
echo "$sum  $archive" | sha256sum --check --quiet
unzip -q -o "$archive" 'common/collation/*.xml' common/uca/FractionalUCA.txt 'common/uca/CollationTest_CLDR_*_SHORT.txt'
rm "$archive"
echo "$stamp" > complete
