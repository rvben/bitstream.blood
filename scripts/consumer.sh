#!/bin/sh
# Fetch the library in a separate package, with an empty package cache.
set -eu
repo=$(cd "$(dirname "$0")/.." && pwd)
blood=$(command -v "$2")
case "$blood" in /*) ;; *) blood=$PWD/$blood ;; esac
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export BLOOD_PKG_CACHE="$work/packages"
mkdir "$work/example"
cd "$work/example"
cp "$repo/example/main.blood" main.blood
case "$1" in
    outside)
        rev=$(cd "$repo" && git rev-parse HEAD)
        cat >package.blood <<EOF
Package {
    name: "example"
    src: "."
    caps: [.Stdio]
    deps: [Dep { name: "bitstream", source: .Git { url: "file://$repo", rev: "$rev" } }]
}
EOF
        BLOOD_PKG_ALLOW_LOCAL=1 "$blood" pkg lock
        ;;
    installed)
        version=$(awk -F'"' '/^    version: / { print $2 }' "$repo/package.blood")
        test -n "$version"
        rev=$(cd "$repo" && git rev-parse "v$version^{commit}")
        line=$(grep '^blood pkg add ' "$repo/README.md")
        test "$line" = "blood pkg add github:rvben/bitstream.blood@v$version --name bitstream"
        printf 'Package {\n    name: "example"\n    src: "."\n    caps: [.Stdio]\n    deps: []\n}\n' >package.blood
        echo "$line"
        "$blood" pkg add "github:rvben/bitstream.blood@v$version" --name bitstream
        ;;
    *) exit 2 ;;
esac
grep -Fq "commit: \"$rev\"" package.lock || { echo "unexpected commit in package.lock" >&2; exit 1; }
"$blood" build example.main -o example --dev
./example >actual
printf '1366x768, keyframe in slot 0\nNext picture uses slot 0\n' >expected
diff -u expected actual
cat actual
echo "Verified bitstream at $rev"
