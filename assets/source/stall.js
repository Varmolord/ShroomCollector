import { T, R, seed, mesh, at, G, lathe, ico, box, cyl, limb, shroom, mat } from './lib.js';
// Kloub: díly uvnitř se při exportu oddělí, aby se jimi dalo ve hře hýbat (viz NpcRigs.luau).
const J = (name, ...c) => { const g = G(...c); g.userData.joint = name; return g; };
const WOOD = '#8a5f3f', DARK = '#5f4230', LIGHT = '#c99a66', CREAM = '#f1e3c6', MOSS = '#6f8f3c', BRASS = '#d9a441';

export function bolete() { seed(11); const g = new T.Group();
  g.add(lathe([[0, 0], [1.75, 0], [2.0, .9], [1.65, 2.6], [1.3, 4.2], [1.2, 5], [0, 5]], 11, '#ecdcbc', .07));
  // zástěra
  g.add(lathe([[1.86, .5], [2.12, 1], [1.76, 2.6], [1.56, 3.2]], 6, '#7a4a33', .02, {}, -.95, 1.9), at(box(1.1, .7, .16, '#5e3726'), 0, 1.75, 2.02, -.15));
  // hřib: hnědý klobouk, žlutý spodek, mech a dvě malé houbičky
  const c = G(lathe([[0, 2.7], [1.3, 2.5], [2.7, 1.65], [3.35, .5], [3.1, -.15]], 12, '#93532c', .1), lathe([[3.1, -.15], [2.2, -.25], [1, .05], [0, .1]], 12, '#dcb765', .05));
  const m = ico(1.25, MOSS, .16); m.scale.y = .32; c.add(at(m, -1.15, 2.2, .5, .1, 0, .42)); const m2 = ico(.7, '#86a548', .16); m2.scale.y = .35; c.add(at(m2, -2.0, 1.75, 1.2, .3, 0, .6));
  c.add(at(shroom(.3, '#e8893a', '#f6ead2', .15, false), -1.3, 2.45, .5), at(shroom(.2, '#e8893a', '#f6ead2', -.2, false), -.75, 2.6, .85));
  g.add(J('Hat', at(c, 0, 5.05, -.35, -.2, 0, -.1)));
  // obličej
  for (const x of [-.52, .52]) { g.add(J('Eyes', at(ico(.17, '#2b2020', 0, 1, { roughness: .3 }), x, 4.0, 1.34))); const t = mesh(new T.TorusGeometry(.4, .06, 5, 9), BRASS, { metalness: .5, roughness: .4 }); g.add(at(t, x, 3.95, 1.5));
    g.add(at(box(.75, .2, .28, '#f4efe2', .05), x * 1.1, 4.52, 1.42, 0, 0, x > 0 ? -.2 : .2)); }
  g.add(at(box(.3, .07, .07, BRASS, 0), 0, 3.98, 1.55), at(ico(.36, '#dcb99a', .1), 0, 3.55, 1.62));
  // bílý knír a krátký rozcuchaný vous
  for (const d of [-1, 1]) { const k = mesh(new T.ConeGeometry(.36, 1.5, 6), '#f4efe2'); g.add(at(k, d * .72, 3.2, 1.7, 0, 0, d * -1.85)); }
  for (let i = -2; i <= 2; i++) { const k = mesh(new T.ConeGeometry(.36, 1.45 - Math.abs(i) * .22, 5), i % 2 ? '#e6dfcc' : '#f4efe2'); g.add(at(k, i * .4, 2.55 + Math.abs(i) * .12, 1.62 - Math.abs(i) * .1, Math.PI - .12, 0, 0)); }
  // ruce: R drží minci, L leží na pultu
  g.add(J('ArmR', limb([1.45, 3, .3], [2.6, 2.7, 1.5], .42, .34, '#e3d1ad')), J('ForeR', limb([2.6, 2.7, 1.5], [2.75, 4.0, 2.3], .34, .3, '#e3d1ad'), at(ico(.46, '#ecdcbc', .08), 2.75, 4.2, 2.4)));
  g.add(J('Item', at(cyl(.5, .5, .14, 10, '#ffc94a', 0, { metalness: .4, roughness: .35 }), 2.8, 4.95, 2.45, 1.35, 0, .2)));
  g.add(J('ArmL', limb([-1.45, 3, .3], [-2.6, 2.5, 1.2], .42, .36, '#e3d1ad')), J('ForeL', limb([-2.6, 2.5, 1.2], [-2.45, 2.95, 2.5], .36, .32, '#e3d1ad'), at(ico(.48, '#ecdcbc', .08), -2.45, 2.95, 2.55))); return g; }

