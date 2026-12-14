#!/usr/bin/env bash
#
# coverage-docker.sh — Run the BATS suite under kcov inside a Linux container.
#
# kcov needs Linux. On macOS it builds and runs, then writes an empty report,
# so the coverage step is measured on the CI runner instead. This wrapper runs
# the same step in an image built from the same Ubuntu release and the same
# pinned kcov commit, so a local report matches CI. The image is built once and
# reused on later runs.
#
# Usage: coverage-docker.sh [outdir]
#
#   outdir  Where the report lands (default: <repo>/coverage). The consolidated
#           report is <outdir>/cobertura.xml.
#
# Exit codes:
#   0 — report produced at <outdir>/cobertura.xml
#   1 — Docker is missing, or its daemon does not answer (D001, D002)
#   2 — the image build or the container run failed (see stderr)

set -euo pipefail

readonly IMAGE="my-claude-skills-coverage:local"
readonly ERR_DOCKER="D001"
readonly ERR_DAEMON="D002"

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
outdir="${1:-${repo_root}/coverage}"

if ! command -v docker >/dev/null 2>&1; then
  echo "coverage-docker $ERR_DOCKER error: docker is not on PATH." >&2
  echo "  Install Docker Desktop or another Docker engine, then re-run." >&2
  exit 1
fi
if ! docker info >/dev/null 2>&1; then
  echo "coverage-docker $ERR_DAEMON error: the Docker daemon does not answer." >&2
  echo "  Start Docker Desktop, then re-run." >&2
  exit 1
fi

mkdir -p "$outdir"

# The build context is scripts/ alone, so a large checkout never enters it.
docker build --quiet --tag "$IMAGE" \
  --file "$repo_root/scripts/coverage.Dockerfile" \
  "$repo_root/scripts" >/dev/null || exit 2

# The container runs as the caller, so the report file belongs to the caller,
# and HOME points at its writable /tmp.
docker run --rm \
  --user "$(id -u):$(id -g)" \
  --env HOME=/tmp \
  --volume "$repo_root:/work" \
  --volume "$outdir:/out" \
  --workdir /work \
  "$IMAGE" \
  bash scripts/shell-coverage.sh /out || exit 2
