#!/bin/sh
# Fails when a release tag and the app versions differ, then prints the version.
#   sh .github/release/check-version.sh v0.19.0-rc.1
set -eu

tag="$1"
if ! echo "$tag" | grep -Eq '^v[0-9]+\.[0-9]+\.[0-9]+(-rc\.[0-9]+)?$'; then
  echo "::error::$tag is not a release tag. Use v1.2.3 or v1.2.3-rc.1." >&2
  exit 1
fi

version="${tag#v}"
app_version="${version%%-*}"

failed=0
check() {
  if [ "$2" != "$app_version" ]; then
    echo "::error file=$1::$1 has version $2, but the tag is $tag" >&2
    failed=1
  fi
}

cd "$(dirname "$0")/../.."
for file in server/package.json web/package.json; do
  check "$file" "$(sed -n 's/^  "version": "\(.*\)",$/\1/p' "$file")"
done
check mobile/pubspec.yaml "$(sed -n 's/^version: \(.*\)+[0-9]*$/\1/p' mobile/pubspec.yaml)"

[ "$failed" = 0 ] || exit 1
echo "$version"
