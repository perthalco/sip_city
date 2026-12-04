# SipCity SEO static page generator (ASCII-only source for Windows PowerShell 5.1)
$ErrorActionPreference = 'Stop'
$root = 'D:\Sip\sipcity'
$dataPath = Join-Path $root 'js\data.js'
$lines = Get-Content $dataPath -Encoding UTF8

$products = @()
$cap = $false
$buf = @()
$depth = 0
foreach ($line in $lines) {
  if ($line -match 'const\s+PRODUCTS\s*=\s*\[') { $cap = $true; continue }
  if ($cap -and $line -match '^\s*\];') { if ($buf.Count) { $products += ($buf -join "`n") }; break }
  if (-not $cap) { continue }
  if ($buf.Count -eq 0 -and $line -match '\{\s*id\s*:') {
    $buf = @($line)
    $depth = ([regex]::Matches($line, '\{').Count) - ([regex]::Matches($line, '\}').Count)
    if ($depth -le 0) { $products += $line; $buf = @(); $depth = 0 }
    continue
  }
  if ($buf.Count -gt 0) {
    $buf += $line
    $depth += ([regex]::Matches($line, '\{').Count) - ([regex]::Matches($line, '\}').Count)
    if ($depth -le 0) { $products += ($buf -join "`n"); $buf = @(); $depth = 0 }
  }
}

function Get-Field($text, $field) {
  $m = [regex]::Match($text, "$field\s*:\s*""([^""]+)""")
  if ($m.Success) { return $m.Groups[1].Value }
  return ''
}
function Slugify($text) {
  $s = $text.ToLower() -replace '[^a-z0-9]+','-' -replace '^-+','' -replace '-+$',''
  return $s
}

$items = @()
foreach ($p in $products) {
  $id = Get-Field $p 'id'
  if (-not $id) { continue }
  $name = Get-Field $p 'name'
  $cat = Get-Field $p 'cat'
  $subcat = Get-Field $p 'subcat'
  $origin = Get-Field $p 'origin'
  $img = Get-Field $p 'img'
  $volume = Get-Field $p 'volume'
  $pm = [regex]::Match($p, 'price\s*:\s*(\d+)')
  $price = if ($pm.Success) { $pm.Groups[1].Value } else { '' }
  $variantTexts = @()
  foreach ($vm in [regex]::Matches($p, '\{\s*pack\s*:\s*"([^"]+)"([\s\S]*?)\}\s*(?=,?\s*[\]\}])')) {
    $pack = $vm.Groups[1].Value
    $body = $vm.Groups[2].Value
    foreach ($sm in [regex]::Matches($body, '\{\s*ml\s*:\s*"([^"]+)"\s*,\s*price\s*:\s*(\d+)\s*\}')) {
      $variantTexts += "$pack $($sm.Groups[1].Value) THB$($sm.Groups[2].Value)"
    }
  }
  $slug = Slugify $name
  if (-not $slug) { $slug = Slugify $id }
  $items += [pscustomobject]@{ id=$id; name=$name; cat=$cat; subcat=$subcat; origin=$origin; img=$img; volume=$volume; price=$price; variants=($variantTexts -join ', '); slug=$slug }
}
Write-Host "Parsed $($items.Count) products"

