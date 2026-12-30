#!/bin/bash
# Opens the app on a simulator and takes pictures. usage: bash app/pictures.sh iPhone|iPad
NAME=$1
most() { perl -e 'alarm shift; exec @ARGV or die' "$@"; }   # never wait for ever
mkdir -p pics
say() { echo "$(date +%T) $*" | tee -a pics/log.txt; }
send() { ( cd pics && { [ -d .git ] || git init -q -b "app-pictures-$NAME"; } && git add . && git -c user.name="Noor Nagar" -c user.email="noreply@github.com" commit -qm "Pictures of the app" && most 60 git push -qf "$PUSH_TO" "app-pictures-$NAME" ) >/dev/null 2>&1; }
# The test Mac freezes when memory runs out: note who uses it, and stop the page before that happens.
watch() { while sleep 4; do
  FREE=$(memory_pressure -Q 2>/dev/null | grep -oE '[0-9]+%' | tr -d %)
  echo "$(date +%T) free ${FREE}% swap $(sysctl -n vm.swapusage | awk '{print $6}') $(ps -Axo rss,pcpu,comm -r | grep -E 'WebContent|WebKit.GPU|NoorNagar|SimRender|backboardd' | awk '{n=split($3,p,"/"); printf "%s %dMB %s%% | ", p[n], $1/1024, $2}' | cut -c1-400)" >> pics/memory.txt; send
  if [ "${FREE:-100}" -lt 12 ]; then say "STOPPED the page: memory is nearly full"; pkill -9 -f WebContent; fi
done; }
watch & WATCH=$!
say "memory $(($(sysctl -n hw.memsize)/1073741824)) GB, $(sysctl -n hw.ncpu) cores"
APP=build/Build/Products/Debug-iphonesimulator/NoorNagar.app
ID=$(defaults read "$PWD/$APP/Info.plist" CFBundleIdentifier)
pick() { xcrun simctl list devices available -j | python3 -c "
import json,sys,re
d=json.load(sys.stdin)['devices']; a=[x for k in sorted(d) if 'iOS' in k for x in d[k] if x['name'].startswith('iPhone') and 'Duo' in x['name'] and 'iOS-27-1' in k]
small=[x for x in a if re.search(r'^iPhone \d+e?$|mini', x['name'])] or a
print(small[-1]['name'], file=sys.stderr); print(small[-1]['udid'])" "$1" 2>> pics/log.txt; }
LOG='window.L=[];{const n=+localStorage.slow||900;window.requestAnimationFrame=(f)=>setTimeout(()=>f(performance.now()),n);window.cancelAnimationFrame=clearTimeout}addEventListener("error",e=>L.push("ERR "+(e.message||(e.target&&e.target.src))),true);addEventListener("unhandledrejection",e=>L.push("REJ "+e.reason));const t0=performance.now(),mark=setInterval(()=>{if(window.T3){L.push("town after "+((performance.now()-t0)/1000).toFixed(1)+"s");clearInterval(mark)}},200);const show=()=>{const b=document.createElement("pre");b.id="dbg";b.style="position:fixed;z-index:999;left:0;right:0;bottom:0;background:#000d;color:#fff;font:12px/1.3 monospace;padding:8px;margin:0;white-space:pre-wrap";b.textContent=L.join("\n");document.body.append(b)};const go=()=>setTimeout(()=>document.querySelector("#start")?.click(),1500);const town=(f)=>{const i=setInterval(()=>{if(window.T3&&!T3.busy&&!document.querySelector("#town").hidden){clearInterval(i);setTimeout(f,2500)}},500)};const sign=(n)=>document.querySelectorAll("#t3-signs button")[n]?.click();'
KID='localStorage.setItem("noor.lang",JSON.stringify("LANG"));localStorage.setItem("noor.kids",JSON.stringify([{id:"p0",name:"Ali",who:"boy",pic:0}]));'
duo() { "$RUNNER_TEMP/duoctl/bin/duoctl" -d "$DEVICE" "$@"; }
export -f duo
shot() { # name, seconds, script at the start, script at the end
  say "$1"
  most 40 xcrun simctl terminate "$DEVICE" "$ID" 2>/dev/null
  most 90 xcrun simctl launch "$DEVICE" "$ID" -demoStart "$3" -demoEnd "$4" || echo "launch: $?"
  sleep "$2"
  duo screenshot "pics/$NAME-$1.png" || echo "picture: $?"
  say "$1 done"; send
}
DEVICE=$(pick "$NAME"); say "$NAME is $DEVICE"; send
most 400 xcrun simctl bootstatus "$DEVICE" -b | tail -3
most 200 xcrun simctl install "$DEVICE" "$APP"; say installed; send
K="$LOG${KID/LANG/en}"
round() {
shot $1-0start 14 "$LOG" ""
shot $1-1facts 75 "$K" 'go();town(()=>{const c=getComputedStyle(document.documentElement);L.push(innerWidth+"x"+innerHeight+" @"+devicePixelRatio+" top "+c.getPropertyValue("--st")+" right "+c.getPropertyValue("--sr")+" bottom "+c.getPropertyValue("--sb")+" left "+c.getPropertyValue("--sl"));show()})'
shot $1-2town 75 "$K" 'go()'
shot $1-3letters 110 "$K" 'go();town(()=>[...document.querySelectorAll("#t3-signs button")].find(x=>x.textContent.includes("Letter")).click())'
shot $1-4meal 100 "$K" 'go();town(()=>sign(0))'
}
round closed
duo open --duration 1; sleep 3; duo rotate portrait; sleep 2; duo state
round open
kill $WATCH; exit 0
