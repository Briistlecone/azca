#!/bin/zsh
# Amazon Associates link for a product, through Jasper's own Chrome (signed in to amazon.ca + Associates).
# usage:
#   azlink.sh ASIN|amazon-url ...     -> title | short amzn.to link | full tagged link
#   azlink.sh --orders "query"        -> ASIN | title of matching items in Your Orders
# Needs Chrome running with a window and View > Developer > "Allow JavaScript from Apple Events" on.
# The tracking ID is read from the page's SiteStripe bar (not hard-coded); the short link comes from
# SiteStripe's own endpoint /associates/sitestripe/getShortUrl, called inside the page with his cookies.

run_js_page() {  # $1 url, $2 js that sets window.__r (may be async), $3 wait seconds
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
