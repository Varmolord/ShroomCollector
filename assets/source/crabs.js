// Návrhy bosse pro Sunny Beach: tři obří krabi. Čelem k +Z.
import { T, R, seed, mesh, at, G, lathe, ico, box, cyl, limb, shroom } from './lib.js';
import { sc, tube, cone, J } from './beasts.js';
import { SHROOMS } from './shrooms.js';
import { NEW } from './shrooms2.js';
const C = Math.cos, S = Math.sin, PI = Math.PI, INK = '#2b2020', W = '#6b4a35', W2 = '#8a6244', L = '#b98a5e', GOLD = '#ffc62e', CREAM = '#fff1d8';
const glow = (c, i = .6) => ({ emissive: c, emissiveIntensity: i }), two = f => [-1, 1].flatMap(f);
const curve = (P, r0, r1, c, n = 7, o) => P.slice(1).map((p, i) => limb(P[i], p, r0 + (r1 - r0) * i / (P.length - 1), r0 + (r1 - r0) * (i + 1) / (P.length - 1), c, n, .01, o));
const tor = (r, t, c, x, y, z, rx = PI / 2, ry = 0, rz = 0, arc = PI * 2) => at(mesh(new T.TorusGeometry(r, t, 6, 18, arc), c), x, y, z, rx, ry, rz);
const dome = (r, h, c, n = 14, j = .06) => lathe([[0, h], [r * .45, h * .92], [r * .82, h * .6], [r, .08], [r * .95, -.15 * h * .4], [r * .3, 0], [0, .05]], n, c, j);
const mini = (m, k, x, y, z, ry = 0, rz = 0) => { m.scale.setScalar(k); return at(G(m), x, y, z, 0, ry, rz); };
// noha: kyčel, koleno vysoko, kotník, špička
const leg = (d, x, y, z, out, back, c, c2, r = .5) => [...curve([[d * x, y, z], [d * (x + out * .55), y + 1.7, z + back * .5]], r, r * .85, c), at(ico(r * .95, c2, .03, 1), d * (x + out * .55), y + 1.7, z + back * .5), ...curve([[d * (x + out * .55), y + 1.7, z + back * .5], [d * (x + out * .95), y - .6, z + back * .9]], r * .85, r * .6, c), ...curve([[d * (x + out * .95), y - .6, z + back * .9], [d * (x + out), 0, z + back]], r * .6, .06, c2)];
// klepeto otevřené nahoru, k = velikost, base = zápěstí, a = náklon
const claw = (d, k, c, tip, x, y, z, rx = 0, rz = 0) => { const g = G(at(sc(ico(1.35, c, .05, 2), .95, 1.15, .72), 0, 1.1, 0), ...curve([[-.75, 1.7, 0], [-1.25, 2.9, .05], [-.95, 3.9, .1], [-.2, 4.5, .1]], .72, .1, c, 7), ...curve([[.65, 1.8, 0], [1.05, 2.8, .05], [.75, 3.6, .1], [.2, 4, .1]], .52, .08, tip, 7)); for (let i = 0; i < 3; i++) g.add(at(cone(.17, .45, 4, CREAM), -.62 + i * .02, 2.5 + i * .55, .12, 0, 0, -PI / 2), at(cone(.14, .38, 4, CREAM), .55, 2.4 + i * .48, .12, 0, 0, PI / 2)); for (const [a, b, q] of [[-.4, .8, .22], [.3, 1.3, .18], [-.1, 1.75, .15]]) g.add(at(sc(ico(q, tip, 0, 1), 1, 1, .4), a, b, .93)); g.scale.set(d * k, k, k); return at(G(g), x, y, z, rx, 0, rz); };
const eyes = (x, y0, y, z, c, r, iris, lids, patch) => two(d => [...curve([[d * x * .8, y0, z - .3], [d * x, y, z]], .28, .22, c, 6), at(ico(r, '#fff8ea', 0, 2), d * x, y + r * .7, z), d < 0 && patch ? at(sc(ico(r * 1.05, INK, 0, 2), 1, 1, .7), d * x, y + r * .7, z + r * .42) : at(ico(r * .55, iris, 0, 1, glow(iris, .4)), d * x * .96, y + r * .68, z + r * .62), d < 0 && patch ? at(ico(.01, INK), 0, 0, 0) : at(ico(r * .3, INK, 0, 1), d * x * .95, y + r * .66, z + r * 1.05), at(box(r * 2.3, r * .5, r * 1.6, lids, .02), d * x, y + r * 1.42, z + r * .25, .1, 0, d * .38)]);
const mouth = (y, z, c, w = 1.6) => G(at(sc(ico(1, INK, .02, 1), w, .5, .3), 0, y, z), ...[-3, -2, -1, 0, 1, 2, 3].map(i => at(cone(.19, .55, 4, CREAM), i * w * .24, y + .3 - Math.abs(i) * .03, z + .22, PI)), ...two(d => [0, 1].map(i => limb([d * (w * .55 + i * .35), y - .2, z + .1], [d * (w * .2 + i * .3), y - 1 + i * .15, z + .4], .16, .07, c, 5, 0))));

