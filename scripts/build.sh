#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
commit=e6f7104c7b4cc860b436ce57dd025078c415da0f
src="$(mktemp -d)"
trap 'rm -rf "$src"' EXIT
if [ "$#" = 1 ]; then
  git -C "$1" archive 8366a54 | tar -xf - -C "$src"
else
  curl -fsSL --retry 3 "https://codeload.github.com/diavoliada7887/RPG-Life/tar.gz/$commit" | tar -xz --strip-components=1 -C "$src"
fi
patch -d "$src" -p1 < patches/mobile-world.patch
mkdir -p dist
for f in app.js calorie-bank.js rpg-simple-bank.js index.html recovery.html sw.js theme.css screens.css screens-and-responsive.css manifest.webmanifest icon.svg icon-192.svg icon-512.svg assets game runtime; do
  cp -a "$src/$f" dist/
done
cd dist
python3 - <<'PY'
from pathlib import Path
import json,re
for file in [Path('app.js'),*Path('runtime').glob('*.js'),*Path('game').glob('*.js'),Path('recovery.html')]:
    source=file.read_text().replace('rpg-life-', 'rpg-life-pages-beta-')
    if file.name=='local-restore.js':
        source=re.sub(r"win\.RPG_LIFE_RESTORE_IMAGE_ORIGINS \|\| \['https://[^']+'\]",'win.RPG_LIFE_RESTORE_IMAGE_ORIGINS || []',source)
    file.write_text(source)
p=Path('index.html'); s=p.read_text()
s=re.sub(r'^.*<script src="runtime/(?:cloud-session|cloud-save|daily-backup)\.js[^\n]*\n','',s,flags=re.M)
s=s.replace('<head>',"""<head>
  <meta http-equiv="Content-Security-Policy" content="default-src 'self'; connect-src 'self'; script-src 'self'; worker-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; media-src 'self' data: blob:; object-src 'none'; base-uri 'none'; form-action 'none'">""")
s=s.replace('<title>RPG Life</title>','<title>RPG Life · Бета</title>')
s=re.sub(r'(<body[^>]*>)',r'\1<aside style="padding:.45rem 1rem;text-align:center;background:#392a44;color:#fff;font:600 .85rem system-ui">Бета · без входа. Прогресс хранится в этом браузере. Для переноса создай резервную копию JSON.</aside>',s,count=1)
p.write_text(s)
for f in ['cloud-session','cloud-save','daily-backup']:(Path('runtime')/(f+'.js')).unlink(missing_ok=True)
p=Path('manifest.webmanifest');m=json.loads(p.read_text());m.update(id='./',start_url='./',scope='./',name='RPG Life · Бета',short_name='RPG Life Бета')
for icon in m['icons']:icon['src']=icon['src'].removeprefix('/RPG-Life/')
p.write_text(json.dumps(m,ensure_ascii=False,indent=2)+'\n')
PY
mkdir -p scripts
cp "$src/scripts/refresh-shell.cjs" scripts/
node scripts/refresh-shell.cjs
rm -r scripts
sed -i "s/rpg-life-/rpg-life-pages-beta-/g" sw.js
touch .nojekyll
if grep -R -i -E 'rpg-qa\.invalid|\.supabase\.co|cdn\.jsdelivr\.net/npm/@supabase|workers\.dev' --include='*.js' --include='*.html' .; then echo 'Cloud references remain'; exit 1; fi
