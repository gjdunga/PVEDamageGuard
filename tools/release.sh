#!/usr/bin/env bash
#
# release.sh — cut a signed release locally. Never pushes.
#
#     tools/release.sh prepare X.Y.Z   # bump, sign, build dist/, signed commit + signed tag, verify
#     tools/release.sh publish X.Y.Z   # push branch + tag, create a DRAFT GitHub release with dist/*
#
# All signing happens here, on the machine holding the release key; CI never signs.
# Before `prepare`, warm the gpg agent:  echo test | gpg --clearsign
# and add the `## [X.Y.Z]` entry to CHANGELOG.md (prepare refuses without it).
set -euo pipefail

cmd="${1:-}"; VER="${2:-}"
[[ "$cmd" =~ ^(prepare|publish)$ && "$VER" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] \
  || { echo "usage: $0 prepare|publish X.Y.Z" >&2; exit 2; }

cd "$(git rev-parse --show-toplevel)"
TAG="v$VER"
CS=oxide/plugins/PVEDamageGuard.cs
die() { echo "error: $*" >&2; exit 1; }

branch="$(git rev-parse --abbrev-ref HEAD)"
[[ "$branch" == main || "${ALLOW_ANY_BRANCH:-0}" == 1 ]] \
  || die "on '$branch'; release from main (or set ALLOW_ANY_BRANCH=1)"

if [[ "$cmd" == prepare ]]; then
  git diff --quiet && git diff --cached --quiet \
    || die "working tree has uncommitted changes; commit them first so the release commit holds only release files"
  git rev-parse -q --verify "refs/tags/$TAG" >/dev/null && die "tag $TAG already exists"

  # Changelog entry must be written by a human first, and be the top entry.
  top="$(grep -m1 -oE '^## \[[0-9]+\.[0-9]+\.[0-9]+\]' CHANGELOG.md || true)"
  [[ "$top" == "## [$VER]" ]] || die "top CHANGELOG.md heading is '$top', expected '## [$VER]'"

  # Version bump, in lockstep ([Info], manifest.json, .umod.yaml). No-op if already at $VER.
  sed -i -E "s/^(\s*\[Info\(\"[^\"]*\", \"[^\"]*\", \")[0-9]+\.[0-9]+\.[0-9]+(\"\)\])/\1$VER\2/" "$CS"
  sed -i -E "s/^(\s*\"version\": \")[0-9]+\.[0-9]+\.[0-9]+(\",?)$/\1$VER\2/" manifest.json
  sed -i -E "s/^version: [0-9]+\.[0-9]+\.[0-9]+$/version: $VER/" .umod.yaml
  grep -q "\"$VER\")]" "$CS" || die "failed to bump [Info] version in $CS"

  python3 tools/make-listing.py . >/dev/null   # refresh CODEFLING.md
  tools/sign-plugin.sh .                        # oxide/plugins/*.cs.asc (detached, armored)
  python3 tools/check-standard.py .             # must be 0 errors (includes signature check)

  # Artifacts + checksums. Bare file names so `sha256sum -c SHA256SUMS` works on a download.
  rm -rf dist && mkdir dist
  cp "$CS" "$CS.asc" keys/gjdunga.asc dist/
  (cd dist && sha256sum -- * > SHA256SUMS && gpg --batch --yes --clearsign SHA256SUMS)

  git add "$CS" "$CS.asc" manifest.json .umod.yaml CODEFLING.md
  git diff --cached --quiet || git commit -m "Release $TAG"
  git tag -s "$TAG" -m "PVEDamage Guard $TAG"

  # Verify everything before anything leaves this machine.
  git log --show-signature -1
  git tag -v "$TAG"
  gpg --verify dist/SHA256SUMS.asc
  (cd dist && sha256sum -c SHA256SUMS)
  gpg --verify "dist/PVEDamageGuard.cs.asc" "dist/PVEDamageGuard.cs"

  echo
  echo "Prepared $TAG (nothing pushed). Artifacts:"; ls -1 dist
  echo "Next: make publish VERSION=$VER"
else
  git rev-parse -q --verify "refs/tags/$TAG" >/dev/null || die "tag $TAG not found; run prepare first"
  [[ -f dist/SHA256SUMS.asc ]] || die "dist/ missing; run prepare first"
  git tag -v "$TAG"
  gpg --verify dist/SHA256SUMS.asc
  (cd dist && sha256sum -c SHA256SUMS)

  # Release notes = this version's CHANGELOG section.
  notes="$(mktemp)"; trap 'rm -f "$notes"' EXIT
  awk -v h="## [$VER]" 'index($0,h)==1{f=1;next} f&&/^## \[/{exit} f' CHANGELOG.md > "$notes"

  git push origin "$branch"
  git push origin "$TAG"
  gh release create "$TAG" --verify-tag --draft --title "PVE Damage Guard $TAG" \
    --notes-file "$notes" dist/*
  echo "Draft release $TAG created. Review it on GitHub, publish it, and confirm it is marked Latest."
fi
