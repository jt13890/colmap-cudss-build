#!/usr/bin/env bash
# Installs this build into ~/colmap-cudss without touching the pixi-global COLMAP.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
dest=${1:-$HOME/colmap-cudss}
pixi=$(command -v pixi || echo "$HOME/.pixi/bin/pixi")
mkdir -p "$dest/bin"
cp "$here/pixi.toml" "$here/pixi.lock" "$dest/"
cp "$here/bin/colmap.real" "$dest/bin/"
"$pixi" install --locked --manifest-path "$dest/pixi.toml"
cat > "$dest/bin/colmap" <<'W'
#!/usr/bin/env bash
dir=$(cd "$(dirname "$0")/.." && pwd)
export LD_LIBRARY_PATH="$dir/.pixi/envs/default/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "$dir/bin/colmap.real" "$@"
W
chmod +x "$dest/bin/colmap" "$dest/bin/colmap.real"
"$dest/bin/colmap" help 2>&1 | head -1
