// Builds the website from the in-game text: dart run tool/site.dart
import 'dart:io';
import 'package:roomlore/legal.dart';

const css = '''
@font-face{font-family:Fredoka;src:url(fonts/Fredoka-SemiBold.ttf);font-weight:600;font-display:swap}
@font-face{font-family:Jakarta;src:url(fonts/PlusJakartaSans-500.ttf);font-weight:500;font-display:swap}
*{box-sizing:border-box}html{scroll-behavior:smooth;-webkit-text-size-adjust:100%}
body{margin:0;background:#fffbf2;color:#1f3a3d;font:500 17px/1.6 Jakarta,system-ui,sans-serif}
h1,h2,h3,.btn{font-family:Fredoka,system-ui,sans-serif;font-weight:600;line-height:1.1;text-wrap:balance}
a{color:#1c6349}img{display:block;max-width:100%;height:auto}
.wrap{max-width:1080px;margin:auto;padding:0 22px}
header.hero{background:linear-gradient(#bfe3dc,#f8ead0);overflow:hidden}
nav{display:flex;align-items:center;gap:12px;padding:16px 0;font-family:Fredoka;font-size:20px}nav img{width:44px;border-radius:12px}nav span{flex:1}nav a{font-size:16px;color:#1f3a3d;padding:10px 4px}
.top{display:grid;grid-template-columns:1fr 1.15fr;gap:20px;align-items:center;padding:14px 0 46px}
h1{font-size:clamp(44px,7vw,78px);margin:0}h1 small{display:block;font-size:.42em;color:#1c6349;margin-top:8px}
.top p{font-size:19px;max-width:30em}.note{font-size:15px;color:#3d5558}
.btn{display:inline-block;background:#1f3a3d;color:#fff;border-radius:18px;padding:14px 22px;font-size:18px;text-decoration:none;box-shadow:0 4px 0 #0d1f21;transition:transform .16s cubic-bezier(.23,1,.32,1)}.btn:active{transform:scale(.97)}
section{padding:56px 0}h2{font-size:clamp(30px,4.4vw,44px);margin:0 0 10px}
.cmp{position:relative;max-width:640px;margin:26px auto 0;touch-action:pan-y}.cmp img{width:100%}.cmp .old{position:absolute;inset:0;clip-path:inset(0 calc(100% - var(--x,50%)) 0 0)}
.cmp i{position:absolute;top:4%;bottom:4%;left:var(--x,50%);width:4px;margin-left:-2px;border-radius:2px;background:#fff;box-shadow:0 0 8px #0006}
.cmp input{position:absolute;inset:0;width:100%;height:100%;margin:0;opacity:0;cursor:ew-resize}.cmp:focus-within i{background:#23795a;width:6px}
.tiles{display:flex;flex-wrap:wrap;gap:14px;margin:22px 0}.tiles img{width:64px}
.sand{background:#f3e8d3}.rooms{display:grid;grid-template-columns:repeat(auto-fill,minmax(230px,1fr));gap:18px;margin-top:26px}
.rooms figure{margin:0;text-align:center;font-family:Fredoka;font-size:19px}
.swatch{display:flex;gap:10px;margin:18px 0;flex-wrap:wrap}.swatch button{font:600 17px Fredoka;border:3px solid transparent;border-radius:16px;background:#f3e8d3;color:#1f3a3d;padding:11px 18px;cursor:pointer}.swatch button[aria-pressed=true]{border-color:#23795a;background:#e0f0e4}
.two{display:grid;grid-template-columns:1fr 1fr;gap:36px;align-items:center}
footer{background:#1f3a3d;color:#fff;padding:34px 0}footer a{color:#ffd77a;margin-right:20px}
.text{max-width:720px}.text h2{font-size:23px;margin:30px 0 4px}.text p{margin:.3em 0;overflow-wrap:anywhere}
@media(max-width:760px){.top,.two{grid-template-columns:1fr}section{padding:42px 0}}
@media(prefers-reduced-motion:reduce){html{scroll-behavior:auto}.btn{transition:none}}
''';

String page(String title, String about, String body, {String path = ''}) => '''
<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>$title</title>
<meta name="description" content="$about"><meta property="og:title" content="$title"><meta property="og:description" content="$about"><meta property="og:image" content="https://sameer348.github.io/Roomlore-Home-Design-Match/img/share.png"><meta name="twitter:card" content="summary_large_image">
<link rel="canonical" href="https://sameer348.github.io/Roomlore-Home-Design-Match/$path"><link rel="icon" href="img/icon.png"><link rel="stylesheet" href="site.css"></head>
<body>$body<footer><div class="wrap"><p>$appTitle. Free, offline and private.</p><a href="privacy.html">Privacy policy</a><a href="terms.html">Terms of service</a><a href="$supportUrl">Support</a></div></footer></body></html>
''';

