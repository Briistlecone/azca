#!/bin/zsh
# usage: azs.sh "query" [filter-regex]
q="$1"; f="${2:-.}"
url="https://www.amazon.ca/s?k=$(python3 -c 'import sys,urllib.parse;print(urllib.parse.quote_plus(sys.argv[1]))' "$q")"
osascript - "$url" <<'AS' 2>&1 | grep -iE "$f"
on run argv
tell application "Google Chrome"
  set w to front window
  set origIdx to active tab index of w
  set t to make new tab at end of tabs of w with properties {URL:(item 1 of argv)}
  delay 7
  set r to execute t javascript "(function(){var out=[];var seen={};document.querySelectorAll('div[data-component-type=\"s-search-result\"]').forEach(function(d){var a=d.getAttribute('data-asin');if(seen[a])return;seen[a]=1;var h=d.querySelector('[data-cy=\"title-recipe\"] h2, h2 span, h2');var t=h?h.innerText.trim().replace(/\\s+/g,' '):'';var p=d.querySelector('.a-price .a-offscreen');var pr=p?p.innerText:'';var lp=d.querySelector('.a-price.a-text-price .a-offscreen');var l=lp?lp.innerText:'';var sp=/Sponsored/.test(d.innerText)?'SP':'';var cp=/coupon/i.test(d.innerText)?'COUPON':'';out.push(a+' | '+t.slice(0,120)+' | '+pr+(l?' (list '+l+')':'')+' '+sp+' '+cp);});return out.join('\\n')||('NO RESULTS: '+document.title);})()"
  close t
  set active tab index of w to origIdx
  return r
end tell
end run
AS
