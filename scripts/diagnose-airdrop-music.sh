#!/bin/bash
# Read-only diagnostics for AirDrop and Apple Music on the sheng macOS image.
# Usage: open Finder/AirDrop and press play in Music first, wait ~20 seconds,
# then run: bash diagnose-airdrop-music.sh
# The script writes one text file to the Desktop and opens it in TextEdit.

set -u

OUT="$HOME/Desktop/sheng-airdrop-music-diag.txt"

{
  echo "== date / host =="
  date
  sw_vers
  uname -a

  echo
  echo "== AirDrop preferences =="
  defaults read com.apple.NetworkBrowser 2>&1
  defaults -currentHost read com.apple.NetworkBrowser 2>&1
  defaults read com.apple.sharingd 2>&1 | head -80
  defaults find AirDrop 2>&1 | head -80
  defaults read com.apple.rapport 2>&1 | head -60

  echo
  echo "== Bluetooth =="
  system_profiler SPBluetoothDataType 2>&1 | head -80

  echo
  echo "== AWDL / Wi-Fi =="
  ifconfig awdl0 2>&1 | head -12
  ifconfig en0 2>&1 | head -16

  echo
  echo "== relevant processes =="
  pgrep -alf 'sharingd|rapportd|wifip2pd|airportd|bluetoothd|Music|Google Chrome' | head -40

  echo
  echo "== AirDrop compatibility loaded into rapportd? =="
  vmmap "$(pgrep -x rapportd)" 2>/dev/null | grep -iE 'unixnu_airdrop|unixnu_ids|airdrop'

  echo
  echo "== airdrop-compat subsystem log =="
  log show --last 10m --style compact --predicate 'subsystem == "org.unixnu.airdrop-compat"' 2>&1 | tail -100

  echo
  echo "== AirDrop / AWDL / rapportd recent log =="
  log show --last 5m --style compact --predicate \
    '(process == "sharingd" OR process == "rapportd" OR process == "wifip2pd" OR subsystem == "org.unixnu.airdrop-compat") AND (eventMessage CONTAINS[c] "airdrop" OR eventMessage CONTAINS[c] "awdl" OR eventMessage CONTAINS[c] "advertis" OR eventMessage CONTAINS[c] "pair" OR eventMessage CONTAINS[c] "ble" OR eventMessage CONTAINS[c] "ids" OR eventMessage CONTAINS[c] "error")' \
    2>&1 | tail -160

  echo
  echo "== MusicBridge unified log =="
  log show --last 5m --style compact --predicate 'subsystem == "org.unixnu.music-bridge"' 2>&1 | tail -100

  echo
  echo "== EME log =="
  tail -100 "$HOME/Library/Application Support/UniXNUMusicSidecar/eme.log" 2>&1

  echo
  echo "== Native FairPlay log =="
  tail -100 "$HOME/Library/Logs/UniXNU/music-fairplay.log" 2>&1

  echo
  echo "== CoreFP library directory =="
  ls -la /private/var/db/unixnu-corefp/lib 2>&1

  echo
  echo "== CoreFP helper log =="
  tail -60 /private/var/log/unixnu-corefp-helper.log 2>&1

  echo
  echo "== Chrome path =="
  ls -l "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" 2>&1

  echo
  echo "== MusicBridge mapped into Music? =="
  vmmap "$(pgrep -x Music)" 2>/dev/null | grep -i unixnu_music

  echo
  echo "== Music sidecar state =="
  ls -la "$HOME/Library/Application Support/UniXNUMusicSidecar" 2>&1 | head -30

  echo
  echo "== end =="
} > "$OUT" 2>&1

open -e "$OUT"