function Page-HTML($title, $desc, $canonical, $h1, $bodyHtml, $jsonLd) {
  return @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8" />
<meta name="viewport" content="width=device-width, initial-scale=1.0" />
<title>$title</title>
<meta name="description" content="$desc" />
<meta name="robots" content="index, follow" />
<link rel="canonical" href="https://sipycity.com/$canonical" />
<meta property="og:type" content="website" />
<meta property="og:site_name" content="SipCity" />
<meta property="og:title" content="$title" />
<meta property="og:description" content="$desc" />
<meta property="og:url" content="https://sipycity.com/$canonical" />
<meta name="twitter:card" content="summary_large_image" />
<script type="application/ld+json">
$jsonLd
</script>
<link rel="icon" href="data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 100 100'><text y='.9em' font-size='90'>&#127863;</text></svg>" />
<link rel="stylesheet" href="css/styles.css" />
</head>
<body>
<header class="header">
  <div class="container header__inner">
    <a class="logo" href="index.html">&#127863; <span data-brand>SipCity</span></a>
    <nav class="nav"><a href="index.html" class="nav__link">Home</a><a href="shop.html" class="nav__link">Shop</a></nav>
    <div class="header__actions">
      <a class="contact-us" data-wa href="#" target="_blank" rel="noopener">&#128241; Contact Us</a>
      <button class="btn btn--cart" type="button" data-cart-open>&#128722; Cart <span class="cart-badge" data-cart-badge style="display:none">0</span></button>
    </div>
  </div>
</header>
<main>
  <section class="section"><div class="container">
    <h1>$h1</h1>
    $bodyHtml
    <p><a class="btn btn--primary" href="shop.html">Browse the full shop -&gt;</a></p>
  </div></section>
</main>
<footer class="footer">
  <div class="container">
    <div class="footer__grid">
      <div><h4>&#127863; <span data-brand>SipCity</span></h4><p>Alcohol delivery in Chiang Mai via WhatsApp.</p><a data-tel href="#"><span data-phone>+66 84 054 3254</span></a><br/><a data-wa href="#">WhatsApp</a></div>
      <div><h4>Shop</h4><a href="beer.html">Beer</a><br/><a href="spirits.html">Spirits</a><br/><a href="wine.html">Wine</a><br/><a href="shop.html">View all</a></div>
      <div><h4>Info</h4><a href="index.html">Home</a><br/><a href="shop.html">Shop</a><br/><a href="index.html#faq">FAQ</a></div>
      <div><h4>Chiang Mai</h4><span>Alcohol delivery 30-60 min</span></div>
    </div>
    <div class="footer__bottom"><span>&copy; 2026 <span data-brand>SipCity</span> - Alcohol Delivery in Chiang Mai</span></div>
  </div>
</footer>
<script src="js/data.js"></script>
<script src="js/app.js"></script>
</body>
</html>
"@
}

function Biz-LD($name, $desc, $url) {
  return @"
{
  "@context":"https://schema.org",
  "@type":"LocalBusiness",
  "name":"SipCity",
  "description":"$desc",
  "url":"https://sipycity.com/$url",
  "telephone":"+66840543254",
  "priceRange":"THB",
  "address":{"@type":"PostalAddress","addressLocality":"Chiang Mai","addressRegion":"Chiang Mai","addressCountry":"TH"},
  "areaServed":{"@type":"City","name":"Chiang Mai"}
}
"@
}

$created = @()

# CATEGORY PAGES
$catDefs = @(
  @{ id='beer'; name='Beer'; title='Beer Delivery in Chiang Mai'; desc='Order beer delivery in Chiang Mai from SipCity. Corona, Singha, Chang, Leo, Heineken, Budweiser, Asahi and more delivered chilled in 30-60 minutes.' },
  @{ id='spirits'; name='Spirits'; title='Spirits Delivery in Chiang Mai'; desc='Whiskey, vodka, rum, gin, tequila, liquor and brandy delivered in Chiang Mai in 30-60 minutes. Order spirits online via WhatsApp from SipCity.' },
  @{ id='wine'; name='Wine and Champagne'; title='Wine and Champagne Delivery in Chiang Mai'; desc='Red wine, white wine and champagne delivered in Chiang Mai. Order wine online via WhatsApp from SipCity, delivered in 30-60 minutes.' },
  @{ id='sake-soju'; name='Sake and Soju'; title='Soju Delivery in Chiang Mai'; desc='Soju and sake delivered in Chiang Mai. Geonbae soju flavors delivered chilled in 30-60 minutes. Order via WhatsApp from SipCity.' },
  @{ id='mixers'; name='Mixers and Snacks'; title='Mixers and Snacks Delivery in Chiang Mai'; desc='Energy drinks, soda, juice, chips and snacks delivered in Chiang Mai. Order mixers online via WhatsApp from SipCity in 30-60 minutes.' },
  @{ id='nicotine'; name='Cigarettes'; title='Cigarette Delivery in Chiang Mai'; desc='Cigarettes delivered in Chiang Mai. Camel, L&M and Marlboro flavors delivered in 30-60 minutes. Order via WhatsApp from SipCity.' }
)
foreach ($c in $catDefs) {
  $catItems = $items | Where-Object { $_.cat -eq $c.id }
  $rows = ($catItems | ForEach-Object { "<li><a href=""$($_.slug).html"">$($_.name)</a> - THB$($_.price)</li>" }) -join "`n    "
  $body = "<p>$($c.desc)</p><p>SipCity delivers $($c.name.ToLower()) across Chiang Mai including Old City, Nimman, Santitham, Riverside and more. Delivery fee is THB300, free over THB2499. Pay cash or by transfer.</p><h2>Our $($c.name) selection</h2><ul>`n    $rows`n  </ul>"
  $ld = Biz-LD $c.title $c.desc "$($c.id).html"
  $html = Page-HTML "$($c.title) | SipCity" $c.desc "$($c.id).html" $c.title $body $ld
  [System.IO.File]::WriteAllText((Join-Path $root "$($c.id).html"), $html, (New-Object System.Text.UTF8Encoding($false)))
  $created += "$($c.id).html"
  Write-Host "Created $($c.id).html with $($catItems.Count) products"
}