// 1) Vrakoun: krab poustevník, který nosí vrak pirátské lodi.
export function wreck() { seed(3001); const F = '#d9543c', F2 = '#a93a2a', B = '#ffcfa8', g = G();
  g.add(at(sc(ico(3.1, F, .05, 2), 1.15, .72, .9), 0, 3.6, 2.2), at(sc(ico(2.6, B, .03, 2), 1, .5, .82), 0, 2.75, 2.7), mouth(3.1, 4.75, F2, 1.5), ...eyes(1.15, 5, 6.7, 3.6, F, .62, '#ffb52e', F2));
  for (const d of [-1, 1]) { g.add(...leg(d, 2.6, 3.2, 1.8, 4, 1.4, F, F2, .52), ...leg(d, 2.7, 3.1, .5, 4.5, -.6, F, F2, .52), ...leg(d, 2.5, 3, -.8, 4, -2.6, F, F2, .5), ...curve([[d * 2.4, 3.8, 3.2], [d * 4.6, 4.4, 4.3], [d * 5, 5.6, 5.1]], .75, .62, F)); }
  g.add(claw(1, 1.5, F, B, 5, 5.4, 5.2, .25, -.18), claw(-1, 1.02, F, B, -5, 5.3, 5.2, .25, .2));
  // trup lodi: záď zvednutá, příď dozadu
  const H = G(), prof = [[-7.2, .4, 3.1], [-5, 1.9, 1.9], [-2, 2.7, 1.2], [1.4, 2.9, 1], [4, 2.75, 1.6], [5.4, 2.5, 2.3]], n = 7; const P = (q, k) => { const a = PI * k / n; return new T.Vector3(-C(a) * q[1] * 1.12, q[2] + 2.4 - S(a) * (2.4 + q[2] * .35), q[0]); };
  for (let i = 1; i < prof.length; i++) for (let k = 0; k < n; k++) { if ((i === 3 && k === 1) || (i === 2 && k === 5)) continue; const p = [P(prof[i - 1], k), P(prof[i], k), P(prof[i], k + 1), P(prof[i - 1], k + 1)], v = [[0, 1, 2], [0, 2, 3]].flatMap(t => t.flatMap(j => p[j].toArray())), o = new T.BufferGeometry(); o.setAttribute('position', new T.Float32BufferAttribute(v, 3)); const m = mesh(o, [W2, '#7b5539', '#94693f'][(i * 3 + k) % 3]); m.material.side = 2; H.add(m); }
  for (let i = 1; i < prof.length; i++) for (const k of [0, n]) { const a = P(prof[i - 1], k), b = P(prof[i], k); H.add(limb(a.toArray(), b.toArray(), .24, .24, L, 5, 0)); }
  H.add(at(box(5.9, 3.1, .5, '#7b5539', .06), 0, 3.6, 5.3), ...two(d => [at(box(1.5, 1.3, .3, '#ffd98a', 0, glow('#ffb545', .8)), d * 1.4, 3.9, 5.6), at(box(1.9, .3, .4, L), d * 1.4, 4.65, 5.62), at(box(.2, 1.3, .4, L), d * 1.4, 3.9, 5.62)]), at(box(6.4, .5, 1, L, .04), 0, 5.2, 5.35), at(sc(ico(.5, GOLD, 0, 1), 1, 1, .5), 0, 4, 5.7), at(box(5, .3, 9, L, .05), 0, 3, .2), limb([0, 3, -7], [0, 5.2, -10], .32, .14, W, 6));
  // stožár s roztrhanou plachtou a hřibem
  H.add(limb([0, 2.6, .4], [.5, 13.4, 0], .42, .26, W, 7), limb([-4, 11, .4], [4.6, 11.8, .4], .2, .2, W, 6), limb([-2.6, 6.2, .5], [3.6, 6.7, .5], .17, .17, W, 6)); const s = new T.Shape([[-3.6, 11], [4.2, 11.7], [3.9, 9.4], [3, 9], [3.5, 7.6], [3.1, 6.7], [1.6, 7.3], [.4, 6.5], [-1, 7], [-2.3, 6.3], [-2.7, 8.4], [-2, 8.9], [-3.1, 9.6]].map(p => new T.Vector2(...p))); const sail = at(mesh(new T.ShapeGeometry(s), '#f3e6ca'), 0, 0, .75); sail.material.side = 2; H.add(sail);
  const e = new T.Shape(); e.absarc(0, 0, 1.35, 0, PI, false); H.add(at(mesh(new T.ShapeGeometry(e), '#c8354a'), .5, 9, .82), at(box(.9, 1, .05, '#c8354a', 0), .5, 8.5, .82), ...[[-.35, 9.55], [1.05, 9.5], [.4, 10]].map(([x, y]) => at(cyl(.2, .2, .05, 8, '#fff8ea', 0), x, y, .88, PI / 2)), at(cyl(1.1, .8, 1.1, 9, W2), .5, 13.4, 0), at(mesh(new T.ShapeGeometry(new T.Shape([[0, 0], [3, .7], [0, 1.5]].map(p => new T.Vector2(...p)))), INK), .5, 14.4, 0, 0, .3, 0));
  for (const d of [-1, 1]) { H.add(at(cyl(.42, .55, 2.6, 9, '#4b4a52', .01), d * 3.2, 3.2, 2.8, 0, 0, d * -PI / 2 + d * .1), at(cyl(.56, .56, .3, 9, '#6d6c76', 0), d * 4.4, 3.35, 2.8, 0, 0, PI / 2)); }
  H.add(mini(SHROOMS.MushShell(), .55, -2.4, 3.1, -2.4), mini(SHROOMS.MushCoral(), .55, 2.1, 3.1, -3.2), mini(shroom(1, '#c8354a'), .8, 1.8, 3.2, 3), ...[[-2.7, 1.6, 1], [2.6, 1.2, -1.6], [2.4, 1.9, .8], [-2, 1.4, -3.4]].map(([x, y, z]) => at(cyl(.2, .42, .4, 7, '#d8d4c4'), x, y, z, 0, 0, x > 0 ? -1.2 : 1.2)), ...[-2.4, .6, 2.6].map((x, i) => at(sc(ico(.55, '#4f9a5a', .1, 1), .7, 1.6, .3), x, 4.2 - i * .2, 5.75)));
  g.add(at(H, 0, 4, -3, -.2, 0, .05)); return g; }

