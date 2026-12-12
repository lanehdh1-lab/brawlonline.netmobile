#!/usr/bin/env bash
# (Run again: the first run was stopped before its emulator test finished.)
# The automatic Android update's merge step (.github/workflows/android-auto-update.yml), run in a checkout of the
# branch to update: what docs/android-releases.md "Keeping up with upstream" does by hand.
#
#   1. Merge upstream Brawl Online (UPSTREAM_REPO main) into this branch.
#   2. Bring EmissaryRecomp up to date: EMISSARY_REPO's master with EMISSARY_UPSTREAM's master merged in, in
#      ./emissary (a merge commit there only when upstream has something new).
#   3. android.lock: appVersion the desktop release (DESKTOP), emissary.commit that EmissaryRecomp commit.
#   4. Commit.
#
# It stops at the first conflict (exit 2: Brawl Online, exit 3: EmissaryRecomp): that update needs a person. Writes
# report.md (what it merged) and, when GITHUB_OUTPUT is set, emissary_sha and changed.
#
#   DESKTOP=0.2.45 UPSTREAM_REPO=sarahkittyy/brawlonline.net EMISSARY_REPO=KittenBrix/EmissaryRecomp \
#     EMISSARY_UPSTREAM=kalomaze/EmissaryRecomp .github/auto-update/update.sh
#
# UPSTREAM_REF, EMISSARY_REF and EMISSARY_UPSTREAM_REF (a branch or a commit; default main, master, master) pin what is
# merged: to merge the commit a desktop release was made from, or to replay an earlier update as a test.
set -euo pipefail
: "${DESKTOP:?desktop version}" "${UPSTREAM_REPO:?}" "${EMISSARY_REPO:?}" "${EMISSARY_UPSTREAM:?}"
[[ "$DESKTOP" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "bad desktop version $DESKTOP" >&2; exit 1; }
report=${REPORT:-report.md}
: >"$report"
report=$(readlink -f "$report")
out=${GITHUB_OUTPUT:-/dev/null}
export GIT_LFS_SKIP_SMUDGE=1
who=(-c user.name="Android auto-update" -c user.email="android-auto-update@users.noreply.github.com")

lock_before=$(jq -c . android.lock)
{
  echo "## Android $DESKTOP, automatically"
  echo
  echo "- branch: $(git rev-parse --abbrev-ref HEAD) at $(git rev-parse --short HEAD), android.lock before: \`$lock_before\`"
} >"$report"

# 1. Brawl Online
git remote remove upstream 2>/dev/null || true
git remote add upstream "https://github.com/$UPSTREAM_REPO.git"
UPSTREAM_REF=${UPSTREAM_REF:-main}
git fetch -q upstream "$UPSTREAM_REF"
up=$(git rev-parse FETCH_HEAD)
behind=$(git rev-list --count HEAD.."$up")
if [ "$behind" = 0 ]; then
  echo "- Brawl Online: already has $UPSTREAM_REPO $UPSTREAM_REF ${up::9}" >>"$report"
elif git "${who[@]}" merge -q --no-ff -m "Merge upstream main ($UPSTREAM_REPO, launcher $DESKTOP) into the Android fork (automatic)" "$up"; then
  echo "- Brawl Online: merged $UPSTREAM_REPO $UPSTREAM_REF ${up::9} ($behind commits), no conflict" >>"$report"
else
  files=$(git diff --name-only --diff-filter=U | tr '\n' ' ')
  git merge --abort || true
  echo "- **Brawl Online: $UPSTREAM_REPO $UPSTREAM_REF ${up::9} conflicts in:** $files" >>"$report"
  echo "::error::upstream main conflicts in: $files"
  exit 2
fi

# 2. EmissaryRecomp
rm -rf emissary
git clone -q --filter=blob:none --branch master "https://github.com/$EMISSARY_REPO.git" emissary
(
  cd emissary
  git checkout -q "${EMISSARY_REF:-master}"
  git remote add upstream "https://github.com/$EMISSARY_UPSTREAM.git"
  git fetch -q upstream "${EMISSARY_UPSTREAM_REF:-master}"
  eu=$(git rev-parse FETCH_HEAD)
  ebehind=$(git rev-list --count HEAD.."$eu")
  if [ "$ebehind" = 0 ]; then
    echo "- EmissaryRecomp: $EMISSARY_REPO $(git rev-parse --short HEAD) already has $EMISSARY_UPSTREAM ${eu::9}" >>"$report"
  elif git "${who[@]}" merge -q --no-ff -m "Merge upstream master ($EMISSARY_UPSTREAM) into the Android fork for $DESKTOP (automatic)" "$eu"; then
    echo "- EmissaryRecomp: merged $EMISSARY_UPSTREAM master ${eu::9} ($ebehind commits) into $EMISSARY_REPO master, no conflict" >>"$report"
  else
    files=$(git diff --name-only --diff-filter=U | tr '\n' ' ')
    git merge --abort || true
    echo "- **EmissaryRecomp: $EMISSARY_UPSTREAM master ${eu::9} conflicts in:** $files" >>"$report"
    echo "::error::EmissaryRecomp's upstream conflicts in: $files"
    exit 3
  fi
  echo "  $(git log -1 --format='%h %s' | cut -c1-140)" >>"$report"
)
esha=$(git -C emissary rev-parse HEAD)
if [ -f emissary/VERSION ]; then
  echo "- EmissaryRecomp version: $(tr -d '[:space:]' <emissary/VERSION)" >>"$report"
fi

# 3. android.lock
jq --arg v "$DESKTOP" --arg c "$esha" '.appVersion = $v | .emissary.commit = $c' android.lock >android.lock.new
mv android.lock.new android.lock
lock_after=$(jq -c . android.lock)
echo "- android.lock after: \`$lock_after\`" >>"$report"

# 4. Commit
changed=false
if ! git diff --quiet android.lock || [ "$behind" != 0 ]; then
  changed=true
fi
if ! git diff --quiet android.lock; then
  git "${who[@]}" commit -q -m "Android: $DESKTOP (desktop's live launcher), EmissaryRecomp ${esha::7} (automatic)" android.lock
fi
echo "- result: $(git rev-parse --short HEAD)" >>"$report"
{
  echo "emissary_sha=$esha"
  echo "changed=$changed"
} >>"$out"
cat "$report"