# LOCATION PAGES
$areas = @('Old City','Nimman','Santitham','Riverside','Chang Phueak','Suthep','Mae Hia','Hang Dong')
foreach ($area in $areas) {
  $slug = Slugify $area
  $file = "delivery-$slug.html"
  $title = "Alcohol Delivery in $area, Chiang Mai"
  $desc = "Alcohol delivery in $area, Chiang Mai. SipCity delivers beer, wine, spirits, soju and mixers to $area in 30-60 minutes. Order via WhatsApp."
  $body = "<p>Need alcohol delivery in $area? SipCity brings chilled beer, wine, spirits, soju, mixers and snacks straight to your door in $area, Chiang Mai.</p><p>Order online via WhatsApp and get your drinks delivered in 30-60 minutes. Delivery fee is THB300, free on orders over THB2499. Cash on delivery or bank/card transfer accepted.</p><p>We also deliver across Chiang Mai including Old City, Nimman, Santitham, Riverside, Chang Phueak, Suthep, Mae Hia and Hang Dong.</p>"
  $ld = Biz-LD $title $desc $file
  $html = Page-HTML "$title | SipCity" $desc $file $title $body $ld
  [System.IO.File]::WriteAllText((Join-Path $root $file), $html, (New-Object System.Text.UTF8Encoding($false)))
  $created += $file
}
Write-Host "Created $($areas.Count) location pages"