// 2) Útesák: pradávný krab, na krunýři mu roste celý korálový útes. Ve hře je to boss Reefback.
// Klouby ClawL, ClawR (rameno), LegL, LegR a Pearl (perla v otevřené lastuře) hýbe Ui/Shrooms.
const still = m => { m.traverse(q => { delete q.userData.joint; }); return m; };
const emptyShell = () => { const m = still(SHROOMS.MushPearl()); m.children.filter(q => q.position.y >= 2.15 && Math.abs(q.position.z) < .9 && q.position.z >= 0).forEach(q => m.remove(q)); return m; };
export function reef() { seed(3003); const F = '#2f8f9e', F2 = '#1f6675', B = '#a8e6dc', K = '#e0709a', g = G();
  g.add(at(sc(ico(3.8, F, .06, 2), 1.3, .62, 1.05), 0, 4, .4), at(sc(ico(3.2, B, .03, 2), 1.15, .45, .95), 0, 3.05, 1), mouth(3.35, 4.25, F2, 1.8), ...eyes(1.4, 5, 6.9, 3.5, F, .66, '#8affd8', F2));
  for (const d of [-1, 1]) g.add(J(d > 0 ? 'LegR' : 'LegL', ...leg(d, 3.8, 3.7, 1.7, 4, 1.6, F, F2, .62), ...leg(d, 4, 3.6, 0, 4.7, -.5, F, F2, .62), ...leg(d, 3.8, 3.5, -1.6, 4, -2.8, F, F2, .58)),
    J(d > 0 ? 'ClawR' : 'ClawL', ...curve([[d * 3.4, 4.2, 2.6], [d * 5.8, 4.8, 3.6], [d * 6.2, 6, 4.4]], .9, .75, F), claw(d, 1.45, F, B, d * 6.2, 5.8, 4.5, .22, d * -.2)));
  const cap = G(dome(5.4, 3.6, K, 16, .1), ...Array.from({ length: 13 }, (_, i) => { const a = i * 2.4, k = .35 + i % 4 * .17; return at(sc(ico(.45 + i % 3 * .14, '#ffd9e4', .04, 1), 1, .4, 1), S(a) * 5.4 * k, 3.6 * Math.sqrt(1 - k * k * .92) + .05, C(a) * 5.4 * k, C(a) * k * .8, 0, -S(a) * k * .8); }), ...Array.from({ length: 22 }, (_, i) => { const a = i / 22 * PI * 2; return at(cyl(.22, .46, .5, 7, '#e8e2d0'), S(a) * 5.35, .1, C(a) * 5.35, C(a) * 1.2, 0, -S(a) * 1.2); }));
  cap.add(mini(still(SHROOMS.MushCoral()), 1.15, -2.3, 2.7, 1, .4, .25), mini(still(NEW.MushAnemone()), .95, 2.5, 2.5, 1.4, 0, -.25), mini(emptyShell(), 1.25, 0, 3.4, .4), mini(still(NEW.MushUrchin()), .7, -3.6, 1.7, -1, 0, .45), mini(still(NEW.MushStarfish()), .65, 3.9, 1.5, -.6, 0, -.45), mini(still(SHROOMS.MushShell()), .8, -.9, 2.3, 3.1), mini(still(SHROOMS.MushCoral()), .85, 1.8, 2.8, -2.4, 1));
  for (const [x, z, h] of [[-3, -2, 2.6], [-2.4, -2.6, 3.4], [3.3, -2.2, 2.8]]) cap.add(...curve([[x, 1.8, z], [x + .4, 1.8 + h * .4, z], [x - .3, 1.8 + h * .75, z + .2], [x + .2, 1.8 + h, z]], .28, .08, '#5fc27a', 5)); g.add(at(cap, 0, 5.1, -.6, -.1));
  g.add(J('Pearl', at(ico(1.15, '#fff6fb', 0, 3, { roughness: .15, metalness: .1, ...glow('#ffd9ee', .5) }), ...PEARL), at(sc(ico(.24, '#ffffff', 0, 1), 1.3, .8, .4), PEARL[0] - .42, PEARL[1] + .52, PEARL[2] + .95))); return g; }