export function stump() { seed(23); const g = new T.Group(), B = '#7d5a43', B2 = '#6a4a37';
  g.add(lathe([[0, 0], [2.5, 0], [2.0, .8], [1.75, 2.4], [1.8, 4.2], [2.05, 5.4]], 11, B, .12), at(cyl(1.95, 1.95, .2, 11, '#d9b27c', .05), 0, 5.4, 0));
  for (const r of [1.4, .85, .35]) g.add(at(mesh(new T.TorusGeometry(r, .05, 3, 11), '#a87b4c'), 0, 5.52, 0, Math.PI / 2));
  for (let i = 0; i < 6; i++) { const a = i * 1.05 + .3; g.add(limb([Math.cos(a) * 1.6, .9, Math.sin(a) * 1.6], [Math.cos(a) * 3.1, .05, Math.sin(a) * 3.1], .55, .18, B2)); }
  // výhonek s listy
  const sap = J('Hat', limb([.3, 5.4, 0], [.6, 6.4, .1], .18, .1, B2)); for (const [x, y, z, r] of [[1.0, 6.45, .3, .5], [.2, 6.6, .1, .45], [.65, 6.95, .1, .5]]) { const l = ico(r, R() > .5 ? '#7fae45' : '#94bd52', .16); l.scale.y = .65; sap.add(at(l, x, y, z)); } g.add(sap);
  // choroše na boku
  for (const [y, a, r] of [[4.7, 2.5, .95], [3.8, 2.75, .8], [4.4, .35, .7]]) { const f = lathe([[0, .35], [r * .7, .25], [r, 0], [r * .8, -.12], [0, -.1]], 9, '#e8893a', .04); g.add(at(f, Math.cos(a) * 1.9, y, Math.sin(a) * 1.7)); }
  // obličej: velké ospalé oči, nos ze suku, lišejníkový knír, tyrkysová šála
  for (const x of [-.72, .72]) { g.add(J('Eyes', at(ico(.48, '#fbf4e2', 0, 2), x, 3.95, 1.42), at(ico(.2, '#2f2622', 0, 1), x * .92, 3.88, 1.86))); const l = lathe([[.56, 0], [.42, .36], [0, .56]], 9, B2, .02); g.add(at(l, x, 4.05, 1.4, .05, 0, x > 0 ? -.18 : .18)); }
  g.add(at(ico(.42, B2, .12), 0, 3.4, 1.85)); for (const d of [-1, 1]) for (let i = 0; i < 3; i++) { const k = mesh(new T.ConeGeometry(.34, 1.7 - i * .3, 6), ['#cddfb8', '#b9cfa2', '#a9c190'][i]); g.add(at(k, d * (.75 - i * .18), 2.98 - i * .22, 1.85 - i * .03, 0, 0, d * -(1.75 + i * .45))); }
  g.add(at(lathe([[1.85, .3], [2.15, .1], [2.1, -.35], [1.8, -.45]], 11, '#2f8f8b', .06), 0, 2.3, 0), at(box(.7, 1.7, .2, '#27797a', .06), 1.1, 1.35, 1.92, -.1, 0, .12));
  // ruce: R drží svitek s úkolem
  g.add(J('ArmR', limb([1.6, 3, .4], [2.9, 2.6, 1.3], .38, .3, B2)), J('ForeR', limb([2.9, 2.6, 1.3], [2.9, 4.1, 2.2], .3, .24, B2), at(ico(.42, B, .14), 2.9, 4.25, 2.25)));
  g.add(J('Item', at(cyl(.3, .3, 1.7, 8, '#f1e3c6', .02), 2.95, 4.75, 2.35, 0, 0, 1.35), at(cyl(.34, .34, .3, 8, '#c8442f', 0), 2.95, 4.75, 2.35, 0, 0, 1.35)));
  g.add(J('ArmL', limb([-1.6, 3, .4], [-2.8, 2.4, 1.2], .38, .32, B2)), J('ForeL', limb([-2.8, 2.4, 1.2], [-2.55, 2.95, 2.5], .32, .28, B2), at(ico(.44, B, .14), -2.55, 2.95, 2.6))); return g; }

