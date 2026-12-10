#!/bin/zsh
# usage: azp.sh ASIN...
for a in "$@"; do
osascript - "https://www.amazon.ca/dp/$a" "$a" <<'AS' 2>&1
on run argv
tell application "Google Chrome"
  set w to front window
  set origIdx to active tab index of w
  set t to make new tab at end of tabs of w with properties {URL:(item 1 of argv)}
  delay 6
  set r to execute t javascript "(function(){function q(s){var e=document.querySelector(s);return e?e.innerText.trim().replace(/\\s+/g,' '):'';}var title=q('#productTitle');var price=q('#corePriceDisplay_desktop_feature_div .a-price .a-offscreen')||q('#apex_desktop .a-price .a-offscreen')||q('#corePrice_feature_div .a-price .a-offscreen')||q('.a-price .a-offscreen');var list=q('#corePriceDisplay_desktop_feature_div .basisPrice .a-offscreen')||q('#apex_desktop .a-text-price .a-offscreen');var seller=q('#merchantInfo')||q('#sellerProfileTriggerId')||q('#tabular-buybox');var avail=q('#availability');var coupon=q('#promoPriceBlockMessage_feature_div')||q('#couponBadgeRegularVpc');var delivery=q('#deliveryBlockMessage')||q('#mir-layout-DELIVERY_BLOCK');return [title.slice(0,140),price,list?('list '+list):'',avail.slice(0,60),('seller: '+seller.slice(0,120)),coupon?('COUPON '+coupon.slice(0,60)):'',delivery.slice(0,80)].filter(Boolean).join(' | ');})()"
  close t
  set active tab index of w to origIdx
  return (item 2 of argv) & " | " & r
end tell
end run
AS
done
