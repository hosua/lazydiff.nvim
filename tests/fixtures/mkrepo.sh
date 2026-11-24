#!/usr/bin/env bash
# mkfix.sh DIR : throwaway repo with main, feature, staged + unstaged edits
set -e
r=$1; mkdir -p "$r"; cd "$r"
git init -q -b main
g() { git -c user.email=t@t -c user.name=t "$@"; }
mkdir src; printf 'alpha\nbeta\ngamma\n' > src/app.txt; printf 'readme\n' > README.txt
git add .; g commit -q -m "initial commit"
git checkout -q -b feature
printf 'alpha\nbeta changed\ngamma\ndelta\n' > src/app.txt; echo extra > src/new.txt
git add .; g commit -q -m "feature work"
echo "staged line" >> README.txt; git add README.txt
echo "unstaged line" >> src/app.txt
