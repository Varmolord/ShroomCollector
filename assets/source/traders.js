import { T, R, seed, mesh, at, G, lathe, ico, box, cyl, limb } from './lib.js';
import { SHROOMS } from './shrooms.js';
import { good } from './stall.js';
import { octopus, boatStand, peacock, canopy } from './rooms.js';
// Obchodníci zón a jejich stánky. Čelem k +Z, pult má desku ve výšce 2.75. Ruce sedí na stejné kostře jako Mr. Porcini.
const J = (name, ...c) => { const g = G(...c); g.userData.joint = name; return g; };
const sc = (m, x, y, z) => { m.scale.set(x, y, z); return m; };
const C = Math.cos, S = Math.sin, PI = Math.PI, INK = '#2b2020', GOLD = '#ffc62e';
const glow = (c, i = 1.2) => ({ emissive: c, emissiveIntensity: i });
const ring = (r, t, c, x, y, z, rx = PI / 2, ry = 0, o) => at(mesh(new T.TorusGeometry(r, t, 5, 16), c, o), x, y, z, rx, ry);
const coin = () => J('Item', at(cyl(.5, .5, .14, 10, GOLD, 0, { metalness: .4, roughness: .35 }), 2.8, 4.95, 2.45, 1.35, 0, .2));
const arms = (c, h, r = .4, hand = () => ico(.46, h, .08)) => [
  J('ArmR', limb([1.45, 3, .3], [2.6, 2.7, 1.5], r, r * .85, c)), J('ForeR', limb([2.6, 2.7, 1.5], [2.75, 4, 2.3], r * .85, r * .75, c), at(hand(), 2.75, 4.2, 2.4)),
  J('ArmL', limb([-1.45, 3, .3], [-2.6, 2.5, 1.2], r, r * .85, c)), J('ForeL', limb([-2.6, 2.5, 1.2], [-2.45, 2.95, 2.5], r * .85, r * .78, c), at(hand(), -2.45, 2.95, 2.55))];
const eye = (x, y, z, r = .2) => J('Eyes', at(ico(r, INK, 0, 2, { roughness: .3 }), x, y, z), at(ico(r * .34, '#ffffff', 0, 1, glow('#ffffff', .4)), x + r * .35, y + r * .4, z + r * .8));
const board = (y, z, w, c, rim) => [at(box(w, 1.8, .3, c, .06), 0, y, z), at(box(w + .3, .2, .42, rim, .03), 0, y + .95, z), at(box(w + .3, .2, .42, rim, .03), 0, y - .95, z)];
const coinSign = (x, y, z) => at(cyl(.6, .6, .2, 12, GOLD, 0, { metalness: .3, roughness: .4 }), x, y, z, PI / 2);

// Paže s vlastní kostrou: rig = { R: [rameno, loket, ruka], L: [...] }
const armsAt = (rig, c, h, q, hand) => ['R', 'L'].flatMap(k => { const [A, E, H] = rig[k]; return [J('Arm' + k, limb(A, E, q, q * .85, c)), J('Fore' + k, limb(E, H, q * .85, q * .75, c), at(hand(k), ...H))]; });
// Drobnosti (kapky, jiskry, mince), které animace rozmisťuje sama. Stojí v počátku.
const bits = (name, n, make) => Array.from({ length: n }, (_, i) => J(name + i, make(i)));
const goldCoin = (k = .42) => at(cyl(k, k, .13, 10, GOLD, 0, { metalness: .4, roughness: .35 }), 0, 0, 0, PI / 2);

function walrus() { seed(501); const F = '#8f7567', F2 = '#a98d7c', L = '#d9c4ae', g = G();
  g.add(lathe([[0, 0], [2.05, 0], [2.45, 1.1], [2.2, 2.8], [1.75, 4], [0, 4.4]], 12, F, .06), lathe([[2.4, .3], [2.72, 1.1], [2.46, 2.8], [1.95, 3.9]], 12, '#2f6f9a', .02, {}, .38, 5.52));
  for (const y of [1.2, 2.2, 3.1]) g.add(at(ico(.17, GOLD, 0, 1), .62, y, 2.5 - (y - 1) * .16));
  g.add(at(ico(1.75, F, .04, 2), 0, 4.9, .25));
  for (const d of [-1, 1]) { g.add(at(sc(ico(.78, L, .05, 2), 1, .8, .85), d * .56, 4.4, 1.62), at(cyl(.24, .06, 1.7, 7, '#fff6e2', .01), d * .55, 3.45, 2.5, -.14, 0, d * .06), eye(d * .78, 5.35, 1.68)); g.add(at(box(.6, .16, .26, '#5f4b41', .03), d * .8, 5.82, 1.55, 0, 0, d * -.2)); for (let i = 0; i < 3; i++) g.add(limb([d * .85, 4.5 - i * .17, 2.1], [d * 1.85, 4.75 - i * .34, 2.2], .035, .015, '#fff6e2', 3, 0)); }
  g.add(at(sc(ico(.33, INK, .03, 1), 1.2, .8, .8), 0, 4.88, 2.05));
  g.add(ring(1.6, .4, '#e2574c', 0, 3.6, .1, PI / 2 + .08), at(box(.75, 1.9, .28, '#e2574c', .05), -1.05, 2.85, 2.2, -.12, 0, -.1), at(box(.78, .28, .3, '#fff2dc', .03), -1.12, 2.3, 2.28, -.12, 0, -.1));
  g.add(J('Hat', at(lathe([[1.62, -.1], [1.55, .7], [1.05, 1.45], [0, 1.75]], 12, '#2f9c8f', .04), 0, 5.75, .1, -.12), at(lathe([[1.62, -.25], [1.85, -.1], [1.85, .35], [1.58, .45]], 12, '#f4f9fc', .05), 0, 5.75, .1, -.12), at(ico(.52, '#f4f9fc', .14), 0, 7.6, -.12)));
  g.add(...arms(F2, F, .5, () => sc(ico(.55, F, .05, 1), 1.15, .7, 1.1)), ...bits('Coin', 1, () => goldCoin(.46)), ...bits('Puff', 4, () => ico(.4, '#ffffff', .1, 1, { transparent: true, opacity: .55 }))); return g; }

function sled() { seed(503); const W = '#7a5140', L = '#b98a5e', SN = '#f4f9fc', ICE = '#a9dcf0', g = G();
  for (const z of [-2.6, 4.2]) { g.add(limb([-6.8, .25, z], [6.2, .25, z], .24, .24, W, 6, .03)); for (let i = 0; i < 7; i++) { const a = -PI / 2 + i * .55, b = a + .55, q = 1.3; g.add(limb([6.2 + C(a) * q, 1.55 + S(a) * q, z], [6.2 + C(b) * q, 1.55 + S(b) * q, z], .24, .22, W, 6, 0)); } }
  g.add(at(box(12.4, .3, 7.4, L, .06), -.3, .75, .8));
  for (let i = 0; i < 6; i++) for (let k = 0; k < 2; k++) g.add(at(box(1.85, .86, 1.4, k + i & 1 ? ICE : '#c6ebf7', .07, { roughness: .35 }), -4.9 + i * 1.92 + (k ? .15 : 0), 1.32 + k * .88, 3.3));
  g.add(at(box(11.8, .28, 2.5, L, .05), 0, 2.72, 3.2), at(box(11.9, .16, .5, SN, .08), 0, 2.9, 4.3));
  for (const x of [-5.4, 5.4]) for (const z of [-2.2, 3.6]) g.add(limb([x, .8, z], [x, 7.6, z], .3, .26, '#ece8dd', 7, .04), at(cyl(.32, .32, .16, 7, '#3a3634', .02), x, 4 + z * .2, z), at(cyl(.32, .32, .16, 7, '#3a3634', .02), x, 6, z));
  for (const d of [-1, 1]) { g.add(at(box(8.2, .3, 8.2, W, .05), d * 3.15, 9.35, .7, 0, 0, d * -.62), at(box(8.5, .75, 8.8, SN, .22), d * 3.2, 9.85, .7, 0, 0, d * -.62)); for (let i = 0; i < 6; i++) { const x = d * (.9 + i * 1.05), y = 11.3 - Math.abs(x) * .72; g.add(at(mesh(new T.ConeGeometry(.17, .8 + (i * 7 % 3) * .4, 5), ICE, { roughness: .3 }), x, y - .55, 4.85, PI)); } }
  g.add(at(sc(ico(.9, SN, .1), 1.4, .7, 5), 0, 12.35, .7));
  const f = G(); for (let i = 0; i < 3; i++) { f.add(at(box(.26, 3, .24, '#e9f8ff', 0), 0, 0, 0, 0, 0, i * PI / 3)); for (const d of [-1, 1]) for (const q of [-1, 1]) f.add(at(G(at(box(.2, .7, .22, '#e9f8ff', 0), q * .25, d * .95, 0, 0, 0, q * d * -.8)), 0, 0, 0, 0, 0, i * PI / 3)); } g.add(at(cyl(1.75, 1.75, .3, 14, '#2f6f9a', .03), 0, 9.5, 5.05, PI / 2), at(f, 0, 9.5, 5.3));
  for (const x of [-4.3, 4.3]) g.add(limb([x, 7.7, 4.2], [x, 6.9, 4.2], .05, .05, '#3b3230'), at(cyl(.15, .55, .35, 6, '#3b3230', 0), x, 6.8, 4.2), at(cyl(.42, .38, .8, 6, '#ffd37a', 0, glow('#ffae3d', 1.4)), x, 6.25, 4.2), at(cyl(.5, .5, .14, 6, '#3b3230', 0), x, 5.8, 4.2));
  g.add(good('Iced', 1.7, -4.4, 2.9, 3), good('Snowcap', 1.5, -2.9, 2.9, 3.6, .5), good('Frostbell', 1.9, 3.2, 2.9, 3.1), good('Igloo', 1.5, 4.8, 2.9, 3.3, -.3));
  g.add(at(lathe([[0, 0], [1, 0], [1.25, 1.1], [1, 2.2], [0, 2.2]], 9, W, .04), -8.2, 0, 3.6), ring(1.16, .1, '#4b4446', -8.2, .6, 3.6), ring(1.16, .1, '#4b4446', -8.2, 1.65, 3.6)); for (let i = 0; i < 4; i++) g.add(at(G(sc(ico(.5, '#7fb4cc', .03, 1), .55, 1.3, .35), at(mesh(new T.ConeGeometry(.35, .45, 4), '#5f98b4'), 0, .8, 0, PI)), -8.5 + (i % 2) * .6, 2.5, 3.3 + (i >> 1) * .6, 0, i, .25 - i * .15));
  for (const [x, z, r] of [[-7.4, 5.8, .9], [8.6, 4.4, 1.1], [7.4, 5.6, .7]]) g.add(at(sc(ico(r, SN, .12), 1, .7, 1), x, r * .35, z)); return g; }