const PEARL = [0, 11.3, -.6];

// Ježek, kterého Útesák rozhazuje po zemi.
export function urchin() { seed(3011); const g = G(at(sc(ico(.8, '#5b3f8c', .04, 1), 1, .8, 1), 0, .6, 0)); for (let i = 0; i < 34; i++) { const y = 1 - 1.35 * (i + .5) / 34, a = i * 2.4, r = Math.sqrt(1 - y * y), n = new T.Vector3(S(a) * r, y, C(a) * r), l = i % 3 ? 1.6 : 1.95; g.add(limb([n.x * .6, .6 + n.y * .5, n.z * .6], [n.x * l, .6 + n.y * l * .95, n.z * l], .13, .02, i % 3 ? '#7a58b8' : '#3f2b66', 4, 0)); }
  g.add(...two(d => [at(ico(.2, '#fff8ea', 0, 1), d * .27, .85, .62), at(ico(.1, INK, 0, 1), d * .27, .85, .79)])); return g; }

// 3) Kapitán Klepeto: pirátský krab s děrovaným kloboukem hřibem, páskou přes oko a kanonem místo klepeta.
export function captain() { seed(3005); const F = '#e2553c', F2 = '#ad3626', B = '#ffd0b0', N = '#2f3152', g = G();
  g.add(at(sc(ico(3.5, F, .05, 2), 1.2, .8, .95), 0, 4.4, 0), at(sc(ico(2.9, B, .03, 2), 1.05, .6, .86), 0, 3.5, .65), mouth(3.8, 3.35, F2, 1.7), ...eyes(1.35, 5.6, 6.5, 3.2, F, .74, '#ffc62e', F2, true));
  g.add(limb([-1.95, 7.1, 3], [-2.6, 6.5, 1.2], .09, .09, INK, 4, 0), limb([-.7, 7.15, 3.3], [.2, 7.4, 1.6], .09, .09, INK, 4, 0)); for (const d of [-1, 1]) g.add(...leg(d, 3.3, 3.9, 1.5, 3.9, 1.6, F, F2, .58), ...leg(d, 3.5, 3.8, 0, 4.5, -.4, F, F2, .58), ...leg(d, 3.3, 3.7, -1.5, 3.9, -2.6, F, F2, .55), ...curve([[d * 3, 4.6, 1.8], [d * 5.2, 5, 3], [d * 5.6, 6.1, 3.9]], .85, .72, F));
  // opasek s přezkou
  g.add(at(lathe([[4.05, -.35], [4.2, 0], [4.05, .35]], 18, W, .01), 0, 4.2, -.05, 0, 0, 0)); g.children.at(-1).scale.z = .82; g.add(at(box(1.5, 1.1, .3, GOLD, .02), 2.6, 4.25, 2.75, 0, .8, 0));
  g.add(claw(1, 1.75, F, B, 5.6, 5.9, 4, .22, -.2)); const gun = G(at(lathe([[0, 0], [1.05, 0], [1.15, .8], [.85, 3], [.95, 3.5], [.95, 3.9], [.6, 3.9], [.6, 3.2], [0, 3.2]], 12, '#4b4a58', .01), 0, 0, 0), tor(1.12, .13, GOLD, 0, .9, 0), tor(.92, .12, GOLD, 0, 2.4, 0), at(cone(.09, .9, 5, '#e8dcc0'), .5, .7, -1.1, -.6), at(ico(.2, '#ffd34a', 0, 1, glow('#ff8a1a', 1.2)), .5, 1.1, -1.45)); g.add(at(gun, -5.6, 6, 3.9, .75, -.15, 0), at(ico(1.05, W, .03, 1), -5.6, 6, 3.9));
  // klobouk: třírohý, ale z hřibu
  const h = G(dome(3.1, 2.7, N, 13, .05), ...[0, 1, 2].map(i => { const a = i * PI * 2 / 3 + PI / 3, q = G(at(sc(ico(1, N, .03, 2), 3.1, 1.25, .5), 0, .75, 2.55, -.28)); q.add(at(sc(ico(1, GOLD, .01, 2), 3.15, .22, .55), 0, 1.85, 2.3, -.28)); q.rotation.y = a + PI / 3 * 2; return q; }), ...[[.9, 1.1], [-1.2, .7], [.2, -1.2], [-1.6, -.9], [1.8, -.2]].map(([x, z]) => at(sc(ico(.42, CREAM, 0, 1), 1, .4, 1), x, 2.62 - (x * x + z * z) * .27, z, z * .4, 0, -x * .4)));
  h.add(at(G(at(sc(ico(.8, CREAM, .02, 1), 1.2, .85, .4), 0, .4, 0), at(box(.6, .7, .4, CREAM, .02), 0, -.35, 0), ...two(d => at(ico(.17, INK, 0, 1), d * .3, .3, .32)), limb([-1.1, -.9, -.1], [1.1, .2, -.1], .11, .11, CREAM, 5, 0), limb([1.1, -.9, -.1], [-1.1, .2, -.1], .11, .11, CREAM, 5, 0)), 0, 1.15, 3.35, -.2), ...curve([[-2.2, 1.6, -.6], [-3.4, 3.4, -1.4], [-4.8, 4, -2.4], [-6, 3.4, -3]], .55, .12, '#e2354a', 6)); h.scale.setScalar(1.22); g.add(at(G(h), 0, 7.5, -1.1, .02, 0, .07)); return g; }
export const CRABS = { wreck, reef, captain };
export const REEFBACK = { MushReefback: reef, MiniUrchin: urchin };
