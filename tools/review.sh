#!/bin/bash
# One review round: errors, controls, rules, AI strength and a fixed set of screenshots. A broken rule, a texture imported the slow way
# or a match that does not repeat from its seed counts as an error.
# usage: tools/review.sh <round-name> <output-dir>      Results are appended to review/history.csv
cd "$(dirname "$0")/.." || exit 1
NAME=${1:?round name}; OUT=${2:?output dir}/$NAME; mkdir -p "$OUT"; START=$SECONDS
godot --headless --path . --import > "$OUT/import.log" 2>&1
shot() { # name, then game options
  local n=$1; shift
  timeout 100 xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --audio-driver Dummy -- shot="$OUT/$n.png" "$@" > "$OUT/$n.log" 2>&1; }
play() { timeout 170 xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --audio-driver Dummy -s tools/play_test.gd -- hero=tamsin seed=3 enemy=normal > "$OUT/controls.log" 2>&1; }
match() { timeout 200 godot --headless --path . -s tools/sim_match.gd -- seed=$2 dawn=$3 dusk=$4 max=45 > "$OUT/match_$1_$2.log" 2>&1; }
rules() { for t in rules_test asset_check "same_match -- n=1 minutes=5"; do set -- $t; timeout 100 godot --headless --path . -s "tools/$1.gd" "${@:2}"; done > "$OUT/rules.log" 2>&1; }
export -f shot play match rules; export OUT
# matches use the processor only; screenshots share the graphics card, so only three run at once
printf '%s\n' "a 401 hard easy" "a 402 hard easy" "a 403 hard easy" "b 401 easy hard" "b 402 easy hard" "b 403 easy hard" "c 404 hard hard" "c 405 hard hard" | xargs -P 8 -L 1 bash -c 'match "$@"' _ &
printf '%s\n' "play" "shot menu quit=1" "shot lane hero=tamsin auto=1 skip=240 wait=3 seed=3 quit=1" "shot ridge hero=ondra auto=1 skip=320 wait=3 seed=5 quit=1" \
  "shot river hero=quill auto=1 skip=330 wait=3 seed=3 at=80,66 zoom=32 quit=1" "shot base hero=maren auto=1 skip=3 wait=3 seed=5 quit=1" "shot fight watch=1 skip=600 until=fight wait=1.2 seed=2 zoom=25 quit=1" "shot tower hero=kessa auto=1 skip=240 until=tower wait=0.6 seed=4 zoom=22 quit=1" "shot king watch=1 skip=785 wait=2 seed=5 at=80,31 zoom=20 quit=1" | xargs -P 3 -L 1 bash -c '"$@"' _ &
rules &
wait
python3 - "$NAME" "$OUT" $((SECONDS-START)) <<'PY'
import sys,glob,json,re,os,csv
name,out,secs=sys.argv[1:4]; logs={os.path.basename(f):open(f,errors='replace').read() for f in glob.glob(out+'/*.log')}
bad=re.compile(r'SCRIPT ERROR.*|SHADER ERROR.*|Parse Error.*'); errs=[(k,m) for k,t in logs.items() for m in set(bad.findall(t))]
errs+=[('rules.log',l) for l in logs.get('rules.log','no result').splitlines() if l.startswith(('FAIL','DIFFERENT','no result'))]
c=logs.get('controls.log',''); ok,no=c.count('PASS'),c.count('FAIL'); rs=[]
for k,t in logs.items():
    m=re.search(r'^RESULT (.*)$',t,re.M)
    if k.startswith('match_') and m: rs.append((k[6],json.loads(m[1])))
hard=[(r['winner']==(0 if g=='a' else 1)) for g,r in rs if g in 'ab']; mins=[r['minutes'] for _,r in rs]; kills=[sum(r['kills']) for _,r in rs]
cost={k[:-4]:re.search(r'cpu_frame_ms ([\d.]+).*prims (\d+)',t) for k,t in logs.items() if 'cpu_frame_ms' in t}
row=dict(round=name,errors=len(errs),controls=f'{ok}/{ok+no}',hard_wins=f'{sum(hard)}/{len(hard)}',avg_minutes=round(sum(mins)/max(1,len(mins)),1),avg_kills=round(sum(kills)/max(1,len(kills)),1),shots=len(glob.glob(out+'/*.png')),seconds=secs)
print(row)
for e in errs[:8]: print('ERROR',*e)
for l in c.splitlines():
    if l.startswith('FAIL'): print(l)
new=not os.path.exists('review/history.csv')
with open('review/history.csv','a',newline='') as f:
    w=csv.DictWriter(f,row.keys()); new and w.writeheader(); w.writerow(row)
PY
uv run --quiet --with pillow python - "$OUT" <<'PY'
import sys,os
from PIL import Image,ImageDraw
out=sys.argv[1]; names=['menu','base','lane','ridge','river','fight','tower','king']; W,H=800,450; s=Image.new('RGB',(W*2,H*4))
for i,n in enumerate(names):
    p=f'{out}/{n}.png'
    if os.path.exists(p): s.paste(Image.open(p).convert('RGB').resize((W,H),Image.LANCZOS),((i%2)*W,i//2*H)); ImageDraw.Draw(s).text(((i%2)*W+8,i//2*H+H-18),n,fill='white')
s.save(out+'/sheet.png')
PY