function fennec() { seed(511); const F = '#eec283', W = '#fff3dc', RD = '#d2573a', TQ = '#1f9aa0', NV = '#2d4a6b', g = G();
  // létající koberec z pruhů, které se vlní
  for (let i = 0; i < 7; i++) { const x = -2.85 + i * .95; g.add(J('Rug' + i, at(box(.97, .16, 3.9, i % 6 ? '#b5433a' : GOLD, 0), x, 2.75, .1), i % 6 ? at(box(.97, .18, 3.1, i % 2 ? '#1f7f86' : '#e9b85c', 0), x, 2.76, .1) : null, ...(i % 6 ? [] : [0, 1, 2, 3, 4, 5].map(k => at(box(.55, .08, .16, '#fbe6bd', 0), x + (i ? .7 : -.7), 2.74, -1.55 + k * .66))))); }
  // zkřížené nohy, vesta, košile
  for (const d of [-1, 1]) g.add(limb([d * .5, 3.35, -.1], [d * 1.75, 3.3, .75], .52, .42, NV), limb([d * 1.75, 3.3, .75], [d * -.25, 3.15, 1.45], .4, .3, NV), at(sc(ico(.36, '#8a5a34', .04, 1), 1.4, .75, .9), d * -.55, 3.15, 1.6));
  g.add(lathe([[0, 0], [1.05, 0], [1.12, .7], [.82, 2.1], [.6, 2.4], [0, 2.4]], 11, W, .03), at(lathe([[1.16, .05], [1.24, .7], [.95, 2.1], [.72, 2.45]], 11, RD, .02, {}, .45, 5.38), 0, 0, 0)); [g.children.at(-1), g.children.at(-2)].forEach(m => m.position.y = 3.1); g.add(at(box(2.2, .34, 1.9, GOLD, .04), 0, 3.42, 0));
  // šátek s vlajícím cípem
  g.add(ring(.78, .3, TQ, 0, 5.4, .1, PI / 2 + .1), J('Scarf', limb([-.5, 5.4, -.6], [-1.5, 5.15, -1.5], .3, .34, TQ, 5), limb([-1.5, 5.15, -1.5], [-2.6, 5.4, -1.8], .34, .1, TQ, 5)));
  // hlava s čumákem, chlupatými tvářemi a obřími ušima
  g.add(at(sc(ico(1.35, F, .03, 2), 1.14, .92, 1), 0, 6.65, .2), at(sc(ico(.62, W, .03, 1), 1, .72, 1.25), 0, 6.3, 1.3), at(ico(.2, INK, .02, 1), 0, 6.48, 2.02));
  for (const d of [-1, 1]) { for (let i = 0; i < 3; i++) g.add(limb([d * 1, 6.35 - i * .16, .7], [d * (1.95 - i * .22), 6.25 - i * .32, .55], .32, .03, W, 5, 0)); g.add(eye(d * .66, 6.88, 1.32, .27), limb([d * .4, 7.35, 1.28], [d * .92, 7.32, 1.08], .07, .04, '#a8713f', 4, 0));
    g.add(J(d > 0 ? 'EarR' : 'EarL', at(sc(lathe([[0, 0], [.72, .1], [.95, 1.3], [.6, 2.6], [0, 3.5]], 8, F, .02), 1, 1, .34), d * .85, 7.35, 0, 0, 0, d * -.42), at(sc(lathe([[0, .3], [.45, .4], [.62, 1.3], [.36, 2.4], [0, 3]], 8, '#f4a78f', .01), 1, 1, .3), d * .87, 7.35, .17, 0, 0, d * -.42))); }
  g.add(at(mesh(new T.ConeGeometry(.28, .9, 5), F), 0, 7.95, .6, .5)); // čupřina
  // pilotní brýle na čele
  for (const d of [-1, 1]) g.add(at(cyl(.4, .4, .26, 10, '#8a5a34', 0), d * .46, 7.6, 1.05, PI / 2 - .5), at(cyl(.3, .3, .3, 10, '#ffb84d', 0, glow('#ff9d2e', .35)), d * .46, 7.62, 1.09, PI / 2 - .5)); g.add(ring(1.32, .1, '#5e3726', 0, 7.35, .15, PI / 2 - .25));
  g.add(J('Tail', limb([.6, 3.3, -.9], [2, 3.7, -1.3], .3, .62, F), at(sc(ico(.95, F, .08, 1), .95, 1.35, .95), 2.6, 4.7, -1.3, 0, 0, -.3), at(sc(ico(.62, W, .08, 1), .9, 1.3, .9), 3, 5.85, -1.3, 0, 0, -.3)));
  const rig = { R: [[.85, 4.95, .2], [1.75, 4.15, .9], [1.9, 4.6, 2]], L: [[-.85, 4.95, .2], [-1.75, 4.15, .9], [-1.9, 4.6, 2]] }; g.userData.rig = rig; g.add(...armsAt(rig, W, F, .27, () => ico(.34, F, .04, 1)), ...bits('Coin', 6, () => goldCoin(.36))); return g; }

