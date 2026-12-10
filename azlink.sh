#!/bin/zsh
# Amazon Associates link for a product, through your own Chrome (signed in to amazon.ca + Associates).
# usage:
#   azlink.sh ASIN|amazon-url ...     -> title | short amzn.to link | full tagged link
#   azlink.sh --orders "query"        -> ASIN | title of matching items in Your Orders
# Needs Chrome running with a window and View > Developer > "Allow JavaScript from Apple Events" on.
# The tracking ID is read from the page's SiteStripe bar (not hard-coded); the short link comes from
# SiteStripe's own endpoint /associates/sitestripe/getShortUrl, called inside the page with your cookies.

# Which Chrome profile holds the Associates sign-in: AZ_ACCOUNT=<google account email> (matched against
# Chrome's Local State) or AZ_PROFILE=<profile dir, e.g. "Profile 1">. Neither set: use the front window.
[[ -z "${AZ_ACCOUNT+x}" && -f ~/.config/azca/account ]] && AZ_ACCOUNT=$(<~/.config/azca/account)   # local, untracked: the Google account whose Chrome profile has the Associates sign-in
CHROME_BIN="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
if [[ -z "$AZ_PROFILE" && -n "$AZ_ACCOUNT" ]]; then
  AZ_PROFILE=$(python3 -c '
import json,os,sys
s=json.load(open(os.path.expanduser("~/Library/Application Support/Google/Chrome/Local State")))
print(next((k for k,v in s["profile"]["info_cache"].items() if v.get("user_name","").lower()==sys.argv[1].lower()),""))' "$AZ_ACCOUNT")
  [[ -z "$AZ_PROFILE" ]] && { echo "no Chrome profile signed in as $AZ_ACCOUNT" >&2; exit 2; }
fi

run_js_page() {  # $1 url, $2 js that sets window.__r (may be async), $3 wait seconds
if [[ -n "$AZ_PROFILE" ]]; then
  # Chrome is already running: this hands the URL to that profile's window as a new, active tab.
  "$CHROME_BIN" --profile-directory="$AZ_PROFILE" "$1" >/dev/null 2>&1 &
  sleep 1
  osascript - "$1" "$2" "$3" <<'AS'
on run argv
tell application "Google Chrome"
  delay 6
  set t to missing value
  repeat with w in windows
    set tb to active tab of w
    -- match on the path after "https://www.amazon.ca/" (amazon may add a /Title/ prefix before dp/ASIN)
    if (URL of tb) contains (text 24 thru -1 of (item 1 of argv)) then
      set t to tb
      exit repeat
    end if
  end repeat
  if t is missing value then return "NO TAB: Chrome did not open the page in the chosen profile"
  execute t javascript (item 2 of argv)
  delay ((item 3 of argv) as number)
  set r to execute t javascript "window.__r || 'NO RESULT'"
  close t
  return r
end tell
end run
AS
  return
fi
osascript - "$1" "$2" "$3" <<'AS'
on run argv
tell application "Google Chrome"
  set w to front window
  set origIdx to active tab index of w
  set t to make new tab at end of tabs of w with properties {URL:(item 1 of argv)}
  delay 7
  execute t javascript (item 2 of argv)
  delay ((item 3 of argv) as number)
  set r to execute t javascript "window.__r || 'NO RESULT'"
  close t
  set active tab index of w to origIdx
  return r
end tell
end run
AS
}

if [[ "$1" == "--orders" ]]; then
  q=$(python3 -c 'import sys,urllib.parse;print(urllib.parse.quote_plus(sys.argv[1]))' "$2")
  run_js_page "https://www.amazon.ca/your-orders/search?search=$q" \
    "(function(){var o=[],seen={};document.querySelectorAll('a[href*=\"/dp/\"],a[href*=\"/gp/product/\"]').forEach(function(a){var m=a.href.match(/(?:dp|product)\\/([A-Z0-9]{10})/);var t=(a.innerText||'').trim().replace(/\\s+/g,' ');if(!m||t.length<15||seen[m[1]])return;seen[m[1]]=1;o.push(m[1]+' | '+t.slice(0,120));});window.__r=o.join('\\n')||('NO ORDERS FOUND: '+document.title);})()" 1
  exit
fi

for arg in "$@"; do
  asin=$(print -r -- "$arg" | grep -oE '(dp|product)/[A-Z0-9]{10}' | head -1 | cut -d/ -f2)
  [[ -z "$asin" ]] && asin="$arg"
  if [[ ! "$asin" =~ '^[A-Z0-9]{10}$' ]]; then echo "$arg | not an ASIN or amazon product URL"; continue; fi
  run_js_page "https://www.amazon.ca/dp/$asin" \
    "(function(){window.__r='pending';var a='$asin';var tt=document.querySelector('#productTitle');var title=tt?tt.innerText.trim().replace(/\\s+/g,' ').slice(0,100):'(no title)';var tg=document.querySelector('#amzn-ss-tracking-id-dropdown-text');var tag=tg?tg.innerText.trim():'';if(!tag){window.__r=a+' | '+title+' | NO SITESTRIPE: sign in to Associates in this Chrome';return;}var long='https://www.amazon.ca/dp/'+a+'?tag='+tag+'&linkCode=ll1';fetch('/associates/sitestripe/getShortUrl?longUrl='+encodeURIComponent(long)+'&marketplaceId=7',{credentials:'include'}).then(function(r){return r.json();}).then(function(j){window.__r=a+' | '+title+' | '+(j.shortUrl||'NO SHORT LINK')+' | '+long;}).catch(function(e){window.__r=a+' | '+title+' | SHORT LINK ERROR '+e+' | '+long;});})()" 4
done
