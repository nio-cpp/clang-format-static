#!/bin/sh
# Pulls the pinned alpine image by digest from one of the mirrors and prints the reference.
# Anonymous pulls are rate limited and now and then refused: retry, then try the next registry.
set -u
digest=$1
for registry in public.ecr.aws/docker/library docker.io/library; do
  ref="$registry/alpine@$digest"
  for attempt in 1 2 3 4; do
    if docker pull -q "$ref" >/dev/null; then
      echo "$ref"
      exit 0
    fi
    sleep $((attempt * 15))
  done
done
echo "cannot pull alpine@$digest from any registry" >&2
exit 1
