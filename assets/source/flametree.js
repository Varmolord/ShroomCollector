// Strom z plamene: vyroste z ohniště po přihození hvězdného prášku. Kmen, osm větví (Bough1-8) a k nim osm trsů listí (Leaf1-8),
// každá část je zvlášť, aby hra uměla strom nechat vyrůst. Výšky, ve kterých větve odbočují, má i hra (Ui/FlameTree, FORKS).
import { T, R, seed, mesh, G, limb } from './lib.js';
import { J } from './beasts.js';
const C = Math.cos, S = Math.sin, PI = Math.PI, glow = c => ({ emissive: c, emissiveIntensity: .8 });
const BARK = '#a84c14', VEIN = '#ffd27a', BOUGH = '#c06420';
export const FORKS = [5.6, 6.4, 7.4, 8.2, 9, 9.8, 10.4, 10.8];
const RISE = [.28, .42, .36, .55, .68, .85, 1, 1.35];
function flameTree() {
  seed(7001); const g = new T.Group(), trunk = G(), width = y => 1.15 - y * .052 + .9 * Math.max(0, 1 - y / 3) ** 2.5;
  for (let i = 0; i < 9; i++) { const a = i * 1.25; trunk.add(limb([0, a, 0], [0, a + 1.3, 0], width(a), width(a + 1.3), BARK, 10, .05, glow(BARK))); }
  for (let k = 0; k < 6; k++) for (let i = 0; i < 16; i++) { const p = j => { const y = j * .68 + .1, a = k * PI / 3 + j * .2; return [C(a) * width(y) * 1.01, y, S(a) * width(y) * 1.01]; }; const w = j => .03 + .15 * S((j + 1) / 18 * PI); trunk.add(limb(p(i), p(i + 1), w(i), w(i + 1), VEIN, 4, 0, glow(VEIN))); }
  g.add(J('Trunk', trunk));
  FORKS.forEach((y, n) => { const bough = G(), leaf = G(), tips = [], a0 = n * 2.4 + .5; let q = new T.Vector3(0, y, 0); const d = new T.Vector3(C(a0) * C(RISE[n]), S(RISE[n]), S(a0) * C(RISE[n]));
    const grow = (from, dir, len, r, lv) => { let p = from.clone(), v = dir.clone(), pts = [p.clone()]; for (let i = 0; i < 4; i++) { v.add(new T.Vector3(R(-.17, .17), .07, R(-.17, .17))).normalize(); const e = p.clone().addScaledVector(v, len / 4); bough.add(limb(p.toArray(), e.toArray(), r * (1 - i * .13), r * (1 - (i + 1) * .13), BOUGH, lv ? 5 : 7, 0, glow(BOUGH))); if (lv < 2) for (let s = 0; s < 3; s++) { const o = k => { const a = s * 2.09 + (i + k) * .7, q = r * (1 - (i + k) * .13) * .86, side = new T.Vector3(0, 1, 0).cross(v).normalize(), up = v.clone().cross(side); return side.multiplyScalar(C(a) * q).addScaledVector(up, S(a) * q); }; bough.add(limb(p.clone().add(o(0)).toArray(), e.clone().add(o(1)).toArray(), r * .2, r * .17, VEIN, 4, 0, glow(VEIN))); } p = e; pts.push(p.clone()); if (lv) tips.push(p.clone()); }
      if (lv < 2) for (let k = 0; k < (lv ? 3 : 5); k++) { const a = k * 2.4 + R(0, 2), el = R(.1, 1.1), o = new T.Vector3(C(a) * C(el), S(el), S(a) * C(el)).lerp(v, .45).normalize(); grow(pts[lv ? [2, 4, 4][k] : [2, 3, 4, 4, 4][k]], o, len * .62, r * .5, lv + 1); } };
    grow(q, d, n > 5 ? 7.4 : 8.2, .56, 0); g.add(J('Bough' + (n + 1), bough));
    const colors = [n % 2 ? '#e08a14' : '#c97012', '#ffc53a', n % 3 == 1 ? '#ff8296' : '#ff7a3c', '#ffe79a'], share = [0, 0, 0, 1, 1, 1, 2, 2, 3], verts = colors.map(() => []);
    for (let i = 0; i < 500; i++) { const t = tips[Math.floor(R(0, tips.length - .01))], c = t.clone().add(new T.Vector3(R(-1.9, 1.9), R(-1.5, 1.7), R(-1.9, 1.9))), e = new T.Euler(R(0, 6), R(0, 6), R(0, 6)), z = R(.62, 1.35), p = [[0, -.5], [.29, .06], [0, .5], [-.29, .06]].map(([x, y]) => new T.Vector3(x * z, y * z, 0).applyEuler(e).add(c).toArray()); verts[share[i % 9]].push(...p[0], ...p[1], ...p[2], ...p[0], ...p[2], ...p[3]); }
    verts.forEach((v, i) => { const b = new T.BufferGeometry(); b.setAttribute('position', new T.Float32BufferAttribute(v, 3)); leaf.add(mesh(b, colors[i], glow(colors[i]))); }); g.add(J('Leaf' + (n + 1), leaf)); });
  return g; }
export const FLAMETREE = { FlameTree: flameTree };
