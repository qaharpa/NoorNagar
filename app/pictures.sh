#!/bin/bash
# Opens the app on a simulator and takes pictures. usage: bash app/pictures.sh iPhone|iPad
NAME=$1
most() { perl -e 'alarm shift; exec @ARGV or die' "$@"; }   # never wait for ever
mkdir -p pics
APP=build/Build/Products/Debug-iphonesimulator/NoorNagar.app
ID=$(defaults read "$PWD/$APP/Info.plist" CFBundleIdentifier)
pick() { xcrun simctl list devices available -j | python3 -c "import json,sys; d=json.load(sys.stdin)['devices']; print([x['udid'] for k in sorted(d) if 'iOS' in k for x in d[k] if x['name'].startswith(sys.argv[1]) and 'Duo' not in x['name']][-1])" "$1"; }
LOG='window.L=[];addEventListener("error",e=>L.push("ERR "+(e.message||(e.target&&e.target.src))),true);addEventListener("unhandledrejection",e=>L.push("REJ "+e.reason));const show=()=>{const b=document.createElement("pre");b.id="dbg";b.style="position:fixed;z-index:999;left:0;right:0;bottom:0;background:#000d;color:#fff;font:12px/1.3 monospace;padding:8px;margin:0;white-space:pre-wrap";b.textContent=L.join("\n");document.body.append(b)};'
KID='localStorage.setItem("noor.lang",JSON.stringify("LANG"));localStorage.setItem("noor.kids",JSON.stringify([{id:"p0",name:"Ali",who:"boy",pic:0}]));'
shot() { # name, seconds, script at the start, script at the end
  most 40 xcrun simctl terminate "$DEVICE" "$ID" 2>/dev/null
  most 90 xcrun simctl launch "$DEVICE" "$ID" -demoStart "$3" -demoEnd "$4" || echo "launch: $?"
  sleep "$2"
  most 60 xcrun simctl io "$DEVICE" screenshot "pics/$NAME-$1.png" || echo "picture: $?"
  date
}
DEVICE=$(pick "$NAME"); echo "$NAME is $DEVICE"
most 400 xcrun simctl bootstatus "$DEVICE" -b | tail -3
most 200 xcrun simctl install "$DEVICE" "$APP"; date
shot 0-start 16 "" ""
shot 1-town 14 "$LOG${KID/LANG/en}" 'setTimeout(()=>document.querySelector("#start")?.click(),2500)'
shot 2-town-urdu 14 "$LOG${KID/LANG/ur}" 'setTimeout(()=>document.querySelector("#start")?.click(),2500)'
shot 3-meal 24 "$LOG${KID/LANG/en}" 'setTimeout(()=>document.querySelector("#start")?.click(),2500);setTimeout(()=>document.querySelector(".house[data-g=home]")?.click(),6000)'
shot 4-game 22 "$LOG${KID/LANG/ar}" 'setTimeout(()=>document.querySelector("#start")?.click(),2500);setTimeout(()=>document.querySelector(".house[data-g=letters]")?.click(),6000)'
shot 5-facts 16 "$LOG${KID/LANG/en}" 'setTimeout(()=>document.querySelector("#start")?.click(),2000);setTimeout(async()=>{const t=async(n,f)=>{try{L.push(n+": "+await f())}catch(e){L.push(n+": FAILED "+e)}};await t("app",()=>document.documentElement.className);await t("secure",()=>isSecureContext);await t("mic",()=>typeof navigator.mediaDevices?.getUserMedia);await t("place",()=>typeof navigator.geolocation);await t("font",async()=>{await document.fonts.ready;return [...document.fonts].filter(f=>f.status=="loaded").length});await t("voice",async()=>Object.keys(await(await fetch("voice-ur.json")).json()).length);await t("range",async()=>{const r=await fetch("audio/001001.mp3",{headers:{Range:"bytes=0-99"}});return r.status+" "+(await r.arrayBuffer()).byteLength});await t("sound",()=>new Promise((ok,no)=>{const a=new Audio("audio/001001.mp3");a.oncanplaythrough=()=>ok(a.duration.toFixed(1)+"s");a.onerror=()=>no(a.error?.message);a.load()}));await t("play",async()=>{const a=new Audio("audio/001001.mp3");await a.play();await new Promise(r=>setTimeout(r,700));return a.currentTime.toFixed(2)});await t("db",()=>new Promise((ok,no)=>{const q=indexedDB.open("x");q.onsuccess=()=>ok("ok");q.onerror=()=>no("no")}));await t("missing",async()=>(await fetch("nothing.png")).status);await t("weather",async()=>localStorage.getItem("noor.wx"));await t("size",()=>innerWidth+"x"+innerHeight+" top "+getComputedStyle(document.querySelector("header")).paddingTop+" gl "+!!document.createElement("canvas").getContext("webgl"));show()},6500)'
if [ "$NAME" = iPhone ]; then
shot 6-link 14 "$LOG${KID/LANG/ur}" 'setTimeout(()=>document.querySelector("#start")?.click(),2000);setTimeout(()=>{const a=document.createElement("a");a.href="https://open-meteo.com/";a.target="_blank";document.body.append(a);a.click()},5500)'
fi
exit 0
