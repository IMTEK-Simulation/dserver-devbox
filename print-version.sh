#! /bin/bash
# Print the version, branch and state of this repository and its submodules.
#
#   Version   'git describe --tags': the release tag, or <tag>-<n>-g<hash>
#             for n commits after it
#   Branch    the checked-out branch, or "(detached)", e.g. on a release tag
#   Dirty     "YES" if tracked files have uncommitted changes
#   Recorded  whether the submodule is on the commit this repository records
#             ("no": run 'git submodule update' to return to it, or commit
#             the new pointer)

REPO_WIDTH=38
VERSION_WIDTH=22
BRANCH_WIDTH=22
DIRTY_WIDTH=5
RECORDED_WIDTH=8

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_NAME=$(basename "$ROOT_DIR")

row() {
    printf "%-${REPO_WIDTH}s | %-${VERSION_WIDTH}s | %-${BRANCH_WIDTH}s | %-${DIRTY_WIDTH}s | %-${RECORDED_WIDTH}s\n" "$@"
}
dashes() {
    printf '%0.s-' $(seq 1 "$1")
}

# Version, branch and dirty state of the repository in directory $1.
describe() {
    VERSION=$(git -C "$1" describe --tags --always 2>/dev/null || echo "N/A")
    BRANCH=$(git -C "$1" branch --show-current 2>/dev/null)
    [ -z "$BRANCH" ] && BRANCH="(detached)"
    # 'git status' refreshes the index first, unlike 'git diff-index', which
    # can miss changes when file timestamps are stale.
    if [ -n "$(git -C "$1" status --porcelain --untracked-files=no 2>/dev/null)" ]; then
        DIRTY="YES"
    else
        DIRTY=""
    fi
}

row "Repository" "Version" "Branch" "Dirty" "Recorded"
printf "%s-+-%s-+-%s-+-%s-+-%s\n" "$(dashes $REPO_WIDTH)" "$(dashes $VERSION_WIDTH)" \
    "$(dashes $BRANCH_WIDTH)" "$(dashes $DIRTY_WIDTH)" "$(dashes $RECORDED_WIDTH)"

# Top-level repository
describe "$ROOT_DIR"
row "$ROOT_NAME" "$VERSION" "$BRANCH" "$DIRTY" ""

# Derive the list of submodules from .gitmodules so every submodule is covered
# automatically (no need to update this script when submodules are added/removed).
SUBMODULES=$(git -C "$ROOT_DIR" config --file .gitmodules --get-regexp '^submodule\..*\.path$' 2>/dev/null | awk '{print $2}')

for repo in $SUBMODULES; do
    # An uninitialized submodule is an empty directory without .git; git commands
    # run there would silently report the top-level repository instead.
    if [ -e "$ROOT_DIR/$repo/.git" ]; then
        describe "$ROOT_DIR/$repo"
        # The commit this repository records for the submodule (in HEAD).
        RECORDED_COMMIT=$(git -C "$ROOT_DIR" rev-parse "HEAD:$repo" 2>/dev/null)
        if [ "$(git -C "$ROOT_DIR/$repo" rev-parse HEAD 2>/dev/null)" = "$RECORDED_COMMIT" ]; then
            RECORDED="yes"
        else
            RECORDED="no"
        fi
        row "$repo" "$VERSION" "$BRANCH" "$DIRTY" "$RECORDED"
    else
        row "$repo" "Not found" "N/A" "" ""
    fi
done