function tent() { seed(513); const P = '#7c5b41', g = G(), A = '#e0703c', B = '#fbe6bd', K = '#c4502f';
  g.add(at(box(14, .14, 9.5, '#b5433a', .03), 0, .1, 1.4), at(box(12.8, .16, 8.3, '#e9b85c', .02), 0, .12, 1.4), at(box(12, .18, 7.5, '#1f7f86', .02), 0, .14, 1.4)); for (let i = 0; i < 14; i++) for (const d of [-1, 1]) g.add(at(box(.12, .1, .7, '#fbe6bd', 0), d * 6.7 + d * .4, .1, -2.4 + i * .55, 0, PI / 2));
  // pult: dvě truhly a dlouhá deska s kobercem
  for (const x of [-4.1, 0, 4.1]) { g.add(at(box(2.9, 2.2, 2, x ? '#9a6c48' : '#8a5f3f', .05), x, 1.2, 3.2)); for (const d of [-1, 1]) g.add(at(box(.3, 2.3, 2.1, GOLD, .02), x + d * 1.1, 1.2, 3.2)); g.add(at(box(.6, .6, .2, GOLD, .02), x, 1.7, 4.25)); }
  g.add(at(box(12, .28, 2.6, '#a9784a', .05), 0, 2.55, 3.2), at(box(4.6, .14, 2.75, K, .02), 0, 2.72, 3.2), at(box(4.6, 1.3, .1, K, .03), 0, 2.1, 4.58), at(box(4.6, .22, .13, GOLD, .02), 0, 1.75, 4.6)); for (let i = 0; i < 8; i++) g.add(at(box(.14, .4, .08, GOLD, 0), -2.05 + i * .585, 1.28, 4.6));
  // stan: plachta ze čtyř stran k vysokému hrotu
  const top = [0, 17, .6], q = [[-7, 11.4, 5], [7, 11.4, 5], [7, 11.4, -3.6], [-7, 11.4, -3.6]], tri = (a, b, c, col) => { const o = new T.BufferGeometry(); o.setAttribute('position', new T.Float32BufferAttribute([...a, ...b, ...c], 3)); return mesh(o, col); }, mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
  q.forEach((a, k) => { const b = q[(k + 1) % 4], n = k % 2 ? 6 : 10; for (let i = 0; i < n; i++) { const u = mix(a, b, i / n), w = mix(a, b, (i + 1) / n), col = i % 2 ? B : A, mu = mix(top, u, .5), mw = mix(top, w, .5); mu[1] -= 1; mw[1] -= 1; g.add(tri(top, mu, mw, col), tri(mu, u, w, col), tri(mu, w, mw, col)); const tip = mix(u, w, .5); tip[1] -= 1.1; g.add(tri(u, tip, w, col)); } g.add(limb(a, b, .13, .13, P, 5, .02), limb([a[0], 0, a[2]], a, .26, .22, P, 6, .04)); });
  g.add(limb([0, 16.6, .6], [0, 18.2, .6], .15, .1, P), at(ico(.4, GOLD, 0, 1), 0, 18.3, .6), at(box(1.7, .8, .06, '#1f9aa0', .05), .95, 17.7, .6));
  g.add(at(G(...board(0, 0, 4.6, '#a9784a', P), coinSign(1.3, 0, .2), at(mesh(new T.CircleGeometry(.62, 12), '#ff9d2e'), -1.2, 0, .2), ...[0, 1, 2, 3, 4, 5, 6, 7].map(i => at(box(.16, .36, .1, '#ffcf4a', 0), -1.2 + S(i * PI / 4) * .82, C(i * PI / 4) * .82, .2, 0, 0, -i * PI / 4))), 0, 12.6, 5.1, -.15));
  const pot = (x, z, k, c, c2) => g.add(at(sc(lathe([[0, 0], [.7, 0], [1.15, .9], [1, 1.7], [.5, 2.2], [.72, 2.55], [.5, 2.5]], 10, c, .04), k, k, k), x, 0, z), ring(1.08 * k, .13 * k, c2, x, 1.2 * k, z)); pot(-7.8, 4.6, 1, '#c46a3c', '#fbe6bd'); pot(-9.3, 3.4, .7, '#d98a4e', '#1f9aa0'); pot(7.9, 4.8, .85, '#b0563a', GOLD); pot(9.3, 3.5, 1.15, '#d98a4e', '#fbe6bd');
  g.add(at(good('Cactus', 2.2, 0, 0, 0), 7.9, 1.9, 4.8));
  g.add(good('Sun', 1.8, -4.6, 2.7, 3.2), good('Dune', 1.7, -2.9, 2.75, 3.5, .4), good('Cactus', 1.7, 3.1, 2.7, 3.4), good('Fossil', 1.9, 4.8, 2.7, 3.1, -.3)); return g; }

function chameleon() { seed(521); const F = '#4fbf6a', F2 = '#8fe07a', g = G(), skin = (...m) => { m.forEach(x => x.traverse(q => q.userData.skin = true)); return m; };
  g.add(...skin(lathe([[0, 0], [1.6, 0], [1.85, 1], [1.55, 2.6], [1.1, 3.8], [0, 4]], 11, F, .05)), lathe([[1.94, .9], [1.72, 2.5], [1.32, 3.5]], 11, '#a04fd0', .03, {}, .5, 5.28), lathe([[1.3, .2], [1.72, 1], [1.5, 2.6], [1.1, 3.7]], 5, '#fff3cf', .02, {}, -.5, 1));
  for (const [y, z] of [[1.4, 1.95], [2.3, 1.78]]) g.add(at(ico(.17, GOLD, 0, 1), 0, y, z));
  g.add(...skin(at(sc(ico(1.35, F, .05, 2), 1.1, .9, 1.25), 0, 4.75, .35), at(sc(ico(.9, F, .05, 1), .95, .6, 1), 0, 4.4, 1.35)));
  const crest = lathe([[1.15, 0], [.8, 1], [0, 2.3]], 8, F2, .06); g.add(at(sc(crest, .8, 1, 1.1), 0, 5.35, -.55, -.55)); skin(crest); for (let i = 0; i < 5; i++) g.add(at(mesh(new T.ConeGeometry(.2, .55, 4), ['#ff6b5a', '#ffb02e', '#ffe14a', '#5ab8f0', '#a76be0'][i]), 0, 6.2 + .28 * i - i * i * .1, .55 - i * .5, -.3 - i * .15));
  for (const d of [-1, 1]) g.add(J(d > 0 ? 'EyeR' : 'EyeL', at(ico(.66, '#ffd84a', .02, 2), d * 1.15, 5.15, 1), at(ico(.43, '#fff6dc', 0, 1), d * 1.32, 5.2, 1.38), at(ico(.24, INK, 0, 1), d * 1.42, 5.23, 1.68)));
  g.add(limb([-.75, 4.05, 1.95], [0, 3.9, 2.22], .06, .06, '#2f7a45', 4, 0), limb([0, 3.9, 2.22], [.75, 4.05, 1.95], .06, .06, '#2f7a45', 4, 0));
  for (const d of [-1, 1]) g.add(at(mesh(new T.ConeGeometry(.36, .85, 4), '#ff5fa2'), d * .45, 3.45, 1.55, 0, 0, d * PI / 2)); g.add(at(ico(.2, '#ffe14a', 0, 1), 0, 3.45, 1.65));
  { let last = [0, .9, -1.5]; const t = G(); for (let i = 0; i < 22; i++) { const a = -PI * .5 + i * .4, r = 1.45 - i * .055, p = [0, 2.3 + S(a) * r, -3 - C(a) * r]; const l = limb(last, p, .36 - i * .01, .35 - i * .01, i % 4 < 2 ? F : F2, 6, 0); if (i % 4 < 2) skin(l); t.add(l); last = p; } g.add(J('Tail', at(t, .7, 0, .4, 0, -.7))); }
  const a = arms(F, F2, .3, () => ico(.4, F2, .06)); a.forEach(j => skin(j)); g.add(...a);
  g.add(J('Hat', at(cyl(.95, .95, .14, 12, '#ff5fa2', 0), .35, 6.15, .5, .1, 0, -.18), at(cyl(.62, .6, .95, 12, '#ffffff', 0), .44, 6.65, .5, .1, 0, -.18), at(cyl(.65, .65, .24, 12, '#5ab8f0', 0), .4, 6.38, .5, .1, 0, -.18))); { const c = G(); for (let i = 0; i < 8; i++) c.add(at(cyl(.15, .15, .5, 8, i % 2 ? '#ff5f8f' : '#ffffff', 0), 0, -1.4 + i * .5, 0)); for (let i = 0; i < 6; i++) { const a = i * PI / 5, b = a + PI / 5; if (i < 5) c.add(limb([.5 - C(a) * .5, 2.3 + S(a) * .5, 0], [.5 - C(b) * .5, 2.3 + S(b) * .5, 0], .15, .15, i % 2 ? '#ffffff' : '#ff5f8f', 7, 0)); } g.add(J('Cane', c), ...bits('Conf', 12, i => at(box(.22, .3, .05, ['#ee4256', '#ffd21f', '#5fc24a', '#3d95dc', '#a758e0', '#ff8a2e'][i % 6], 0), 0, 0, 0)), ...bits('Coin', 5, () => goldCoin(.36)), J('Snack', (() => { const m = SHROOMS.MushCandy(); m.scale.setScalar(.27); return m; })())); }
  return g; }

