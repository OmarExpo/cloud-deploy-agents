#!/usr/bin/env bash
# Build and push the image for this commit, or confirm that a rollback image exists.
set -euo pipefail
: "${TF_VAR_registry:?}" "${TF_VAR_project:?}"
[[ "$VERSION" =~ ^[0-9a-f]{40}$ ]] || { echo "version must be a full commit SHA" >&2; exit 1; }

if [[ "$CLOUD" == aws ]]; then
  image="$TF_VAR_registry:$VERSION"
  aws ecr get-login-password | docker login --username AWS --password-stdin "${TF_VAR_registry%%/*}"
else
  image="$TF_VAR_registry/$TF_VAR_project-app:$VERSION"
  az acr login --name "${TF_VAR_registry%%.*}"
fi

if docker manifest inspect "$image" >/dev/null 2>&1; then
  echo "Image already published."
elif [[ -n "$ROLLBACK" ]]; then
  echo "Version not found in the registry: $VERSION" >&2
  exit 1
else
  # Lambda does not accept images with attestations.
  docker buildx build --provenance=false --sbom=false --platform linux/amd64 -t "$image" --push app
fi
