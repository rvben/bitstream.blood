#!/bin/sh
# Only the example and the Core Media test need standard output.
set -eu
cd "$(dirname "$0")/.."
awk '
    FILENAME ~ /_tests[.]blood$/ { next }
    {
        sub(/\/\/.*/, "")
        if (/std[.](sys|os|perf|tasks|sync|Unsafe|ffi|crypto)([^A-Za-z0-9_]|$)|extern service|ffi:|Dep[[:space:]]*\{/) {
            print FILENAME ":" FNR ": unexpected dependency or system access"
            failed = 1
        }
    }
    END { exit failed }
' ./*.blood
