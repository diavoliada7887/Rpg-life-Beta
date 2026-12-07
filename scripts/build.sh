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
s=s.replace('</head>','<link rel="stylesheet" href="beta-guide.css"></head>')
s=s.replace('<body>','<body><aside class="beta-strip"><span>Бета · без входа. Прогресс хранится в этом браузере.</span> <button type="button" data-beta-guide-open>Как тестировать</button><button type="button" data-beta-update hidden>Обновить бету</button></aside>')
guide="""<dialog id="betaGuide" aria-labelledby="betaGuideTitle">
  <header><span>RPG LIFE · БЕТА</span><button type="button" class="beta-guide-x" data-beta-guide-close aria-label="Закрыть подсказку">×</button></header>
  <div class="beta-guide-welcome"><h2>Приветствую тебя, тестировщик мира!</h2><img src="assets/rpg/buff-creatures/01-moss-hare.png" width="56" height="56" alt="" aria-hidden="true"></div>
  <p>Весь игромир находится во вкладке <b>«Мир»</b>. Но прежде чем туда отправиться, заработай ресурсы: отметь во вкладке <b>«День»</b> практики, которые ты выполнил в течение дня.</p>
  <p>Тут много интересного. Буду ждать твоего ответа!</p>
  <p class="beta-guide-return">Подсказку можно снова открыть кнопкой <b>«Как тестировать»</b> вверху страницы.</p>
  <h3 id="betaGuideTitle">Вот пример первого маршрута</h3>
  <p>Проверь, как обычное занятие превращается в постройку на карте.</p>
  <ol>
    <li><b>День → Обучение → Развитие навыка.</b> Отметь выполнение. За первую запись по стандартным настройкам получишь <strong>20 золота и 8 мнемокристаллов</strong>.</li>
    <li><b>Мир → Обсерватория Знания → Библиотека.</b> Нажми «Построить» и подтверди стройку. Проверь, что здание появилось, а золото и кристаллы списались.</li>
    <li><b>Проверь карту на телефоне.</b> Нажми «На весь экран», пролистай карту в обе стороны и открой Дом.</li>
  </ol>
  <p class="beta-guide-note">Другие практики дают материалы своих Домов: например, тренировка даёт живокамень, а готовка — древесину. Если что-то неудобно, запиши, что нажал и что увидел.</p>
  <footer><button type="button" data-beta-guide-close>Позже</button><button type="button" class="beta-guide-start" data-beta-guide-day>Перейти в «День»</button></footer>
</dialog><script src="beta-guide.js" defer></script>"""
s=s.replace('</body>',guide+'<script src="beta-demo.js" type="application/x-rpg-bootstrap" defer></script></body>')
p.write_text(s)
for f in ['cloud-session','cloud-save','daily-backup']:(Path('runtime')/(f+'.js')).unlink(missing_ok=True)
p=Path('manifest.webmanifest');m=json.loads(p.read_text());m.update(id='./',start_url='./',scope='./',name='RPG Life · Бета',short_name='RPG Life Бета')
for icon in m['icons']:icon['src']=icon['src'].removeprefix('/RPG-Life/')
p.write_text(json.dumps(m,ensure_ascii=False,indent=2)+'\n')
PY
cat >beta-guide.css <<'GUIDE_CSS'
.beta-strip{display:flex;flex-wrap:wrap;justify-content:center;align-items:center;gap:4px 12px;padding:4px 12px;background:#392a44;color:#fff;text-align:center;font:600 .8rem/1.35 system-ui}
.beta-strip button{border:0;background:transparent;color:#ffe4ae;text-decoration:underline;text-underline-offset:.2em;padding:8px;min-height:44px;font-weight:700}
#betaGuide{box-sizing:border-box;width:min(560px,calc(100% - 24px));max-height:calc(100dvh - 26px);padding:clamp(14px,4vw,25px);overflow:auto;border:1px solid #7d693f;border-radius:20px;background:#fff9ef;color:#30223b;box-shadow:0 12px 50px #16121b80;font:400 .94rem/1.4 system-ui}
#betaGuide::backdrop{background:#21162bb9}
#betaGuide header{display:flex;align-items:center;justify-content:space-between;font-size:.73rem;font-weight:800;letter-spacing:.1em;color:#634d72}
#betaGuide h2{margin:.05em 0 .35em;font:700 1.5rem Georgia,serif;color:#34213e}
#betaGuide .beta-guide-welcome{display:grid;grid-template-columns:minmax(0,1fr) clamp(42px,13vw,56px);align-items:center;gap:8px;margin:.1rem 0 .4rem}
#betaGuide .beta-guide-welcome h2{margin:0}
#betaGuide .beta-guide-welcome img{width:100%;height:auto;object-fit:contain;image-rendering:pixelated}
#betaGuide h3{margin:.85em 0 .25em;font:700 1.13rem Georgia,serif;color:#34213e}
#betaGuide p{margin:.4em 0 .65em}
#betaGuide ol{padding-left:1.55em;margin:.75em 0}
#betaGuide li{margin:.5em 0;padding-left:.2em}
#betaGuide strong{color:#59336d}
#betaGuide .beta-guide-return{font-size:.84rem;color:#59476a}
#betaGuide .beta-guide-note{padding:9px 10px;background:#f0e7f2;border-radius:10px;font-size:.84rem}
#betaGuide footer{display:flex;flex-wrap:wrap;justify-content:flex-end;gap:6px;margin-top:12px}
#betaGuide button{border:1px solid #c8b8d2;border-radius:10px;min-height:44px;padding:4px 11px;background:#f6edf9;color:#4f375f;font-weight:700}
#betaGuide button.beta-guide-x{min-width:44px;font-size:1.3rem}
#betaGuide button.beta-guide-start{background:#684982;color:#fff;border-color:#684982}
GUIDE_CSS
cat >beta-guide.js <<'GUIDE_JS'
(() => {
  const dialog=document.querySelector('#betaGuide'),shell=document.querySelector('.app-shell');
  const opener=document.querySelector('[data-beta-guide-open]');
  if(!dialog||!shell||!opener)return;
  const update=document.querySelector('[data-beta-update]');
  const oldWorker=navigator.serviceWorker?.controller;
  navigator.serviceWorker?.addEventListener('controllerchange',()=>{
    if(oldWorker&&oldWorker!==navigator.serviceWorker.controller&&update)update.hidden=false;
  });
  update?.addEventListener('click',()=>location.reload());
  const seen='rpg-life-pages-beta-guide-v2';
  const whenReady=()=>!shell.hidden&&!shell.inert;
  const show=()=>{if(whenReady()&&!dialog.open)dialog.showModal();};
  opener.addEventListener('click',show);
  dialog.querySelectorAll('[data-beta-guide-close]').forEach(button=>button.addEventListener('click',()=>dialog.close()));
  dialog.querySelector('[data-beta-guide-day]').addEventListener('click',()=>{
    dialog.close();
    const day=shell.querySelector('.top-tabs [data-nav=today]');
    day?.click();
    const practice=shell.querySelector('[data-practice=skill]');
    const group=practice?.closest('details');
    if(group)group.open=true;
    if(practice){practice.scrollIntoView({block:'center'});practice.focus({preventScroll:true});}
    else day?.focus();
  });
  dialog.addEventListener('close',()=>{try{localStorage.setItem(seen,'1');}catch{}});
  try{if(localStorage.getItem(seen))return;}catch{}
  const ready=()=>{
    if(dialog.open){observer.disconnect();return;}
    if(!whenReady()||document.querySelector('dialog[open]'))return;
    observer.disconnect();
    show();
  };
  const observer=new MutationObserver(ready);
  observer.observe(document.body,{subtree:true,attributes:true,childList:true,attributeFilter:['hidden','inert','open']});
  ready();
})();
GUIDE_JS
cat >beta-demo.js <<'BETA_DEMO'
(() => {
  const marker='rpg-life-pages-beta-arena-examples-v1';
  if(localStorage.getItem(marker))return;
  const label=s=>String(s||'').trim().toLocaleLowerCase('ru-RU');
  const flag=(id,title)=>({id,label:title,done:false});
  const boss=(id,title,rank,notes)=>({
    id:'beta-arena-'+id,run:1,title,rank,status:'active',rewardGold:0,rewardDiamonds:1,
    victoryHistory:[],stages:[],microtasks:[],
    final:notes.map((title,i)=>flag(id+'-'+i,title)),
    note:'Пример для беты. Можно отметить шаги понарошку, чтобы проверить победу и сундук.'
  });
  const fixtures=[
    boss('curtains','Постирать шторы','gray',['Постирать и развесить шторы']),
    boss('kitchen','Доделать ремонт на кухне','purple',['Закрыть оставшиеся работы','Убрать после ремонта']),
    boss('coursework','Написать курсовую','gold',['Собрать черновик','Проверить текст и оформление','Сдать курсовую'])
  ];
  const gnaw={id:'beta-arena-tray',title:'Помыть противень',done:false,createdAt:new Date().toISOString(),
    rewardGold:3,note:'Маленькое дело для проверки награды.'};
  const bosses=state.bosses||[],gryzliki=state.gryzliki||[];
  const missing=(rows,item)=>!rows.some(x=>x.id===item.id||label(x.title)===label(item.title));
  const add=fixtures.filter(item=>missing(bosses,item));
  const addGnaw=missing(gryzliki,gnaw);
  if(add.length||addGnaw){
    writeRpgSnapshot({...state,bosses:[...bosses,...add],gryzliki:addGnaw?[...gryzliki,gnaw]:gryzliki});
  }
  localStorage.setItem(marker,'1');
  if(add.length||addGnaw)render();
})();
BETA_DEMO
mkdir -p scripts
cp "$src/scripts/refresh-shell.cjs" scripts/
node scripts/refresh-shell.cjs
rm -r scripts
sed -i "s/rpg-life-/rpg-life-pages-beta-/g" sw.js
touch .nojekyll
if grep -R -i -E 'rpg-qa\.invalid|\.supabase\.co|cdn\.jsdelivr\.net/npm/@supabase|workers\.dev' --include='*.js' --include='*.html' .; then echo 'Cloud references remain'; exit 1; fi