function carousel() { seed(523); const RB = ['#ee4256', '#ff8a2e', '#ffd21f', '#5fc24a', '#3d95dc', '#a758e0'], g = G(), N = 12, Q = 6.4;
  g.add(at(cyl(7.4, 7.7, .5, 24, '#fff3e0', .02), 0, .2, 0), at(cyl(7, 7, .2, 24, '#f7a8c8', .02), 0, .5, 0));
  // kulatý pult ze tří čtvrtin
  for (let i = 0; i < 12; i++) { const a = -PI * .02 + i / 11 * PI * 1.04, x = C(a), z = S(a); g.add(at(box(1.62, 2, .5, RB[i % 6], .02), x * 5, 1.6, z * 4.1, 0, PI / 2 - a), at(box(1.75, .3, 1.7, '#fff3e0', .02), x * 4.8, 2.7, z * 3.9, 0, PI / 2 - a)); }
  // kuželová střecha
  const tri = (P, c) => { const o = new T.BufferGeometry(); o.setAttribute('position', new T.Float32BufferAttribute(P.flat(), 3)); return mesh(o, c); }; for (let i = 0; i < N; i++) { const a = i / N * 2 * PI, b = (i + 1) / N * 2 * PI, m = (a + b) / 2, c = RB[i % 6], p = [C(a) * 7.3, 9.4, S(a) * 7.3], q = [C(b) * 7.3, 9.4, S(b) * 7.3], u = [C(a) * 3, 11.9, S(a) * 3], v = [C(b) * 3, 11.9, S(b) * 3], t = [0, 14.9, 0], e = [C(m) * 7.3, 7.4, S(m) * 7.3], c2 = i % 2 ? c : c; g.add(tri([t, u, v], c2), tri([u, p, q], c2), tri([u, q, v], c2)); const h = G(at(sc(mesh(new T.CylinderGeometry(1.88, 1.88, .16, 10, 1, false, 0, PI), i % 2 ? '#fff3e0' : c), 1, 1, .62), 0, 0, 0, PI / 2, -PI / 2, 0)); g.add(at(h, C(m) * 7.06, 9.45, S(m) * 7.06, 0, PI / 2 - m, 0)); }
  g.add(at(ico(.75, '#ff5fa2', 0, 2), 0, 15.2, 0), limb([0, 15.8, 0], [0, 16.9, 0], .08, .06, '#ffffff'), at(box(1.4, .7, .06, '#ffd21f', .04), .75, 16.5, 0));
  // cukrové tyče
  for (const a of [.32, 1.02, 2.12, 2.82, 4, 5.4]) { const x = C(a) * Q, z = S(a) * Q * (a < PI ? .98 : 1); for (let i = 0; i < 11; i++) g.add(at(cyl(.27, .27, .8, 10, i % 2 ? '#ff5f8f' : '#ffffff', 0), x, .9 + i * .8, z)); g.add(at(ico(.42, GOLD, 0, 1), x, .9, z)); }
  for (let i = 0; i < 16; i++) { const a = i / 16 * 2 * PI; g.add(at(ico(.22, '#fff0a0', 0, 1, glow('#ffd95e', 1.2)), C(a) * 7.4, 9.6, S(a) * 7.4)); }
  g.add(at(G(at(cyl(1.5, 1.5, .3, 16, '#ffffff', 0), 0, 0, 0, PI / 2), at(cyl(1.2, 1.2, .36, 16, '#a758e0', 0), 0, 0, 0, PI / 2), coinSign(0, 0, .15)), 0, 11.4, 5.3, -.55));
  const jar = (x, z, c) => { g.add(at(cyl(.62, .62, 1.3, 12, '#dff4ff', 0, { transparent: true, opacity: .4 }), x, 3.5, z), at(cyl(.68, .68, .22, 12, c, 0), x, 4.25, z)); for (let i = 0; i < 9; i++) g.add(at(ico(.2, RB[(i * 5) % 6], 0, 1), x + C(i * 2.4) * .33, 3.05 + (i / 3 | 0) * .33, z + S(i * 2.4) * .33)); }; jar(-3.6, 3.1, '#ff5fa2'); jar(3.55, 3.1, '#3d95dc');
  g.add(good('Rainbow', 1.6, -1.9, 2.85, 4), good('Candy', 1.8, 0, 2.85, 4.2), good('Crystal', 1.6, 1.8, 2.85, 4), good('Lantern', 1.8, 4.9, 2.85, 1.7)); return g; }

function frog() { seed(531); const F = '#6f9a44', F2 = '#86b155', B = '#dfe3a0', g = G();
  g.add(lathe([[0, 0], [2.1, 0], [2.3, 1], [2, 2.6], [1.5, 3.5], [0, 3.7]], 12, F, .07), lathe([[2.55, .7], [2.26, 2.6], [1.75, 3.5]], 12, '#6b3f5c', .02, {}, .42, 5.44), lathe([[2.18, .1], [2.42, 1], [2.13, 2.6], [1.62, 3.45]], 6, B, .02, {}, -.5, 1), at(ico(.17, GOLD, 0, 1), .95, 1.5, 2.15), at(ico(.17, GOLD, 0, 1), .85, 2.4, 1.95));
  g.add(limb([.9, 1.9, 2.2], [1.8, 1.7, 1.75], .04, .04, GOLD, 4, 0));
  g.add(at(sc(ico(1.75, F, .04, 2), 1.3, .78, 1), 0, 4.5, .3), at(sc(ico(1.72, B, .03, 2), 1.22, .5, .98), 0, 4.02, .36), J('Throat', at(sc(ico(1, '#eef0b8', .03, 2), 1.15, .7, .8), 0, 3.5, 1.25)));
  { let l = null; for (let i = 0; i <= 10; i++) { const a = -1.15 + i * .23, p = [S(a) * 2.24, 4.2 + Math.abs(a) ** 2 * .22, .32 + C(a) * 1.72]; if (l) g.add(limb(l, p, .06, .06, '#46662b', 4, 0)); l = p; } }
  for (const d of [-1, 1]) { g.add(at(ico(.78, F2, .03, 2), d * 1.15, 5.65, .55), at(ico(.55, '#ffe38a', 0, 2), d * 1.18, 5.7, .92), J('Eyes', at(sc(ico(.3, INK, 0, 1), 1.5, .72, .6), d * 1.2, 5.7, 1.36))); g.add(J('Lids', at(sc(mesh(new T.SphereGeometry(.68, 10, 5, 0, PI * 2, 0, 1.25), F), 1, 1, 1), d * 1.18, 5.72, .9, .18))); g.add(at(ico(.07, '#46662b', 0, 0), d * .25, 4.85, 2.05)); }
  for (const [x, y, z] of [[1.5, 4.9, 1.3], [-1.75, 4.75, 1.05], [-.5, 5.4, 1.45], [2, 4.6, .4]]) g.add(at(ico(.16, '#557a33', .03, 0), x, y, z));
  g.add(J('Hat', at(cyl(1.35, 1.4, .16, 12, '#3a2f45', .05), .05, 6.05, -.35, -.1, 0, .1), at(cyl(.98, .85, 1.7, 11, '#443752', .07), -.02, 6.95, -.4, -.1, 0, .14), at(cyl(.93, .9, .34, 11, '#a7c93a', .02), .03, 6.35, -.37, -.1, 0, .12), at(limb([0, 0, 0], [.5, 1.3, 0], .1, .02, '#e8893a', 4, 0), .75, 6.4, .2)));
  g.add(...arms('#7fa94e', F2, .36, () => G(ico(.4, F2, .05, 1), ...[-1, 0, 1].map(i => at(ico(.2, '#a9cf6c', 0, 1), i * .32, .32, .1)))), ...bits('Coin', 1, () => goldCoin(.42))); g.add(J('Tongue', at(cyl(.17, .17, 1, 7, '#ff6f91', 0), 0, 0, .5, PI / 2)), J('Tip', ico(.34, '#ff6f91', 0, 1)), J('Fly', ico(.2, INK, 0, 0), at(sc(ico(.16, '#dff4ff', 0, 0), 1.3, .3, .7), .16, .12, 0, 0, 0, .4), at(sc(ico(.16, '#dff4ff', 0, 0), 1.3, .3, .7), -.16, .12, 0, 0, 0, -.4))); return g; }