String nav() => '<nav class="wrap"><img src="img/icon.png" width="256" height="256" alt=""><span>Roomlore</span><a href="./">Home</a><a href="privacy.html">Privacy</a></nav>';
String link(String t) => t.replaceAllMapped(RegExp(r'https://\S+'), (m) => '<a href="${m[0]}">${m[0]}</a>');
String legal(String title, List<(String, String)> parts) => '<header class="hero">${nav()}<div class="wrap"><h1 style="font-size:46px;padding:10px 0 34px">$title</h1></div></header><section><div class="wrap text"><p>Last updated $legalDate</p>${[for (final (h, t) in parts) '<h2>$h</h2><p>${link(t)}</p>'].join()}</div></section>';

void main() {
  const names = ['Living Room', 'Kitchen', 'Bedroom', 'Bathroom', 'Study', 'Playroom', 'Garden Room', 'Dining Hall'];
  final home = '''
<header class="hero">${nav()}<div class="wrap top"><div><h1>Roomlore<small>Home Design Match</small></h1><p>Solve colourful match-3 puzzles, earn coins, and bring a forgotten old house back to life one room at a time.</p><p class="note">Coming to Google Play. No ads, no purchases, no account.</p><a class="btn" href="#before">See a makeover</a></div>
<img src="img/room1a.png" width="900" height="920" alt="A bright living room with a teal sofa, a lit fireplace and a patterned rug"></div></header>
<section id="before"><div class="wrap"><h2>From dusty to darling</h2><p>Drag across the room to see what eight small jobs can do.</p>
<div class="cmp"><img src="img/room1a.png" width="900" height="920" alt="The living room after the makeover"><img class="old" src="img/room1before.png" width="900" height="920" alt="The same room before, faded and cracked"><i></i><input type="range" min="0" max="100" value="50" aria-label="Compare before and after" oninput="this.parentNode.style.setProperty('--x',this.value+'%')"></div></div></section>
<section class="sand"><div class="wrap two"><div><h2>Match, clear, decorate</h2><p>Line up lamps, cushions and mugs across 80 puzzles. Unpack boxes, sweep dust, and set off paint rollers, paint bombs and swatch fans. There are no timers and no lives to wait for.</p><div class="tiles">${[for (var k = 0; k < 6; k++) '<img src="img/tile$k.png" width="128" height="128" alt="">'].join()}</div></div>
<div><img id="look" src="img/room1b.png" width="900" height="920" alt="The living room in the chosen style"><div class="swatch" role="group" aria-label="Choose a style">${[for (final (k, n) in const [('a', 'Garden'), ('b', 'Coral'), ('c', 'Midnight')]) '<button aria-pressed="${k == 'b'}" onclick="look.src=\'img/room1$k.png\';for(const b of this.parentNode.children)b.setAttribute(\'aria-pressed\',b==this)">$n</button>'].join()}</div><p>Every piece comes in three styles. Mix them, and change your mind for free.</p></div></div></section>
<section><div class="wrap"><h2>Eight rooms, one story</h2><p>Theo has inherited Number 8, Lantern Row. With Mira the designer, you will find a page of his grandmother's notebook in every room you finish.</p><div class="rooms">${[for (var r = 0; r < 8; r++) '<figure><img loading="lazy" src="img/room${r + 1}a.png" width="900" height="920" alt="${names[r]} after its makeover">${names[r]}</figure>'].join()}</div></div></section>
<section class="sand"><div class="wrap"><h2>Free and private</h2><p>Roomlore has no ads and nothing to buy. It collects no data and plays without internet. <a href="privacy.html">Read the privacy policy</a>.</p></div></section>''';
  File('docs/site.css').writeAsStringSync(css);
  File('docs/index.html').writeAsStringSync(page(appTitle, 'A free offline match-3 game about restoring an old house, room by room. No ads, no purchases, no data collected.', home));
  File('docs/privacy.html').writeAsStringSync(page('Privacy policy | $appTitle', 'Roomlore collects no data.', legal('Privacy policy', privacyPolicy), path: 'privacy.html'));
  File('docs/terms.html').writeAsStringSync(page('Terms of service | $appTitle', 'Terms for playing Roomlore.', legal('Terms of service', terms), path: 'terms.html'));
  File('docs/.nojekyll').writeAsStringSync('');
}
