// Batohy na zádech hráče. Záda jsou v rovině z = 0, batoh roste dozadu (+Z), střed trupu je v počátku a trup je 2 studs vysoký.
import { T, seed, mesh, at, G, lathe, ico, box, cyl, limb } from './lib.js';
import { good } from './stall.js';
const PI = Math.PI, C = Math.cos, S = Math.sin, GOLD = '#ffc62e';
const sc = (m, x, y, z) => { m.scale.set(x, y, z); return m; };
const ring = (r, t, c, x, y, z, rx = 0, ry = 0) => at(mesh(new T.TorusGeometry(r, t, 5, 14), c), x, y, z, rx, ry);
const round = (w, h, d, c, x, y, z, b = .18, rx = 0) => { const s = new T.Shape(), W = w / 2 - b, H = h / 2 - b; s.moveTo(-W - b, -H); s.lineTo(-W, -H - b); s.lineTo(W, -H - b); s.lineTo(W + b, -H); s.lineTo(W + b, H); s.lineTo(W, H + b); s.lineTo(-W, H + b); s.lineTo(-W - b, H); const g = new T.ExtrudeGeometry(s, { depth: d - 2 * b, bevelSize: b * .8, bevelThickness: b, bevelSegments: 1 }); g.translate(0, 0, -(d - 2 * b) / 2); return at(mesh(g, c), x, y, z, rx); };
const straps = (c, w = .16) => [-1, 1].flatMap(d => [limb([d * .55, .85, .1], [d * .6, 1.08, -.5], w * .6, w * .6, c, 5, 0), limb([d * .6, 1.08, -.5], [d * .6, .75, -1.1], w * .6, w * .6, c, 5, 0), limb([d * .6, .75, -1.1], [d * .72, -.45, -1.08], w * .6, w * .6, c, 5, 0), limb([d * .72, -.45, -1.08], [d * 1, -.7, -.45], w * .6, w * .6, c, 5, 0), limb([d * 1, -.7, -.45], [d * .7, -.7, .1], w * .6, w * .6, c, 5, 0)]);

function satchel() { seed(701); return G(...straps('#7a5236'), round(1.5, 1.15, .7, '#b98452', 0, -.1, .4), round(1.56, .62, .78, '#a06a3c', 0, .25, .42, .16), box(.28, .34, .12, GOLD, 0).translateY(.02).translateZ(.84), at(sc(ico(.2, '#7fae45', .02, 0), 1, .3, 1.6), .45, .62, .5, .2, .6), at(sc(ico(.18, '#94bd52', .02, 0), 1, .3, 1.5), .6, .58, .35, .1, -.5)); }

function leaf() { seed(703); const g = G(...straps('#5c7a34'), at(sc(ico(1, '#8fb552', .03, 2), .92, 1.05, .62), 0, .05, .6));
  // chlopeň z velkého listu se žilkami
  const l = sc(ico(1, '#5f9a3c', .03, 2), .95, 1.2, .3); g.add(at(l, 0, .45, .98, -.5)); g.add(limb([0, 1.35, .55], [0, -.35, 1.42], .06, .03, '#3f6f28', 5, 0)); for (const d of [-1, 1]) for (let i = 0; i < 3; i++) g.add(limb([0, 1 - i * .38, .82 + i * .17], [d * (.5 - i * .08), 1.1 - i * .42, .85 + i * .16], .035, .015, '#3f6f28', 4, 0));
  g.add(limb([0, 1.35, .55], [.15, 1.75, .4], .08, .05, '#3f6f28', 5, 0), at(ico(.17, '#e0452f', 0, 1), .45, -.45, 1.12), at(ico(.17, '#e0452f', 0, 1), .22, -.6, 1.17), at(ico(.15, '#ff6b4a', 0, 1), .5, -.7, 1.02)); return g; }

function cap() { seed(705); const g = G(...straps('#6b3a28'), at(lathe([[0, -1], [.75, -1], [.95, -.5], [.9, .4], [.8, .55]], 11, '#f4e4c4', .03), 0, 0, .85), at(lathe([[0, 1.35], [.6, 1.2], [1.2, .7], [1.35, .25], [1.1, .12], [0, .3]], 12, '#e0402f', .04), 0, .1, .85));
  for (const [a, r, y] of [[0, 0, 1.42], [.6, .75, 1.1], [2, .8, 1.08], [3.6, .8, 1.06], [5, .75, 1.1], [1.3, 1.15, .66], [2.9, 1.15, .64], [.1, 1.17, .62]]) g.add(at(sc(ico(.19, '#fff4e0', .02, 0), 1, .55, 1), S(a) * r, y + .1, .85 + C(a) * r));
  g.add(round(.95, .7, .4, '#dcc7a0', 0, -.5, 1.7, .12), at(ico(.11, GOLD, 0, 1), 0, -.3, 1.95)); return g; }

function basket() { seed(707); const W = '#c99a5b', W2 = '#a87840', g = G(...straps('#7a5236')); for (let r = 0; r < 6; r++) for (let i = 0; i < 12; i++) { const a = i / 12 * 2 * PI, q = .78 + r * .055; g.add(at(box(.44, .27, .14, (i + r) % 2 ? W : W2, .01), S(a) * q, -1 + r * .27, .98 + C(a) * q, 0, a)); }
  g.add(at(cyl(.8, .75, .12, 12, W2, 0), 0, -1.12, .98), ring(1.08, .1, '#8a5f32', 0, .58, .98, PI / 2), at(cyl(.95, .95, .1, 12, '#6f8f3c', .03), 0, .45, .98)); for (const d of [-1, 1]) g.add(ring(.2, .05, '#8a5f32', d * 1.12, .35, .98, 0, PI / 2));
  g.add(good('Red', 1.15, -.42, .45, .75), good('Honey', .9, .45, .45, .7), good('Morel', 1.1, .1, .45, 1.45), good('Moss', .8, -.5, .45, 1.4), at(sc(ico(.32, '#7fae45', .05, 0), 1.6, .25, .7), .75, .6, 1.4, .3, .5)); return g; }