function raft() { seed(533); const W = '#66553f', W2 = '#7a664b', M = '#6f8f3c', g = G();
  for (let i = 0; i < 9; i++) g.add(at(cyl(.62, .66, 15 + R(-1, 1), 8, i % 2 ? W : W2, .07), R(-.3, .3), .5, -3.4 + i * 1.18, 0, 0, PI / 2)); for (const x of [-5, 5]) g.add(ring(.8, .1, '#c9b27a', x, .5, 6, 0, PI / 2), limb([x, 1.15, -3.6], [x, 1.15, 6.2], .1, .1, '#c9b27a', 5, .02));
  // pult je stará loďka
  { const N = 14; for (let i = 0; i < N; i++) { const u = -1 + 2 * i / N, w = -1 + 2 * (i + 1) / N, d = t => 1.25 * Math.sqrt(Math.max(.03, 1 - t ** 4)), y = t => t ** 4 * 1.1; for (const [k, c] of [[1, '#8b5a3a'], [.72, '#a56d45']]) for (const s of [-1, 1]) { const q = [[u * 6.4, 2.65 + y(u), s * d(u)], [w * 6.4, 2.65 + y(w), s * d(w)], [w * 6, 1.05 + y(w) * .8, s * d(w) * .45], [u * 6, 1.05 + y(u) * .8, s * d(u) * .45]].map(p => [p[0], p[1], p[2] * (k == 1 ? 1 : .9) + 3.35]); if (k == 1) { const o = new T.BufferGeometry(); o.setAttribute('position', new T.Float32BufferAttribute([...q[0], ...q[1], ...q[2], ...q[0], ...q[2], ...q[3]], 3)); g.add(mesh(o, i % 2 ? c : '#955f3d'), limb(q[0], q[1], .13, .13, '#5f4230', 5, 0)); } } } g.add(at(box(10.6, .22, 2.1, '#a9784a', .05), 0, 2.62, 3.35)); }
  // křivé kůly a došková střecha s mechem
  const P = [[-5.6, 3.9, -.5, 9.9], [5.6, 3.9, .3, 10.6], [5.4, -2.6, .2, 11.2], [-5.4, -2.6, -.2, 10.8]]; for (const [x, z, l, h] of P) g.add(limb([x, .6, z], [x + l * .6, h * .55, z + .15], .34, .3, W, 6, .07), limb([x + l * .6, h * .55, z + .15], [x + l, h, z], .3, .24, W, 6, .07));
  const TH = ['#a8925a', '#93804c', '#b39c63']; for (let row = 0; row < 4; row++) for (const s of [-1, 1]) for (let i = 0; i < 12; i++) { const z = .7 + s * (4.9 - row * 1.35), y = 10.2 + row * 1.02, x = -6.9 + i * 1.25 + (row % 2) * .4; g.add(at(box(1.4, .34, 2.3, TH[(i * 7 + row) % 3], .14), x, y + S(i * .5 + 1) * .3, z, s * .72, 0, R(-.07, .07))); }
  g.add(limb([-7.4, 14.1, .7], [7.4, 14.4, .7], .32, .28, W, 7, .08)); for (const [x, y, z, r] of [[-4, 12.2, 3.4, 1.3], [2.6, 13, 2.7, 1.1], [5.2, 11.1, 4.6, 1], [-6, 10.6, 5, .8]]) g.add(at(sc(ico(r, M, .16), 1.2, .45, 1), x, y, z, .7)); g.add(good('Red', 1, 4.5, 12.4, 3.4), good('Bog', 1.2, -2.6, 12.8, 3));
  for (let i = 0; i < 9; i++) { const x = -6.4 + i * 1.6; g.add(limb([x, 9.8, 5.7], [x + R(-.15, .15), 8.8 - (i * 5 % 4) * .35, 5.75], .09, .03, '#5f7f38', 4, .03)); }
  for (const [x, y, c] of [[-4.6, 7.3, '#c8f04a'], [4.6, 7.7, '#c8f04a'], [-7.3, 9.6, '#ffc861']]) g.add(limb([x, y + 1.9, 4.6], [x, y + .5, 4.6], .05, .05, '#3b3230'), at(ico(.55, c, .02, 1, glow(c, 1)), x, y, 4.6), ring(.56, .06, '#3b3230', x, y, 4.6, PI / 2), ring(.56, .06, '#3b3230', x, y, 4.6, 0));
  g.add(at(G(...board(0, 0, 5, '#7a664b', '#4e4030'), coinSign(1.45, 0, .2), at(sc(ico(.6, '#7a2ca0', .03, 1), 1, .75, .5), -1.3, .1, .2), at(box(.4, .6, .2, '#e0d6b8', .02), -1.3, -.45, .2)), .3, 11.2, 6.3, -.2, 0, -.07));
  g.add(good('Bog', 1.6, -4.3, 2.7, 3.3), good('Toxic', 1.9, -2.7, 2.7, 3.4), good('Jelly', 1.6, 3, 2.7, 3.4), good('Eyeball', 1.8, 4.7, 2.7, 3.3, -.3));
  g.add(at(sc(lathe([[0, 0], [1, 0], [1.4, .8], [1.2, 1.6], [1.35, 1.75]], 10, '#3b3a40', .03), 1, 1, 1), 8.6, .1, 4.6), at(cyl(1.15, 1.15, .1, 10, '#b8f03a', .02, glow('#8fd020', .5)), 8.6, 1.6, 4.6)); for (const [x, z] of [[-9.2, 4.5], [-8.6, 5.3], [-9.6, 5.6]]) g.add(limb([x, 0, z], [x + .3, 4.2, z], .08, .06, '#7f9a48', 4), at(cyl(.2, .2, .95, 6, '#6e4c3b', .02), x + .32, 4.4, z)); return g; }

function rabbit() { seed(541); const F = '#fff6ea', K = '#d9a06a', P = '#f28fae', GR = '#5f9f5a', g = G();
  // kulaté chlupaté tělo, velké tlapky, zahradnická zástěra
  g.add(lathe([[0, .2], [1.6, .2], [2.05, 1.2], [1.75, 2.5], [1.2, 3.5], [0, 3.8]], 12, F, .05)); for (const d of [-1, 1]) g.add(at(sc(ico(.8, F, .04, 1), .8, .5, 1.5), d * 1, .4, 1.2));
  g.add(lathe([[2.02, .5], [2.2, 1.2], [1.92, 2.45], [1.62, 3]], 8, GR, .02, {}, -.95, 1.9), at(box(1.5, .75, .16, '#7fbf6e', .03), 0, 1.7, 2.12, -.12), limb([-1.1, 2.9, 1.25], [-.7, 3.9, .6], .1, .1, GR, 4, 0), limb([1.1, 2.9, 1.25], [.7, 3.9, .6], .1, .1, GR, 4, 0));
  g.add(at(mesh(new T.ConeGeometry(.2, .9, 6), '#ff8a2e'), -.4, 2.1, 2.1, PI, 0, .15), at(ico(.22, '#4f9a48', .06, 0), -.46, 2.62, 2.1), limb([.35, 1.8, 2.15], [.42, 2.7, 2.15], .07, .07, '#8a5f3f', 5, 0), at(box(.36, .1, .1, '#8b8f99', 0), .42, 2.7, 2.15));
  for (let i = 0; i < 7; i++) { const a = -.9 + i * .3; g.add(at(mesh(new T.ConeGeometry(.36, .95, 5), '#ffffff'), S(a) * 1.05, 3.35, C(a) * 1.05, PI - .3, 0, 0)); }
  // hlava: baculaté tváře, karamelová skvrna přes oko
  g.add(at(sc(ico(1.5, F, .03, 2), 1.14, 1, 1), 0, 5.05, .2), at(sc(ico(.78, K, .03, 2), 1, 1.1, .5), -.72, 5.45, 1.05, -.2, -.5)); for (const d of [-1, 1]) g.add(at(sc(ico(.62, '#ffffff', .04, 1), 1.1, .85, .9), d * .5, 4.5, 1.3), at(sc(ico(.27, '#ffa9bf', 0, 1), 1.2, .8, .5), d * 1.2, 4.68, 1.2), eye(d * .7, 5.3, 1.55, .3)); 
  g.add(J('Nose', at(sc(ico(.2, P, 0, 1), 1.3, .85, .8), 0, 4.85, 1.95)), at(box(.17, .4, .1, '#ffffff', 0), -.1, 4.12, 1.72), at(box(.17, .4, .1, '#ffffff', 0), .1, 4.12, 1.72));
  // jedno ucho stojí, druhé je ohnuté
  g.add(J('EarR', at(sc(ico(1, F, .03, 2), .5, 1.6, .28), .75, 7.55, 0, 0, 0, -.16), at(sc(ico(1, '#ffc2d2', .02, 1), .29, 1.25, .14), .75, 7.5, .2, 0, 0, -.16)));
  g.add(J('EarL', at(sc(ico(1, K, .03, 2), .5, 1.05, .28), -.8, 6.95, 0, 0, 0, .3), at(sc(ico(1, K, .03, 2), .5, 1.05, .28), -1.65, 7.25, .15, 0, 0, 2.2), at(sc(ico(1, '#ffc2d2', .02, 1), .28, .75, .14), -1.72, 7.2, .36, 0, 0, 2.2)));
  { const f = G(); for (let k = 0; k < 6; k++) f.add(at(sc(ico(.42, P, .03, 1), 1, .7, .4), C(k * PI / 3) * .45, S(k * PI / 3) * .45, 0, 0, 0, k * PI / 3)); f.add(at(ico(.28, '#ffd21f', 0, 1), 0, 0, .14)); g.add(at(f, .95, 6.35, 1, -.25, .4), at(sc(ico(.4, GR, 0, 0), 1.3, .3, .5), 1.6, 6.1, .8, 0, .5, -.4)); }
  g.add(at(ico(.75, '#ffffff', .1, 1), 0, 1.4, -2));
  g.add(...arms(F, '#ffffff', .36, () => ico(.46, '#ffffff', .04)));
  // konev v pravé tlapce, kytice v levé
  g.add(J('Can', at(cyl(.62, .72, 1.05, 10, '#5ab0c8', .02), 2.9, 4.1, 3.2), ring(.64, .07, '#e8f6fa', 2.9, 4.62, 3.2), limb([2.9, 3.85, 3.75], [2.9, 4.6, 4.75], .16, .12, '#5ab0c8', 6, 0), at(cyl(.32, .16, .3, 8, '#e8f6fa', 0), 2.9, 4.7, 4.88, .95), limb([2.9, 4.6, 2.6], [2.85, 4.35, 2.2], .09, .09, '#3f8aa0', 5, 0), limb([2.85, 4.35, 2.2], [2.9, 3.7, 2.6], .09, .09, '#3f8aa0', 5, 0)));
  { const b = G(at(mesh(new T.ConeGeometry(.85, 1.7, 8), '#fff1c9'), 0, 0, 0, PI)); for (let i = 0; i < 10; i++) { const a = i * 2.4, q = i ? (i < 5 ? .42 : .8) : 0, c = [P, '#ffd21f', '#b48ae8', '#ffffff', '#ff6f8f'][i % 5]; b.add(at(ico(.36, c, .06, 1), C(a) * q, 1.05 - q * .35, S(a) * q), at(ico(.14, c == '#ffd21f' ? '#ff8a2e' : '#ffd21f', 0, 0), C(a) * q * 1.12, 1.33 - q * .3, S(a) * q * 1.12)); } g.add(J('Bouquet', at(b, 0, 0, 0))); }
  g.add(...bits('Drop', 6, () => ico(.11, '#8fdcf5', 0, 0, glow('#6fc8ea', .4))), ...bits('Petal', 10, i => sc(ico(.24, ['#f4a0c0', '#fabed4', '#ffffff'][i % 3], 0, 0), 1, .25, .7))); return g; }

