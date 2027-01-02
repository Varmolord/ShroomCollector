// Vesnička ve stromech podle schváleného návrhu: obří strom, prkenná plošina a dva domky. Kolize dělá WorldBuilder z jednoduchých dílů.
// Strom má poloměr 5,5 a plošina 15, v ploše se obojí násobí stejným měřítkem (Canopy.Scale), takže k sobě vždycky sedí.
import { T, R, seed, at, G, mesh, ico, box, lathe, limb } from './lib.js';
import { INFO, P, B, pick, windowF, doorF, gable, lantern, ivy, calm } from './town.js';
const PI = Math.PI, C = Math.cos, S = Math.sin, BARK = ['#6b4c38', '#624532', '#73533e'];
function tree() { seed(801); const r = 5.5, h = 64, g = G(lathe([[r * 2.1, 0], [r * 1.35, 4], [r * 1.08, 11], [r * .98, 26], [r * .9, h * .6], [r * .72, h * .85], [r * .5, h]], 16, BARK[0], .35));
  for (let i = 0; i < 8; i++) { const a = i * PI / 4 + R(0, .4), l = r * R(2.3, 3.4); g.add(limb([C(a) * r * .7, 6, S(a) * r * .7], [C(a) * l * .6, 1.9, S(a) * l * .6], r * .36, r * .28, pick(...BARK), 7, .15), limb([C(a) * l * .6, 1.9, S(a) * l * .6], [C(a) * l, -1.5, S(a) * l], r * .28, r * .1, pick(...BARK), 6, .12)); }
  for (let i = 0; i < 40; i++) { const a = R(0, 6.28), y = R(2, h * .7); g.add(at(box(.5, R(4, 11), .5, pick('#5a3f2e', '#7a5942'), .12), C(a) * r * (y < 11 ? 1.12 : .97), y + 3, S(a) * r * (y < 11 ? 1.12 : .97), 0, -a)); }
  for (let i = 0; i < 7; i++) { const a = i * .9 + R(0, .5), y = h * R(.74, .98), l = R(12, 20); g.add(limb([C(a) * r * .4, y, S(a) * r * .4], [C(a) * l, y + R(5, 11), S(a) * l], r * .3, r * .1, BARK[0], 6, .1)); }
  for (let i = 0; i < 54; i++) { const a = i * 2.4, t = (i + .5) / 54, yy = 1 - 2 * t, q = Math.sqrt(1 - yy * yy); g.add(at(ico(R(5, 7.6), ['#4f8040', '#5b8e49', '#6a9d52'][Math.floor(R(0, 2.99))], .13, 1), C(a) * q * R(15, 20), h + 10 + yy * 9, S(a) * q * R(15, 20))); }
  for (let i = 0; i < 5; i++) { const a = R(0, 6.28); g.add(at(ivy(4, R(7, 15)), C(a) * r * 1.07, R(0, 3), S(a) * r * 1.07, 0, PI / 2 - a)); } return g; }
// Plošina: horní strana prken je v y = 0.
function deck() { seed(803); const g = G(), r = 5.3, Q = 15, n = 34, y = -.2; for (let i = 0; i < n; i++) { const a = i / n * PI * 2, w = 2 * PI * Q / n; g.add(B(w * .97, .42, Q - r + .6, pick(P.plank, P.plank2, '#94714f'), C(a) * (r + Q) / 2, y - (i % 2) * .05, S(a) * (r + Q) / 2, 0, PI / 2 - a)); }
  for (let i = 0; i < 10; i++) { const a = i / 10 * PI * 2; g.add(limb([C(a) * r * .96, y - 6.5, S(a) * r * .96], [C(a) * (Q - .8), y - .4, S(a) * (Q - .8)], .34, .3, P.oak, 6, .03), B(.55, .55, Q - r, P.oak2, C(a) * (r + Q) / 2, y - .5, S(a) * (r + Q) / 2, 0, PI / 2 - a)); } return g; }
// Domek: prkenné stěny, došky nebo šindele, dveře čelem k +Z.
const hut = (name, sd, w, d, h, roof, c) => () => { seed(sd); const g = G(B(w, h, d, '#80603f', 0, h / 2, 0), B(w + .8, .5, d + .8, P.oak2, 0, .1, 0)), W = ['#8f6c4c', '#7f5e42', '#9a7654'];
  for (const s of [-1, 1]) { for (let i = 0; i < w; i++) g.add(B(.94, h, .24, pick(...W), -w / 2 + .5 + i, h / 2, s * (d / 2 + .08))); for (let i = 0; i < d; i++) g.add(B(.24, h, .94, pick(...W), s * (w / 2 + .08), h / 2, -d / 2 + .5 + i)); g.add(B(w + .8, .55, .6, P.oak, 0, h - .2, s * (d / 2 + .2))); }
  for (const a of [-1, 1]) for (const b of [-1, 1]) g.add(B(.85, h + .3, .85, P.oak, a * w / 2, h / 2, b * d / 2)); const sh = new T.Shape([[-d / 2, 0], [d / 2, 0], [0, d * .55]].map(p => new T.Vector2(...p))); for (const s of [-1, 1]) g.add(at(mesh(new T.ExtrudeGeometry(sh, { depth: .4, bevelEnabled: false }), '#80603f'), s * w / 2 - .2, h, 0, 0, PI / 2));
  const dx = -w * .16; g.add(at(gable(w, d, d * .55, roof, 1.4), 0, h, 0), at(doorF(2.8, 6, c, false), dx, .1, d / 2 + .25), at(windowF(2, 2.3, { flowers: true }), w * .28, h * .55, d / 2 + .35), at(windowF(2, 2.3), w / 2 + .3, h * .55, 0, 0, PI / 2), at(windowF(2, 2.3), -w / 2 - .3, h * .55, 0, 0, -PI / 2), at(lantern(), w * .06 + .6, 6.2, d / 2 + 1.2));
  INFO[name] = { Solid: [[w + .5, h, d + .5, 0, h / 2, 0], [w, d * .3, d * .7, 0, h + d * .15, 0]], Door: [dx, .1, d / 2 + .25, 2.8] }; return calm(g, 14); };
export const TREETOP = { CanopyTree: tree, CanopyDeck: deck, TreeHutA: hut('TreeHutA', 805, 11, 8, 8, 'thatch', '#5d7a55'), TreeHutB: hut('TreeHutB', 807, 9.4, 7, 7.6, 'shingle', '#476d8a') };
