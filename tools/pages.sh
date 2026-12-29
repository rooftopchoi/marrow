#!/bin/bash
# Puts the browser version online at https://rooftopchoi.github.io/marrow/ : builds it and pushes build/web to the branch gh-pages.
# Your files, your branch and what is staged stay as they are. The page changes a minute or two after the push.
set -e
cd "$(dirname "$0")/.."
node tools/web.mjs
touch build/web/.nojekyll
git fetch -q origin gh-pages 2>/dev/null && old=$(git rev-parse FETCH_HEAD) || old=
export GIT_INDEX_FILE="$(git rev-parse --absolute-git-dir)/pages.index"
rm -f "$GIT_INDEX_FILE"
git --work-tree=build/web add -Af .
tree=$(git write-tree)
rm -f "$GIT_INDEX_FILE"
new=$(git commit-tree "$tree" ${old:+-p $old} -m "Browser version of $(git rev-parse --short HEAD)")
git push origin "$new:refs/heads/gh-pages"