function cart() { seed(543); const W = '#c98d6a', W2 = '#e6b48e', B = '#6b4a48', PK = ['#f4a0c0', '#fabed4', '#ffd9e6', '#e280a8'], g = G();
  g.add(at(box(11.4, 1.7, 2.8, '#fff1ea', .04), 0, 1.75, 3.2)); for (let i = 0; i < 9; i++) g.add(at(box(.18, 1.75, 2.9, i % 2 ? '#f7a3bd' : '#fbc4d5', .02), -5.2 + i * 1.3, 1.75, 3.2)); g.add(at(box(12.2, .28, 3, W2, .04), 0, 2.62, 3.2), at(box(11.7, .3, 3, W, .04), 0, .95, 3.2));
  for (const x of [-4.4, 4.4]) { g.add(at(G(ring(1.6, .2, W, 0, 0, 0, 0), ring(.3, .22, GOLD, 0, 0, 0, 0), ...[0, 1, 2, 3, 4, 5, 6, 7].map(i => limb([0, 0, 0], [C(i * PI / 4) * 1.55, S(i * PI / 4) * 1.55, 0], .1, .1, W2, 5, 0))), x, 1.65, 4.95)); }
  // oblouk z rozkvetlé třešně místo střechy
  const arc = (z, h, s) => { let l = null; for (let i = 0; i <= 12; i++) { const a = PI - i / 12 * PI, p = [C(a) * 6.4, S(a) * h + (S(a) > .02 ? 1.4 : 0) - .2, z + S(a) * .4]; if (l) g.add(limb(l, p, .52 - S(a) * .22, .5 - S(a) * .22, B, 7, .08)); if (S(a) > .32) for (let k = 0; k < 3; k++) { const m = ico(R(1, 1.55), PK[(i + k * 2 + s) % 4], .14); m.scale.y = .72; g.add(at(m, p[0] * (1 + R(-.04, .1)), p[1] + R(.1, 1), p[2] + R(-1.1, 1.2), 0, R(0, 6))); } l = p; } }; arc(-1.8, 10.8, 0); arc(2.4, 9.9, 1);
  for (const [x, y] of [[-4, 7.2], [-2.5, 8.6], [2.7, 8.5], [4.1, 7.1]]) { g.add(limb([x, y + 1.6, 3.4], [x, y + .5, 3.4], .04, .04, B, 4, 0)); g.add(at(lathe([[0, .55], [.35, .5], [.62, 0], [.35, -.5], [0, -.55]], 8, x * y > 0 ? '#ffe9b0' : '#ffd0de', 0, glow(x * y > 0 ? '#ffd98a' : '#ffa9c4', .7)), x, y, 3.4)); }
  g.add(at(G(at(cyl(1.55, 1.55, .28, 5, '#ffffff', .02), 0, 0, 0, PI / 2), ...[0, 1, 2, 3, 4].map(i => at(sc(ico(.95, '#f7a3bd', .04, 1), .8, 1.1, .3), S(i * 1.257) * 1.3, C(i * 1.257) * 1.3, 0, 0, 0, -i * 1.257)), coinSign(0, 0, .3)), 0, 12.3, 4.3));
  const basket = (x, z, y, cs) => { g.add(at(cyl(1, .75, 1, 10, '#b98a5e', .05), x, y + .5, z), ring(.98, .12, W2, x, y + 1, z)); for (let i = 0; i < 9; i++) { const a = i * 2.4, r = i ? .55 : 0, c = cs[i % cs.length], X = x + C(a) * r, Z = z + S(a) * r, Y = y + 1.75 + (i ? 0 : .35); g.add(limb([X * .6 + x * .4, y + .9, Z * .6 + z * .4], [X, Y, Z], .05, .05, '#4f9a48', 4, 0), at(sc(ico(.36, c, .05, 1), 1, .7, 1), X, Y, Z), at(ico(.15, '#ffd21f', 0, 0), X, Y + .22, Z + .1)); } }; basket(-7.9, 4.6, 0, ['#e86a8a', '#ffffff']); basket(7.9, 4.8, 0, ['#b48ae8', '#ffd21f', '#ffffff']); basket(9.4, 3, 0, ['#ff8fb0', '#fabed4']);
  g.add(good('Heart', 2, -4.5, 2.75, 3.2), good('Blossom', 1.7, -2.8, 2.75, 3.6, .3), good('Butterfly', 1.9, 3.1, 2.75, 3.4), good('Heart', 1.5, 4.8, 2.75, 3.3, -.4)); for (let i = 0; i < 22; i++) g.add(at(sc(ico(.22, PK[i % 4], .02, 0), 1, .2, .7), R(-9, 9), .08, R(4.8, 8), 0, R(0, 6))); return g; }

function golem() { seed(551); const A = '#7b7386', B = '#968da1', D = '#4d4756', L = '#ff8a2a', gl = glow('#ff6a18', 1.5), g = G();
  // vznášející se balvany: spodek, trup s pecí, ramena, hlava a dvě volné pěsti
  g.add(J('Base', at(sc(ico(1.35, D, .1, 1), 1.15, .75, 1), 0, 1.1, 0), at(mesh(new T.ConeGeometry(.95, 1.2, 6), D), 0, .2, 0, PI), at(ico(.62, L, .05, 1, gl), 0, 1.75, 0)));
  const chest = G(at(sc(ico(2, A, .1, 1), 1.22, .9, .85), 0, 3.2, 0), at(cyl(1.02, 1.02, .45, 8, D, .03), 0, 3.05, 1.6, PI / 2), at(cyl(.8, .8, .5, 8, '#ffb52e', 0, glow('#ff7a1e', 1.6)), 0, 3.05, 1.62, PI / 2)); for (const x of [-.4, 0, .4]) chest.add(at(box(.13, 1.5, .12, D, 0), x, 3.05, 1.92)); 
  for (const d of [-1, 1]) chest.add(at(sc(ico(.95, B, .12, 1), 1.1, .9, 1), d * 2.05, 4.1, 0), at(mesh(new T.ConeGeometry(.3, .9, 5), D), d * 2.2, 5.1, 0, 0, 0, d * -.3), limb([d * 1.5, 2.3, 1.15], [d * 1.75, 3, 1.05], .1, .08, L, 4, 0, gl), limb([d * 1.75, 3, 1.05], [d * 1.5, 3.55, 1.15], .1, .08, L, 4, 0, gl)); g.add(J('Chest', chest));
  // hlava: kulatý balvan, tlusté obočí, velké teplé oči, čelist
  const h = G(at(sc(ico(1.35, B, .06, 1), 1.12, .95, .95), 0, 5.75, .25), at(sc(ico(1.1, A, .06, 1), 1.12, .5, .9), 0, 4.95, .55)); for (const d of [-1, 1]) h.add(at(cyl(.36, .36, .2, 10, D, 0), d * .56, 5.75, 1.42, PI / 2), at(cyl(.27, .27, .24, 10, '#ffe38a', 0, glow('#ffb52e', 1.3)), d * .56, 5.75, 1.46, PI / 2), at(ico(.16, INK, 0, 1), d * .54, 5.7, 1.58), at(box(1, .36, .55, D, .05), d * .58, 6.1, 1.4, 0, 0, d * -.08)); h.add(at(box(.9, .13, .1, L, 0, gl), 0, 5.02, 1.55), at(box(.2, .26, .12, '#fff1d6', 0), -.3, 5.12, 1.58), at(box(.2, .26, .12, '#fff1d6', 0), .3, 5.12, 1.58)); g.add(J('Head', h));
  g.add(J('Flame', ...[[0, 7.5, 0, .7, 2.1, '#ff6a18'], [-.6, 7.1, .1, .45, 1.4, '#ff8a2a'], [.62, 7.1, 0, .45, 1.3, '#ff8a2a'], [.05, 7.2, .4, .42, 1.3, '#ffd34a']].map(([x, y, z, q, l, c]) => at(mesh(new T.ConeGeometry(q, l, 7), c, glow(c, 1.1)), x, y, z, 0, 0, -x * .35))));
  const fist = d => { const f = G(at(box(1.25, 1.15, 1.2, B, .1), 0, 0, 0), at(box(.42, .95, .5, A, .06), -d * .72, .05, .3)); for (let i = 0; i < 3; i++) f.add(at(box(.38, .55, .42, A, .05), -.4 + i * .4, -.1, .72)); f.add(at(cyl(.72, .72, .24, 8, GOLD, .02), 0, -.72, 0)); return f; };
  g.add(J('FistR', fist(1)), J('FistL', fist(-1)), J('Hammer', limb([0, -.9, 0], [0, 2.1, 0], .15, .13, '#8a5f3f', 6, 0), at(box(1.1, 1, 1.9, '#a9adb8', .04, { metalness: .4, roughness: .5 }), 0, 2.3, 0), at(box(1.2, .3, 2, GOLD, .02), 0, 2.3, 0)));
  g.add(J('Anvil', at(box(.8, .55, .9, '#5b5f6a', .02), 2.9, 3, 3.3), at(box(1.9, .42, 1, '#8b8f99', .02, { metalness: .4, roughness: .5 }), 2.9, 3.45, 3.3), at(mesh(new T.ConeGeometry(.38, .8, 6), '#8b8f99'), 4.15, 3.48, 3.3, 0, 0, -PI / 2), at(box(.9, .14, .4, L, 0, gl), 2.7, 3.74, 3.3)));
  g.add(...bits('Spark', 10, i => ico(.13, i % 2 ? '#ffd34a' : '#ff8a2a', 0, 0, glow('#ffae2e', 1.5))), J('Snack', (() => { const m = SHROOMS.MushLava(); m.scale.setScalar(.36); return m; })())); return g; }

