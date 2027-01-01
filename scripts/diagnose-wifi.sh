#!/bin/bash
# Read-only Wi-Fi and AirDrop diagnostics for the sheng MA-FINEX macOS image.
#
# Suggested use:
#   1. Download this file while Wi-Fi works.
#   2. Reproduce the problem (for example: lock/unlock, or join 5 GHz and wait
#      until the UI says connected but no data passes).
#   3. Run: bash ~/Desktop/diag-wifi.sh 5g-stuck
#   4. Switch to 2.4 GHz and back to 5 GHz until data works, wait 10 seconds,
#      then run: bash ~/Desktop/diag-wifi.sh 5g-fixed
#   5. For AirDrop: try sending once, keep both screens on, then run:
#      bash ~/Desktop/diag-wifi.sh airdrop-fail
#
# The script only reads state and logs. It does not change Wi-Fi, sleep,
# passwords, or any system configuration.

set -u

LABEL="${1:-current}"
SAFE="$(printf '%s' "$LABEL" | tr -cd 'A-Za-z0-9._-')"
if [ -z "$SAFE" ]; then SAFE="current"; fi
STAMP="$(date +%Y%m%d-%H%M%S)"
OUT="$HOME/Desktop/sheng-wifi-diag-${SAFE}-${STAMP}.txt"

{
  echo "== date / host / boot =="
  date
  uptime
  sw_vers
  uname -a
  /usr/sbin/sysctl -n kern.boottime 2>&1

  echo
  echo "== sleep / Wi-Fi power knobs =="
  for KEY in kern.unixnu_wifi_sleep_off kern.unixnu_wifi_aspm kern.unixnu_power_mode kern.unixnu_pm_settings; do
    echo "--- $KEY"
    /usr/sbin/sysctl "$KEY" 2>&1
  done

  echo
  echo "== current en0 / route / DNS =="
  /sbin/ifconfig en0 2>&1
  /usr/sbin/networksetup -getairportnetwork en0 2>&1
  /usr/sbin/networksetup -getinfo Wi-Fi 2>&1
  /usr/sbin/scutil --nwi 2>&1 | head -80
  /sbin/route -n get default 2>&1
  /usr/bin/netstat -ib 2>&1 | grep -E 'Name|en0' | head -20

  echo
  echo "== wdutil info =="
  /usr/bin/wdutil info 2>&1 | head -160

  echo
  echo "== system_profiler Wi-Fi =="
  /usr/sbin/system_profiler SPAirPortDataType 2>&1 | head -220

  echo
  echo "== AWDL interface =="
  /sbin/ifconfig awdl0 2>&1 | head -20

  echo
  echo "== gateway and HTTPS reachability =="
  GW="$(/sbin/route -n get default 2>/dev/null | /usr/bin/awk '/gateway:/{print $2; exit}')"
  echo "gateway=$GW"
  if [ -n "$GW" ]; then /sbin/ping -c 3 -W 1500 "$GW" 2>&1; fi
  /usr/bin/curl -m 8 -sS -o /dev/null -w 'captive.apple.com http=%{http_code} remote=%{remote_ip} time=%{time_total}\n' https://captive.apple.com/hotspot-detect.html 2>&1

  echo
  echo "== Wi-Fi driver summary / 5GHz state =="
  /usr/sbin/sysctl -n kern.unixnu_wifi_diag 2>&1 | tr '\r' '\n' | tail -240

  echo
  echo "== Wi-Fi driver recent log (last 512 lines) =="
  /usr/sbin/sysctl -n kern.unixnu_wifi_log 2>&1 | tr '\r' '\n' | tail -512

  echo
  echo "== power assertions =="
  /usr/bin/pmset -g assertions 2>&1 | head -160

  echo
  echo "== recent sleep / wake log =="
  /usr/bin/pmset -g log 2>&1 | tail -180

  echo
  echo "== unified log: kernel wifi-net / sleep =="
  /usr/bin/log show --last 20m --style compact --predicate \
    '(eventMessage CONTAINS[c] "wifi-net:" OR eventMessage CONTAINS[c] "sheng sleep:" OR eventMessage CONTAINS[c] "wifi: radio" OR eventMessage CONTAINS[c] "wifi: link")' \
    2>&1 | tail -320

  echo
  echo "== unified log: wifip2pd / airportd =="
  /usr/bin/log show --last 20m --style compact --predicate \
    '(process == "wifip2pd" OR process == "airportd" OR process == "kernel") AND (eventMessage CONTAINS[c] "en0" OR eventMessage CONTAINS[c] "channel" OR eventMessage CONTAINS[c] "band" OR eventMessage CONTAINS[c] "5g" OR eventMessage CONTAINS[c] "auth" OR eventMessage CONTAINS[c] "assoc" OR eventMessage CONTAINS[c] "sleep" OR eventMessage CONTAINS[c] "wake" OR eventMessage CONTAINS[c] "beacon" OR eventMessage CONTAINS[c] "roam")' \
    2>&1 | tail -360

  echo
  echo "== AirDrop settings and processes =="
  defaults read com.apple.sharingd DiscoverableMode 2>&1
  pgrep -alf 'sharingd|rapportd|wifip2pd|airportd' 2>&1
  vmmap "$(pgrep -x rapportd)" 2>/dev/null | grep -iE 'unixnu_airdrop|unixnu_ids|airdrop' 2>&1

  echo
  echo "== airdrop-compat subsystem log =="
  /usr/bin/log show --last 10m --style compact --predicate 'subsystem == "org.unixnu.airdrop-compat"' 2>&1 | tail -100

  echo
  echo "== AirDrop / AWDL / rapportd recent log =="
  /usr/bin/log show --last 5m --style compact --predicate \
    '(process == "sharingd" OR process == "rapportd" OR process == "wifip2pd" OR subsystem == "org.unixnu.airdrop-compat") AND (eventMessage CONTAINS[c] "airdrop" OR eventMessage CONTAINS[c] "awdl" OR eventMessage CONTAINS[c] "advertis" OR eventMessage CONTAINS[c] "pair" OR eventMessage CONTAINS[c] "ble" OR eventMessage CONTAINS[c] "ids" OR eventMessage CONTAINS[c] "error")' \
    2>&1 | tail -160

  echo
  echo "== end =="
} > "$OUT" 2>&1

open -e "$OUT" 2>/dev/null || true
printf '%s\n' "$OUT"