function explorer() { seed(709); const M = '#2f7f78', D = '#225f5a', L = '#8a5a34', g = G(...straps(L, .2), round(1.75, 2.5, 1.25, M, 0, .15, .72, .28), round(1.82, .95, 1.45, '#3fa398', 0, 1.2, .74, .25), round(1.25, 1, .5, D, 0, -.45, 1.5, .16), round(1.3, .4, .58, '#3fa398', 0, .02, 1.5, .12));
  for (const d of [-1, 1]) g.add(round(.5, 1.3, .8, D, d * 1.08, -.3, .7, .14), at(box(.16, 1.5, .08, L, 0), d * .45, .7, 1.48, .06), at(box(.26, .26, .12, GOLD, 0), d * .45, .5, 1.54));
  g.add(at(cyl(.4, .4, 2.2, 10, '#e8893a', .02), 0, 1.95, .7, 0, 0, PI / 2), at(cyl(.24, .24, 2.26, 10, '#fbe6bd', 0), 0, 1.95, .7, 0, 0, PI / 2), ...[-.6, .6].map(x => at(cyl(.44, .44, .16, 10, L, 0), x, 1.95, .7, 0, 0, PI / 2)));
  // lucerna, pánvička a mapa
  g.add(limb([1.3, .55, .8], [1.5, .3, .9], .04, .04, '#3b3230', 4, 0), at(cyl(.2, .2, .4, 7, '#ffd37a', 0, { emissive: '#ffae3d', emissiveIntensity: 1.2 }), 1.52, -.1, .9), at(cyl(.12, .26, .16, 7, '#3b3230', 0), 1.52, .18, .9), at(cyl(.26, .26, .08, 7, '#3b3230', 0), 1.52, -.34, .9));
  g.add(at(cyl(.42, .36, .14, 10, '#4b4a52', 0), -1.42, .05, .9, 0, 0, PI / 2), limb([-1.42, .4, .9], [-1.42, 1.15, .9], .06, .06, '#4b4a52', 5, 0), at(cyl(.16, .16, 1.5, 8, '#fff1d0', .01), .95, 1.3, .35, 0, 0, -.12), at(cyl(.18, .18, .14, 8, '#c8442f', 0), .92, 1.35, .35, 0, 0, -.12)); return g; }

function royal() { seed(711); const P = '#6b3fa0', D = '#4f2b7a', g = G(...straps(GOLD, .2), round(1.85, 2.4, 1.35, P, 0, .1, .78, .32), round(1.95, 1, 1.55, '#8a57c4', 0, 1.05, .8, .28), round(1.3, 1.05, .5, D, 0, -.5, 1.58, .16));
  g.add(ring(.95, .09, GOLD, 0, .62, .82, PI / 2)); for (const d of [-1, 1]) g.add(round(.52, 1.35, .85, D, d * 1.14, -.3, .78, .16), at(cyl(.3, .3, .12, 8, GOLD, 0), d * 1.2, .5, .8), at(box(.14, 2.2, .1, GOLD, 0), d * .75, .1, 1.5));
  // zlatá koruna nahoře a houba v erbu
  g.add(at(lathe([[.62, 0], [.7, .4], [.6, .42], [.55, 0]], 10, GOLD, 0), 0, 1.6, .8)); for (let i = 0; i < 5; i++) { const a = i / 5 * 2 * PI; g.add(at(mesh(new T.ConeGeometry(.17, .5, 4), GOLD), S(a) * .62, 2.2, .8 + C(a) * .62), at(ico(.1, ['#ff5f8f', '#5ad1f0', '#8fe07a'][i % 3], 0, 1), S(a) * .62, 2.5, .8 + C(a) * .62)); } g.add(at(sc(ico(.5, '#c8442f', .02, 1), 1, .7, 1), 0, 1.95, .8));
  g.add(at(cyl(.4, .4, .12, 14, GOLD, 0), 0, -.42, 1.86, PI / 2), at(sc(ico(.26, '#e0402f', 0, 1), 1, .7, .4), 0, -.34, 1.94), at(box(.14, .24, .1, '#fff4e0', 0), 0, -.56, 1.94));
  // stužky
  for (const d of [-1, 1]) g.add(at(box(.34, 1.3, .06, '#d2475a', .04), d * .55, -1.55, 1.1, .12, 0, d * .12), at(box(.36, .12, .08, GOLD, 0), d * .63, -2.15, 1.18, .12, 0, d * .12)); return g; }

function roll() { seed(713); const g = G(at(cyl(.36, .36, 2.1, 10, '#3b8f86', .02), 0, -1.35, .75, 0, 0, PI / 2), at(cyl(.2, .2, 2.16, 10, '#f3dfb2', 0), 0, -1.35, .75, 0, 0, PI / 2)); for (const x of [-.6, .6]) g.add(at(cyl(.4, .4, .15, 10, '#8a5a34', 0), x, -1.35, .75, 0, 0, PI / 2), limb([x, -1, .75], [x, -.7, .5], .06, .06, '#8a5a34', 4, 0)); return g; }

export const PACKS = { PackSatchel: satchel, PackLeaf: leaf, PackCap: cap, PackBasket: basket, PackExplorer: explorer, PackRoyal: royal, PackRoll: roll };