function forge() { seed(553); const S1 = '#564f5e', S2 = '#6d6574', S3 = '#413b48', L = '#ff8a2a', gl = glow('#ff6a18', 1.5), g = G(), hex = (x, z, h, r, c) => g.add(at(cyl(r, r * 1.04, h, 6, c, .05), x, h / 2, z, 0, R(0, .3)));
  for (let i = 0; i < 9; i++) if (i < 2 || i > 6) hex(-5.2 + i * 1.3, 3.2, 2.6, .82, i % 2 ? S1 : S2); else hex(-5.2 + i * 1.3, 3.2, 2.6, .82, i % 2 ? S2 : S1); g.add(at(box(12, .4, 2.7, S3, .1), 0, 2.6, 3.2)); g.add(at(box(11.4, .16, .3, L, .03, gl), 0, 2.2, 4.42));
  // čedičové sloupy a překlad
  for (const d of [-1, 1]) { hex(d * 6.2, 2.6, 9.4, .95, S1); hex(d * 7.6, 2, 7, .95, S2); hex(d * 7, .7, 10.6, 1, S3); hex(d * 8.4, .4, 4.6, .9, S1); hex(d * 6.5, 4.1, 3.4, .8, S2); hex(d * 6, -2, 9.5, 1, S1); }
  g.add(at(box(15, 1.5, 2.2, S2, .22), 0, 9.9, 2.4), at(box(13, 1.1, 6, S1, .2), 0, 10.4, 0), at(box(8, .9, 4, S3, .2), 0, 11.3, .3)); for (const x of [-5.5, -2.6, 2.9, 5.2]) g.add(at(mesh(new T.ConeGeometry(.4, 1.4, 5), S1), x, 8.6, 2.8, PI));
  for (const p of [[[-6.6, 9.4, 3.55], [-5.6, 10, 3.6], [-4.4, 9.7, 3.6], [-3.4, 10.2, 3.6]], [[6.7, 9.5, 3.55], [5.2, 10.1, 3.6], [4.1, 9.7, 3.6], [3.4, 10, 3.6]], [[-6.2, 1, 3.6], [-6.5, 3, 3.5], [-6.1, 5, 3.52]]]) for (let i = 1; i < p.length; i++) g.add(limb(p[i - 1], p[i], .12, .1, L, 4, 0), at(G(limb(p[i - 1], p[i], .13, .12, L, 4, 0)), 0, 0, 0)); g.traverse(m => { if (m.isMesh && m.material.color.getHexString() == 'ff8a2a') m.material = Object.assign(m.material.clone(), { emissive: new T.Color('#ff6a18'), emissiveIntensity: 1.5 }); });
  for (const d of [-1, 1]) g.add(at(box(1.1, 7.6, .3, '#ff8a2a', .08, glow('#ff6a18', 1.3)), d * 4.7, 6, -2.2), at(box(.5, 7.6, .34, '#ffd34a', .06, glow('#ffb52e', 1.2)), d * 4.75, 6, -2.15), at(sc(ico(1.2, '#ffb52e', .1, 1, glow('#ff7a1e', 1.4)), 1, .3, .8), d * 4.7, 2.4, -2));
  // komín s ohněm, kovadlina, vědro lávy
  g.add(at(cyl(1.1, 1.6, 4.2, 6, S1, .1), 3.6, 13, -1), at(cyl(1.3, 1.3, .5, 6, S3, .08), 3.6, 15.1, -1), at(cyl(.8, .8, .3, 6, '#ffb52e', 0, glow('#ff8a1e', 1.6)), 3.6, 15.35, -1), J('Smoke', at(ico(.9, '#8b8590', .12), 3.8, 16.6, -1), at(ico(.65, '#a19ca6', .12), 4.5, 17.8, -1)));
  g.add(at(G(at(box(.9, 1.2, .9, '#8a5f3f', .05), 0, .6, 0), at(box(1.1, .5, .9, '#6d717c', .02), 0, 1.4, 0), at(box(2.4, .6, 1.1, '#8b8f99', .03, { metalness: .4, roughness: .5 }), 0, 1.95, 0), at(mesh(new T.ConeGeometry(.5, 1.3, 6), '#8b8f99'), 1.8, 1.98, 0, 0, 0, -PI / 2)), 9, 0, 5.4, 0, -.4));
  g.add(at(lathe([[0, 0], [.9, 0], [1.2, 1.6], [1.05, 1.6]], 9, S3, .03), -8.6, 0, 5.2), at(cyl(1.05, 1.05, .15, 9, '#ffb52e', .02, glow('#ff7a1e', 1.6)), -8.6, 1.45, 5.2));
  g.add(at(G(at(cyl(1.6, 1.6, .4, 6, S3, .03), 0, 0, 0, PI / 2), ring(1.5, .14, L, 0, 0, .15, 0, 0, gl), coinSign(0, 0, .3)), 0, 12.2, 2.9));
  g.add(good('Lava', 1.9, -4.5, 2.8, 3.2), good('Ash', 1.6, -2.8, 2.8, 3.5, .4), good('Phoenix', 1.9, 4.9, 2.8, 3.2)); return g; }

function owl() { seed(561); const F = '#7f86dc', D = '#454a9e', D2 = '#5c62bd', CR = '#fff1d8', g = G();
  // kulatá sova: světlé bříško s obloučky peří, hvězdná šerpa
  g.add(lathe([[0, .3], [1.3, .3], [2, 1.3], [2.1, 2.5], [1.6, 3.8], [0, 4.2]], 13, F, .05), at(sc(ico(1.75, CR, .03, 2), .95, 1.12, .6), 0, 2.3, 1.12)); for (let r = 0; r < 3; r++) for (let i = 0; i < 3 + r % 2; i++) { const x = (i - (2 + r % 2) / 2) * .62; g.add(at(mesh(new T.CylinderGeometry(.27, .27, .1, 7, 1, false, 0, PI), r % 2 ? '#c9b8f0' : '#f5c98a'), x, 1.55 + r * .6, 2.16 - Math.abs(x) * .22 - (r == 0 ? .06 : 0), PI / 2, -PI / 2, 0)); }
  for (let i = 0; i < 9; i++) { const u = i / 8, x = -1.55 + u * 3.1; g.add(at(box(.5, .5, .2, '#d2475a', .02), x, 3.55 - u * 1.9, 1.35 + Math.sqrt(Math.max(0, 1 - (x / 1.95) ** 2)) * .92, 0, x * .4, -.55)); } g.add(at(G(mesh((() => { const s = new T.Shape(); for (let i = 0; i < 10; i++) { const r = i % 2 ? .22 : .48, a = i * PI / 5; s[i ? 'lineTo' : 'moveTo'](S(a) * r, C(a) * r); } return new T.ExtrudeGeometry(s, { depth: .14, bevelEnabled: false }); })(), GOLD)), -.75, 3.1, 2.25, -.1, -.25));
  for (const d of [-1, 1]) g.add(at(sc(ico(.42, '#ff9d2e', .04, 1), 1, .5, 1.3), d * .75, .25, .9));
  // křídla: vějíř per zavěšený v rameni
  for (const d of [-1, 1]) { const w = G(at(sc(ico(.85, D, .04, 1), .7, 1, .8), 0, -.35, 0)); for (let i = 0; i < 6; i++) w.add(at(sc(ico(1, i % 2 ? D : D2, .03, 1), .34, 1.35 - i * .1, .2), 0, -1.55 + i * .1, .75 - i * .32, .3 - i * .13), at(sc(ico(.3, GOLD, 0, 0), .8, 1, .5), 0, -2.75 + i * .2, 1.05 - i * .5)); g.add(J(d > 0 ? 'WingR' : 'WingL', at(w, d * 1.9, 3.55, .1, 0, 0, d * .12))); }
  // hlava: srdčitý obličej, huňaté obočí, monokl
  const h = G(at(sc(ico(1.75, F, .03, 2), 1.15, .92, 1), 0, 5.35, .1)); for (const d of [-1, 1]) { h.add(at(sc(ico(1, CR, .02, 2), 1, 1.05, .5), d * .74, 5.35, 1.38), at(cyl(.62, .62, .22, 14, '#ffb52e', 0), d * .72, 5.42, 1.84, PI / 2), J('Pupil', at(cyl(.36, .36, .26, 12, INK, 0), d * .7, 5.42, 1.88, PI / 2), at(ico(.12, '#ffffff', 0, 0, glow('#ffffff', .5)), d * .7 + .14, 5.58, 2.03)));
    for (let i = 0; i < 3; i++) h.add(limb([d * .35, 6.1, 1.5], [d * (1.7 + i * .16), 6.55 + i * .32, .9 - i * .2], .24, .03, i % 2 ? CR : '#ffffff', 5, 0)); }
  h.add(ring(.74, .09, GOLD, .72, 5.42, 1.98, 0), limb([1.4, 5.1, 1.95], [1.7, 4.3, 1.5], .03, .03, GOLD, 4, 0), at(mesh(new T.ConeGeometry(.3, .8, 5), '#ff9d2e'), 0, 4.88, 1.98, PI - .35));
  // pokřivený hvězdářský klobouk s visícím měsíčkem
  h.add(at(cyl(1.5, 1.55, .16, 13, '#2b2560', .03), 0, 6.8, -.1, -.1, 0, .1), limb([0, 6.8, -.1], [-.15, 7.9, -.2], 1.02, .72, '#2b2560', 11), limb([-.15, 7.85, -.2], [.35, 8.9, -.3], .73, .4, '#362f78', 10), limb([.35, 8.85, -.3], [1.35, 9.3, -.2], .4, .08, '#2b2560', 8), at(cyl(1.04, 1.08, .32, 12, '#d2475a', 0), -.03, 7.02, -.12, -.1, 0, .1), limb([1.35, 9.3, -.2], [1.35, 8.7, -.2], .03, .03, GOLD, 4, 0), at(mesh(new T.TorusGeometry(.26, .1, 5, 9, 4), '#ffe27a', glow('#ffd75e', .7)), 1.35, 8.4, -.2, 0, 0, .6)); for (const [x, y, z] of [[-.4, 7.6, .62], [.25, 8.2, .28], [.3, 7.35, .85]]) h.add(at(ico(.13, '#ffe27a', 0, 0, glow('#ffd75e', 1)), x, y, z)); g.add(J('Head', h));
  // vznášející se kniha
  g.add(J('Book', ...[-1, 1].flatMap(d => [at(box(1.35, .1, 1.7, '#8a3048', 0), d * .68, 0, 0, 0, 0, d * .22), at(box(1.22, .14, 1.55, CR, 0), d * .66, .1, 0, 0, 0, d * .22), ...[0, 1, 2].map(i => at(box(.8, .03, .08, '#8a7fd0', 0), d * .68, .2, -.45 + i * .4, 0, 0, d * .22))])), J('Page', at(box(1.2, .04, 1.5, '#ffffff', 0), .62, 0, 0)));
  g.add(...bits('Planet', 4, i => i == 1 ? G(ico(.42, '#e8a25a', .02, 1), ring(.66, .07, '#ffe0a8', 0, 0, 0, PI / 2 - .4)) : ico([.34, 0, .26, .22][i], ['#8fd0f0', '', '#ff8fa8', '#b8f0a0'][i], .02, 1)), ...bits('Star', 8, () => sc(ico(.2, '#ffe27a', 0, 0, glow('#ffd75e', 1.2)), 1, 1.3, 1))); return g; }