export function stall() { seed(5); const g = new T.Group();
  // pult z padlého kmene
  g.add(at(cyl(1.35, 1.45, 11, 10, DARK, .1), 0, 1.25, 3.2, 0, 0, Math.PI / 2)); for (const d of [-1, 1]) g.add(at(cyl(1.18, 1.18, .12, 10, LIGHT, .03), d * 5.55, 1.25, 3.2, 0, 0, Math.PI / 2), at(cyl(.6, .6, .16, 9, '#a9784a', .02), d * 5.56, 1.25, 3.2, 0, 0, Math.PI / 2));
  for (let i = 0; i < 3; i++) g.add(at(box(11.6, .26, .95, i % 2 ? WOOD : '#9a6c48', .05), 0, 2.62, 2.35 + i * .98));
  // větve jako sloupky a látková stříška
  for (const x of [-5.4, 5.4]) { g.add(limb([x, 0, 3.6], [x * 1.02, 8.6, 3.9], .34, .24, DARK), limb([x, 0, -2], [x * .98, 10.6, -2.1], .36, .26, DARK), limb([x * 1.01, 6.4, 3.85], [x * .8, 8.6, 3.9], .16, .12, DARK)); }
  g.add(limb([-6.2, 8.5, 3.9], [6.2, 8.6, 3.9], .22, .2, WOOD), limb([-6.2, 10.6, -2.1], [6.2, 10.5, -2.1], .22, .2, WOOD));
  const n = 9, w = 13 / n; for (let i = 0; i < n; i++) { const c = i % 2 ? CREAM : '#3f7d55', x = -6.5 + w * (i + .5); g.add(at(box(w, .14, 7.1, c, .05), x, 9.75, 1.1, .3), ); const f = mesh(new T.CylinderGeometry(w / 2, w / 2, .13, 8, 1, false, 0, Math.PI), c); g.add(at(f, x, 8.63, 4.55, Math.PI / 2 , Math.PI / 2, 0)); }
  // visící cedule s mincí
  const sg = new T.Group(); sg.add(at(box(5, 1.9, .3, '#9a6c48', .06), 0, 0, 0), at(box(5.3, .2, .42, DARK, .03), 0, .98, 0), at(box(5.3, .2, .42, DARK, .03), 0, -.98, 0), at(cyl(.62, .62, .2, 10, '#ffc94a', 0, { metalness: .3, roughness: .4 }), 1.45, 0, .2, Math.PI / 2), at(shroom(.36, '#c8442f', CREAM, 0, true), -1.45, -.72, .3), at(box(.95, .18, .16, CREAM, 0), -.05, 0, .2), at(box(.42, .16, .16, CREAM, 0), .3, .14, .2, 0, 0, -.75), at(box(.42, .16, .16, CREAM, 0), .3, -.14, .2, 0, 0, .75));
  g.add(at(sg, 0, 11.6, 1.2, -.06), limb([-1.9, 9.6, 1.1], [-1.9, 11.2, 1.1], .13, .13, DARK), limb([1.9, 9.6, 1.1], [1.9, 11.2, 1.1], .13, .13, DARK));
  // lucerny
  for (const x of [-4.5, 4.5]) { g.add(limb([x, 8.4, 3.95], [x, 7.3, 4], .05, .05, '#3b3230'), at(cyl(.2, .55, .35, 6, '#3b3230', 0), x, 7.2, 4), at(cyl(.4, .36, .75, 6, '#ffd37a', 0, { emissive: '#ffae3d', emissiveIntensity: 1.6 }), x, 6.68, 4), at(cyl(.48, .48, .14, 6, '#3b3230', 0), x, 6.25, 4)); const l = new T.PointLight('#ffb35c', 14, 12); l.position.set(x, 6.4, 5); g.add(l); }
  // zboží na pultu
  const tray = (x, cols) => { g.add(at(box(2.3, .5, 1.6, LIGHT, .04), x, 3, 3.5)); cols.forEach((c, i) => g.add(at(shroom(.26, c, CREAM, R(-.2, .2), i % 2 == 0), x - .7 + (i % 3) * .7, 3.15, 3.15 + Math.floor(i / 3) * .7, 0, R(0, 6)))); };
  tray(-4.1, ['#c8442f', '#c8442f', '#c49a6c', '#c8442f', '#c49a6c', '#c8442f']); tray(4.2, ['#5cc4e0', '#ffc428', '#5cc4e0', '#f29ac0', '#5cc4e0', '#ffc428']);
  // bedny, sud, pytel mincí
  const crate = (x, z, r, k = 1) => { const c = G(at(box(2.2, 2, 2.2, WOOD, .04), 0, 1, 0)); for (const y of [.25, 1.75]) c.add(at(box(2.34, .34, 2.34, LIGHT, .03), 0, y, 0)); c.scale.setScalar(k); return at(c, x, 0, z, 0, r); };
  g.add(crate(7.6, 2.4, .35), crate(7.9, 4.9, -.3, .75)); for (let i = 0; i < 4; i++) g.add(at(shroom(.42, ['#7a2ca0', '#c8442f', '#e8893a', '#c49a6c'][i], CREAM, R(-.3, .3)), 7.1 + (i % 2) * .9, 1.8, 1.9 + Math.floor(i / 2) * .9, 0, i));
  g.add(at(lathe([[0, 0], [1, 0], [1.3, 1.1], [1.05, 2.3], [0, 2.3]], 9, WOOD, .04), -7.5, 0, 3.2)); for (const y of [.55, 1.75]) g.add(at(mesh(new T.TorusGeometry(1.2, .1, 4, 9), '#4b4446'), -7.5, y, 3.2, Math.PI / 2)); g.add(at(shroom(.7, '#e8893a', CREAM, .12), -7.5, 2.1, 3.2));
  g.add(at(lathe([[0, 0], [.9, 0], [1.05, .7], [.45, 1.5], [.65, 1.85]], 8, '#b99566', .08), -5.9, 0, 5.6)); for (let i = 0; i < 6; i++) g.add(at(cyl(.3, .3, .1, 9, '#ffc94a', 0, { metalness: .4, roughness: .35 }), -5.2 + R(-.5, .9), -.42 + i * .02, 6.4 + R(-.5, .5), R(-.3, .3), 0, R(-.3, .3)));
  return g; }
