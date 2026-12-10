# azca — amazon.ca helpers via your own signed-in Chrome (macOS)

All scripts drive your signed-in Google Chrome with AppleScript `execute javascript`
(Chrome: View > Developer > "Allow JavaScript from Apple Events" must be on; it can turn itself off).

| Script | What it does |
|---|---|
| `azs.sh "query" [regex]` | amazon.ca search: ASIN, title, price, sponsored/coupon |
| `azp.sh ASIN...` | product page: title, price, list, availability, seller, coupon, delivery |
| `azlink.sh ASIN\|url ...` | Associates link: title, amzn.to short link, `?tag=` long link (tracking ID read from SiteStripe) |
| `azlink.sh --orders "query"` | ASINs of matching items in Your Orders |
| `ctext.sh` | read text of a page through Chrome when fetch is blocked |

The short link comes from SiteStripe's own endpoint `/associates/sitestripe/getShortUrl`, called inside
the page; SiteStripe's "Copy affiliate link" button does nothing when clicked from injected JS.