function observatory() { seed(563); const W = '#8a7fd0', D = '#3a3570', D2 = '#4c4690', G1 = GOLD, g = G(), N = 16, Q = 6.6;
  g.add(at(cyl(7.6, 7.9, .5, 20, '#6a63ac', .04), 0, .2, 0), at(cyl(7.1, 7.1, .16, 20, '#9a92dc', .02), 0, .5, 0));
  // zadní zeď a kopule otevřená dopředu
  for (let i = 0; i < N; i++) { const a = i / N * 2 * PI, x = S(a), z = C(a); if (z < .28) g.add(at(box(2.7, 5.6, .5, i % 2 ? W : '#7c72c4', .04), x * Q, 3.2, z * Q, 0, a)); }
  const P = (a, e, r = 7) => [S(a) * C(e) * r, 6.1 + S(e) * r * .95, C(a) * C(e) * r], quad = (A, B, E, F, c) => { const o = new T.BufferGeometry(); o.setAttribute('position', new T.Float32BufferAttribute([...A, ...B, ...E, ...A, ...E, ...F], 3)); return mesh(o, c); }; for (let i = 0; i < N; i++) for (let e = 0; e < 4; e++) { const a = i / N * 2 * PI, b = a + 2 * PI / N, u = e * PI / 8, w = u + PI / 8, m = C((a + b) / 2); if (m > .55 && e < 2) continue; if (m > .9 && e == 2) continue; g.add(quad(P(a, u), P(b, u), P(b, w), P(a, w), (i + e) % 2 ? D : D2)); if ((i * 3 + e * 5) % 7 < 3) { const s = P((a + b) / 2, (u + w) / 2, 7.02); g.add(at(ico(.17, '#ffe27a', 0, 0, glow('#ffd75e', 1.1)), ...s)); } }
  for (const s of [-1, 1]) { const a = s * 2 * PI / N * 2.5; for (let e = 0; e < 5; e++) { const l = P(s * PI / N * 5 - s * PI / N, e * PI / 20, 7.05), k = P(s * PI / N * 5 - s * PI / N, (e + 1) * PI / 20, 7.05); g.add(limb(l, k, .18, .18, G1, 6, 0)); } g.add(limb([S(s * PI / 4) * 7.05, .4, C(s * PI / 4) * 7.05], [S(s * PI / 4) * 7.05, 6.2, C(s * PI / 4) * 7.05], .3, .26, G1, 8, .01)); }
  for (let i = 0; i < 24; i++) { const a = PI / 4 + i / 24 * PI * 1.5, b = PI / 4 + (i + 1) / 24 * PI * 1.5; g.add(limb([S(a) * 7.05, 6.1, C(a) * 7.05], [S(b) * 7.05, 6.1, C(b) * 7.05], .2, .2, G1, 5, 0)); }
  for (let i = 0; i < 9; i++) { const a = -1.05 + i * .2625, x = S(a), z = C(a); g.add(at(box(1.6, 2, .7, i % 2 ? D : D2, .03), x * 5.6, 1.55, z * 4.4, 0, a), at(box(1.85, .28, 1.7, '#c9b8f0', .02), x * 5.4, 2.65, z * 4.1, 0, a), at(ico(.2, '#ffe27a', 0, 0, glow('#ffd75e', 1)), x * 6, 1.6, z * 4.85)); }
  // dalekohled štěrbinou v kopuli a glóbus z prstenců
  const t = G(at(cyl(.75, .9, 4.6, 12, G1, 0, { metalness: .4, roughness: .4 }), 0, 0, 0), at(cyl(.98, .98, .5, 12, D, 0), 0, 2.3, 0), at(cyl(.8, .8, .1, 12, '#bfe9f7', 0, glow('#8fd0f0', .6)), 0, 2.58, 0), at(cyl(.55, .55, 1.4, 12, D2, 0), 0, -2.8, 0), at(cyl(.8, .8, .3, 12, D, 0), 0, 0, 0)); g.add(J('Scope', at(t, 3.5, 12.6, 1.6, .75, 0, -.35)));
  g.add(at(lathe([[0, 0], [1, 0], [.4, .4], [.25, 2.2], [0, 2.2]], 9, G1, .02), 9.2, 0, 4.2), J('Globe', at(ico(.7, '#8fd0f0', .03, 1), 9.2, 3.5, 4.2), ring(1.25, .09, G1, 9.2, 3.5, 4.2, .4, .5), ring(1.25, .09, G1, 9.2, 3.5, 4.2, PI / 2 - .3, 0), at(ico(.2, '#ffc48a', 0, 1), 10.4, 3.9, 4.6)));
  for (let i = 0; i < 5; i++) g.add(at(box(1.5 - i * .12, .34, 1.1, ['#c4502f', '#1f9aa0', '#a758e0', '#e0a03a', '#3d6fb8'][i], .02), -9, .2 + i * .36, 4.4, 0, i * .35)); g.add(good('Star', 1.6, -9, 2, 4.4));
  const star = new T.Shape(); for (let i = 0; i < 10; i++) { const r = i % 2 ? .95 : 2, a = i * PI / 5; star[i ? 'lineTo' : 'moveTo'](S(a) * r, C(a) * r); } const sg = new T.ExtrudeGeometry(star, { depth: .3, bevelEnabled: false }); g.add(at(G(mesh(sg, '#ffe27a', glow('#ffd75e', .35)), coinSign(0, 0, .4)), -2.2, 12, 4.6, -.45));
  g.add(good('Star', 1.7, -4.1, 2.8, 2.9), good('Void', 1.8, -2.4, 2.8, 4), good('Moon', 1.8, 2.5, 2.8, 4), good('Planet', 1.8, 4.2, 2.8, 2.9)); return g; }

// Kloub, který se točí i na stánku. Ostatní klouby na stáncích (poletující části hub) se sloučí.
export const MARKET_JOINTS = ['Scope', 'Globe', 'Smoke'];
export const TRADERS = { Frost: [walrus, sled], Canyon: [fennec, tent], Grove: [chameleon, carousel], Swamp: [frog, raft], Blossom: [rabbit, cart], Volcano: [golem, forge], Starfall: [owl, observatory], Beach: [octopus, boatStand], Kingdom: [peacock, canopy] };
