#!/bin/bash

# Generate the actual config from template by reading environment variables passed into `docker run --env-file .env`
envsubst < src/agent_environment/mcp_server_template.json > src/agent_environment/mcp_server_config.json

# Patch osm-mcp-server's find_schools_nearby string-templating bug.
# The education_filters list contains literal '({{bbox}});' strings (not f-strings),
# so query.replace("{bbox}", ...) leaves the outer braces in place and Overpass returns 400.
# Fix: collapse '({{bbox}});' -> '({bbox});' on plain-string lines only — never on f-string
# lines (those open with f' and rely on {{ }} as the escape for literal braces).
OSM_FILE="$(find /root/.local/share/uv/tools/osm-mcp-server -path '*site-packages/osm_mcp_server/server.py' 2>/dev/null | head -1)"
if [ -n "$OSM_FILE" ]; then
    SQ=$(printf '\047')
    if grep -qE "^[[:space:]]+${SQ}[^${SQ}]*\(\{\{bbox\}\}\);${SQ}" "$OSM_FILE"; then
        echo "Patching osm-mcp-server bbox templating at $OSM_FILE"
        sed -i -E "s/^([[:space:]]+)${SQ}([^${SQ}]*)\(\{\{bbox\}\}\);${SQ}/\1${SQ}\2({bbox});${SQ}/" "$OSM_FILE"
        rm -rf "$(dirname "$OSM_FILE")/__pycache__"
    fi
fi

# Optionally start MCP bridges (stdio-to-HTTP) for each server
if [ "$ENABLE_BRIDGES" = "true" ]; then
    echo "Starting MCP bridge servers..."
    uv run python mcp_bridge.py &
    BRIDGE_PID=$!
    # Give bridges time to start
    sleep 5
fi

# Execute the original command
exec "$@"
