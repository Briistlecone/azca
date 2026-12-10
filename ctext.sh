#!/bin/zsh
# usage: ctext.sh URL [maxchars] [wait]  -> prints page innerText from Jasper's Chrome (new tab, closed after)
osascript - "$1" "${2:-6000}" "${3:-8}" <<'AS' 2>&1
on run argv
tell application "Google Chrome"
  set w to front window
  set origIdx to active tab index of w
  set t to make new tab at end of tabs of w with properties {URL:(item 1 of argv)}
  delay ((item 3 of argv) as number)
  set r to execute t javascript "document.body.innerText.replace(/\\n\\s*\\n/g,'\\n').slice(0," & (item 2 of argv) & ")"
  close t
  set active tab index of w to origIdx
  return r
end tell
end run
AS
