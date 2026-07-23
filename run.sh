#!/bin/bash
  podman run --rm \
    -p 1984:1984 \
    -p 9001-9020:9001-9020 \
    -p 9021-9040:9021-9040 \
    --env-file .env \
    -e ENABLE_BRIDGES=true \
    agent-environment:latest