# PRODUCT PAGES
$usedSlugs = @{}
foreach ($it in $items) {
  $slug = $it.slug
  if ($usedSlugs.ContainsKey($slug)) { $slug = "$slug-$($it.id)" }
  $usedSlugs[$slug] = $true
  $file = "$slug.html"
  $priceInfo = if ($it.variants) { $it.variants } elseif ($it.price) { "THB$($it.price)" } else { '' }
  $title = "$($it.name) - Alcohol Delivery in Chiang Mai"
  $desc = "$($it.name) ($priceInfo) delivered in Chiang Mai by SipCity in 30-60 minutes. Order online via WhatsApp."
  $body = "<p><strong>$($it.name)</strong> is available for alcohol delivery in Chiang Mai from SipCity. $priceInfo.</p><p>Order via WhatsApp and we will deliver your $($it.name) chilled to your hotel, condo or home in Chiang Mai in 30-60 minutes. Delivery fee THB300, free over THB2499. Cash on delivery or bank/card transfer.</p>"
  if ($it.img) { $body = "<p><img src=""$($it.img)"" alt=""$($it.name)"" style=""max-width:300px"" /></p>" + $body }
  $ld = "{`"@context`":`"https://schema.org`",`"@type`":`"Product`",`"name`":`"$($it.name)`",`"image`":`"https://sipycity.com/$($it.img)`",`"offers`":{`"@type`":`"Offer`",`"priceCurrency`":`"THB`",`"price`":`"$($it.price)`",`"availability`":`"https://schema.org/InStock`"},`"brand`":{`"@type`":`"Brand`",`"name`":`"SipCity`"}}"
  $html = Page-HTML "$title | SipCity" $desc $file $it.name $body $ld
  [System.IO.File]::WriteAllText((Join-Path $root $file), $html, (New-Object System.Text.UTF8Encoding($false)))
  $created += $file
}
Write-Host "Created $($items.Count) product pages"

# BLOG / GUIDE PAGES
$blogs = @(
  @{ slug='best-beer-delivery-chiang-mai'; title='Best Beer Delivery in Chiang Mai'; desc='Guide to the best beer delivery in Chiang Mai. Discover Corona, Singha, Chang, Leo, Heineken, Budweiser and more delivered chilled by SipCity.'; body='<p>Looking for the best beer delivery in Chiang Mai? SipCity delivers a wide range of chilled beer straight to your door. From Thai favorites like Singha, Chang and Leo to imported classics such as Corona, Heineken, Budweiser and Asahi, there is something for every taste.</p><p>Ordering is simple: browse our beer selection, choose your size, and message us on WhatsApp. Your beer arrives chilled in 30-60 minutes across Chiang Mai. Delivery is THB300, free over THB2499.</p>' },
  @{ slug='wine-delivery-chiang-mai-guide'; title='Wine Delivery in Chiang Mai Guide'; desc='A guide to wine delivery in Chiang Mai. Red wine, white wine and champagne delivered to your door by SipCity in 30-60 minutes.'; body='<p>Wine delivery in Chiang Mai has never been easier. SipCity offers red wine, white wine and champagne from brands like Jacobs Creek, Penfolds, Wolf Blass, Concha y Toro and Veuve Clicquot.</p><p>Whether you need a bottle for dinner or champagne for a celebration, order online via WhatsApp and we will deliver in 30-60 minutes across Chiang Mai. Delivery is THB300, free over THB2499.</p>' },
  @{ slug='24-7-alcohol-delivery-chiang-mai'; title='24/7 Alcohol Delivery in Chiang Mai'; desc='SipCity offers round-the-clock alcohol delivery in Chiang Mai. Order beer, wine and spirits any time via WhatsApp, delivered in 30-60 minutes.'; body='<p>Need a drink late at night? SipCity provides alcohol delivery in Chiang Mai day and night. Our service is mostly active at night, covering beer, wine, spirits, soju, mixers and snacks.</p><p>Order via WhatsApp at any hour and we will deliver chilled drinks to your location in Chiang Mai in 30-60 minutes. Delivery fee THB300, free over THB2499. Cash or transfer accepted.</p>' },
  @{ slug='how-to-order-alcohol-delivery-chiang-mai'; title='How to Order Alcohol Delivery in Chiang Mai'; desc='Learn how to order alcohol delivery in Chiang Mai with SipCity. Browse the shop, add items to cart, and send your order via WhatsApp.'; body='<p>Ordering alcohol delivery in Chiang Mai with SipCity takes just a few steps. First, browse our shop and pick your beer, wine, spirits or mixers. Add items to your cart and choose your preferred size and pack.</p><p>Then fill in your name, phone and delivery address, add any comments, and tap Place Order. Your order is sent directly to our WhatsApp. We deliver across Chiang Mai in 30-60 minutes. Delivery THB300, free over THB2499.</p>' }
)
foreach ($b in $blogs) {
  $file = "$($b.slug).html"
  $ld = Biz-LD $b.title $b.desc $file
  $html = Page-HTML "$($b.title) | SipCity" $b.desc $file $b.title $b.body $ld
  [System.IO.File]::WriteAllText((Join-Path $root $file), $html, (New-Object System.Text.UTF8Encoding($false)))
  $created += $file
}
Write-Host "Created $($blogs.Count) guide pages"

# BUILD SITEMAP
$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('<?xml version="1.0" encoding="UTF-8"?>')
[void]$sb.AppendLine('<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">')
$urls = @('', 'shop.html', 'beer.html', 'spirits.html', 'wine.html', 'sake-soju.html', 'mixers.html', 'nicotine.html') + $created
$seen = @{}
foreach ($u in $urls) {
  if (-not $u -or $seen.ContainsKey($u)) { continue }
  $seen[$u] = $true
  $loc = if ($u -eq '') { 'https://sipycity.com/' } else { "https://sipycity.com/$u" }
  $pri = if ($u -eq '' -or $u -eq 'shop.html') { '1.0' } else { '0.7' }
  [void]$sb.AppendLine("  <url><loc>$loc</loc><lastmod>2026-12-02</lastmod><changefreq>weekly</changefreq><priority>$pri</priority></url>")
}
[void]$sb.AppendLine('</urlset>')
[System.IO.File]::WriteAllText((Join-Path $root 'sitemap.xml'), $sb.ToString(), (New-Object System.Text.UTF8Encoding($false)))

Write-Host "TOTAL pages created: $($created.Count)"
Write-Host "Sitemap URLs: $($seen.Count)"
