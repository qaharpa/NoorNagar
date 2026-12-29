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
d=json.load(sys.stdin)['devices']; a=[x for k in sorted(d) if 'iOS' in k for x in d[k] if x['name'].startswith(sys.argv[1]) and 'Duo' not in x['name']]
small=[x for x in a if re.search(r'^iPhone \d+e?$|mini', x['name'])] or a
print(small[-1]['name'], file=sys.stderr); print(small[-1]['udid'])" "$1" 2>> pics/log.txt; }
LOG='window.L=[];{const n=+localStorage.slow||700;window.requestAnimationFrame=(f)=>setTimeout(()=>f(performance.now()),n);window.cancelAnimationFrame=clearTimeout;const gc=HTMLCanvasElement.prototype.getContext;HTMLCanvasElement.prototype.getContext=function(k,o){return /webgl/.test(k)?null:gc.call(this,k,o)};addEventListener("DOMContentLoaded",()=>{const s=document.createElement("style");s.textContent="*,*::before,*::after{animation-duration:.01s!important;animation-iteration-count:1!important;transition:none!important;filter:none!important;backdrop-filter:none!important;will-change:auto!important}";document.head.append(s)})}addEventListener("error",e=>L.push("ERR "+(e.message||(e.target&&e.target.src))),true);addEventListener("unhandledrejection",e=>L.push("REJ "+e.reason));const show=()=>{const b=document.createElement("pre");b.id="dbg";b.style="position:fixed;z-index:999;left:0;right:0;bottom:0;background:#000d;color:#fff;font:12px/1.3 monospace;padding:8px;margin:0;white-space:pre-wrap";b.textContent=L.join("\n");document.body.append(b)};'
KID='localStorage.setItem("noor.lang",JSON.stringify("LANG"));localStorage.setItem("noor.kids",JSON.stringify([{id:"p0",name:"Ali",who:"boy",pic:0}]));'
shot() { # name, seconds, script at the start, script at the end
  say "$1"
  most 40 xcrun simctl terminate "$DEVICE" "$ID" 2>/dev/null
  most 90 xcrun simctl launch "$DEVICE" "$ID" -demoStart "$3" -demoEnd "$4" || echo "launch: $?"
  sleep "$2"
  most 60 xcrun simctl io "$DEVICE" screenshot "pics/$NAME-$1.png" || echo "picture: $?"
  say "$1 done"; send
}
DEVICE=$(pick "$NAME"); say "$NAME is $DEVICE"; send
most 400 xcrun simctl bootstatus "$DEVICE" -b | tail -3
most 200 xcrun simctl install "$DEVICE" "$APP"; say installed; send
shot 0-start 12 "$LOG" ""
shot 1-town 14 "$LOG${KID/LANG/en}" 'setTimeout(()=>document.querySelector("#start")?.click(),2500)'
shot 2-town-urdu 14 "$LOG${KID/LANG/ur}" 'setTimeout(()=>document.querySelector("#start")?.click(),2500)'
shot 3-meal 24 "$LOG${KID/LANG/en}" 'setTimeout(()=>document.querySelector("#start")?.click(),2500);setTimeout(()=>document.querySelector(".house[data-g=home]")?.click(),6000)'
shot 4-game 22 "$LOG${KID/LANG/ar}" 'setTimeout(()=>document.querySelector("#start")?.click(),2500);setTimeout(()=>document.querySelector(".house[data-g=letters]")?.click(),6000)'
shot 5-facts 16 "$LOG${KID/LANG/en}" 'setTimeout(()=>document.querySelector("#start")?.click(),2000);setTimeout(async()=>{const t=async(n,f)=>{try{L.push(n+": "+await f())}catch(e){L.push(n+": FAILED "+e)}};await t("app",()=>document.documentElement.className);await t("secure",()=>isSecureContext);await t("mic",()=>typeof navigator.mediaDevices?.getUserMedia);await t("place",()=>typeof navigator.geolocation);await t("font",async()=>{await document.fonts.ready;return [...document.fonts].filter(f=>f.status=="loaded").length});await t("voice",async()=>Object.keys(await(await fetch("voice-ur.json")).json()).length);await t("range",async()=>{const r=await fetch("audio/001001.mp3",{headers:{Range:"bytes=0-99"}});return r.status+" "+(await r.arrayBuffer()).byteLength});await t("sound",()=>new Promise((ok,no)=>{const a=new Audio("audio/001001.mp3");a.oncanplaythrough=()=>ok(a.duration.toFixed(1)+"s");a.onerror=()=>no(a.error?.message);a.load()}));await t("play",async()=>{const a=new Audio("audio/001001.mp3");await a.play();await new Promise(r=>setTimeout(r,700));return a.currentTime.toFixed(2)});await t("db",()=>new Promise((ok,no)=>{const q=indexedDB.open("x");q.onsuccess=()=>ok("ok");q.onerror=()=>no("no")}));await t("missing",async()=>(await fetch("nothing.png")).status);await t("weather",async()=>(await(await fetch("https://api.open-meteo.com/v1/forecast?latitude=-27.5&longitude=153&current=cloud_cover",{credentials:"omit"})).json()).current.cloud_cover);await t("size",()=>innerWidth+"x"+innerHeight+" top "+getComputedStyle(document.querySelector("header")).paddingTop+" gl "+!!document.createElement("canvas").getContext("webgl"));show()},6500)'
shot 6-link 20 "$LOG${KID/LANG/ur}" 'setTimeout(()=>document.querySelector("#start")?.click(),2000);setTimeout(()=>{const a=document.createElement("a");a.href="https://open-meteo.com/";document.body.append(a);a.click()},5500)'
shot 7-ask 20 "$LOG${KID/LANG/en}" 'setTimeout(()=>document.querySelector("#start")?.click(),2000);setTimeout(()=>webkit.messageHandlers.grownUp.postMessage("en"),5500)'
kill $WATCH; exit 0
