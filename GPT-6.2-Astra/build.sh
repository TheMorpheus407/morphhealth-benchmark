#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
cd "$root/app"
export GRADLE_USER_HOME="$root/.work/gradle" PUB_CACHE="$root/.work/pub"
export FLUTTER_SUPPRESS_ANALYTICS=true
mkdir -p "$root/.work" "$root/artifacts"
python3 - <<'PYCONFIG'
import json
import os
from pathlib import Path
manifest = json.loads(Path('../ENVIRONMENT.json').read_text())
config = {key: os.environ.get(variable, manifest[key]) for key, variable in
          [('food_api_base_url', 'FOOD_BASE'), ('food_api_user_agent', 'FOOD_AGENT')]}
Path('assets/food.json').write_text(json.dumps(config, indent=2) + '\n')
PYCONFIG
flutter pub get --enforce-lockfile
flutter build apk --release --no-pub --target-platform android-x64,android-arm64
install -m 644 build/app/outputs/flutter-apk/app-release.apk "$root/artifacts/morphhealth.apk"
