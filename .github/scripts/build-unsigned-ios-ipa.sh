#!/usr/bin/env bash
set -euo pipefail

repo_root="${GITHUB_WORKSPACE:?GITHUB_WORKSPACE is required}"
runner_temp="${RUNNER_TEMP:?RUNNER_TEMP is required}"
godot_bin="${GODOT_BIN:?GODOT_BIN is required}"
project_source="$repo_root/frostbound"
if [[ ! -f "$project_source/project.godot" ]]; then
  project_source="$repo_root"
fi
if [[ ! -f "$project_source/project.godot" ]]; then
  echo "Could not find project.godot under $repo_root or $repo_root/frostbound" >&2
  exit 1
fi

project_dir="$runner_temp/frostbound-ios-project"
export_dir="$runner_temp/frostbound-ios-export"
derived_dir="$runner_temp/frostbound-ios-derived"
ipa_stage="$runner_temp/frostbound-ipa-stage"
export_path="$export_dir/FrostboundTrailkeeper.ipa"
ipa_path="$runner_temp/FrostboundTrailkeeper-unsigned.ipa"

rm -rf "$project_dir" "$export_dir" "$derived_dir" "$ipa_stage"
mkdir -p "$project_dir" "$export_dir"
rsync -a \
  --exclude='/.git/' \
  --exclude='/.godot/' \
  --exclude='/artifacts/' \
  --exclude='/builds/' \
  "$project_source/" "$project_dir/"

# The iOS exporter requires an app icon. Keep the build icon in CI and add
# it only to the disposable project copy.
cp "$repo_root/.github/assets/ios-icon.png" "$project_dir/ci-ios-icon.png"

# Godot requires mobile texture imports for iOS. Apply the setting only to
# the disposable CI copy, before the editor imports any resources.
python3 - "$project_dir/project.godot" <<'PY'
from pathlib import Path
import re
import sys

path = Path(sys.argv[1])
config = path.read_text(encoding="utf-8")
setting = "textures/vram_compression/import_etc2_astc"
pattern = rf"^{re.escape(setting)}\s*=.*$"
if re.search(pattern, config, re.MULTILINE):
    config = re.sub(pattern, f"{setting}=true", config, count=1, flags=re.MULTILINE)
else:
    if "[rendering]\n" not in config:
        raise SystemExit("Missing [rendering] section in project.godot")
    config = config.replace("[rendering]\n", f"[rendering]\n{setting}=true\n", 1)
icon_setting = 'config/icon="res://ci-ios-icon.png"'
if re.search(r"^config/icon\s*=.*$", config, re.MULTILINE):
    config = re.sub(r"^config/icon\s*=.*$", icon_setting, config, count=1, flags=re.MULTILINE)
else:
    if "[application]\n" not in config:
        raise SystemExit("Missing [application] section in project.godot")
    config = config.replace("[application]\n", f"[application]\n{icon_setting}\n", 1)
path.write_text(config, encoding="utf-8")
PY

preset_file="$project_dir/export_presets.cfg"
if [[ ! -f "$preset_file" ]]; then
  : > "$preset_file"
fi
preset_index="$(python3 - "$preset_file" <<'PY'
import re
import sys

text = open(sys.argv[1], encoding="utf-8").read()
indices = [int(value) for value in re.findall(r"^\[preset\.(\d+)\]$", text, re.MULTILINE)]
print(max(indices, default=-1) + 1)
PY
)"

cat >> "$preset_file" <<PRESET

[preset.$preset_index]
name="iOS CI Unsigned"
platform="iOS"
runnable=false
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter="artifacts/*,tests/*,builds/*"
export_path="$export_path"
encryption_include_filters=""
encryption_exclude_filters=""
encrypt_pck=false
encrypt_directory=false

[preset.$preset_index.options]
custom_template/debug=""
custom_template/release=""
application/app_store_team_id="0000000000"
application/bundle_identifier="com.frostbound.trailkeeper"
application/export_project_only=true
icons/icon_1024x1024="res://ci-ios-icon.png"
icons/app_store_1024x1024="res://ci-ios-icon.png"
architectures/arm64=true
PRESET

"$godot_bin" --headless --editor --path "$project_dir" --import
"$godot_bin" --headless --path "$project_dir" --export-release "iOS CI Unsigned" "$export_path"

xcode_project="$(find "$export_dir" -type d -name '*.xcodeproj' -print -quit)"
if [[ -z "$xcode_project" ]]; then
  echo "Godot did not create an Xcode project in $export_dir" >&2
  find "$export_dir" -print >&2
  exit 1
fi

scheme="$(xcodebuild -list -json -project "$xcode_project" | python3 -c '
import json
import sys

data = json.load(sys.stdin)
schemes = data.get("project", {}).get("schemes", [])
if not schemes:
    raise SystemExit("Xcode project has no build schemes")
print(schemes[0])
')"

xcodebuild \
  -project "$xcode_project" \
  -scheme "$scheme" \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$derived_dir" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY='' \
  build

app_path="$(find "$derived_dir/Build/Products/Release-iphoneos" -type d -name '*.app' -print -quit)"
if [[ -z "$app_path" ]]; then
  echo "Xcode did not produce an iOS app bundle" >&2
  find "$derived_dir/Build/Products" -print >&2 || true
  exit 1
fi
if [[ -d "$app_path/_CodeSignature" || -f "$app_path/embedded.mobileprovision" ]]; then
  echo "The app unexpectedly contains signing material; refusing to label it unsigned." >&2
  exit 1
fi

mkdir -p "$ipa_stage/Payload"
ditto "$app_path" "$ipa_stage/Payload/$(basename "$app_path")"
rm -f "$ipa_path"
(cd "$ipa_stage" && /usr/bin/zip -q -r "$ipa_path" Payload)
test -s "$ipa_path"
unzip -t "$ipa_path"
unzip -l "$ipa_path" | grep -E 'Payload/[^/]+\.app/Info\.plist$'
echo "Created unsigned IPA: $ipa_path"
