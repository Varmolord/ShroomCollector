import * as T from 'three';
export { T };
let s = 7; export const seed = v => { s = v; };
export const R = (a = 0, b = 1) => { s = (s * 16807) % 2147483647; return a + (b - a) * s / 2147483647; };
const h = (x, y, z, k) => { const v = Math.sin(x * 12.9898 + y * 78.233 + z * 37.719 + k * 9.17) * 43758.5453; return (v - Math.floor(v)) * 2 - 1; };
export function jit(g, a) { const p = g.attributes.position, k = Math.floor(R(0, 999));
  for (let i = 0; i < p.count; i++) { const x = +p.getX(i).toFixed(3), y = +p.getY(i).toFixed(3), z = +p.getZ(i).toFixed(3);
    p.setXYZ(i, x + h(x, y, z, k) * a, y + h(x, y, z, k + 1) * a, z + h(x, y, z, k + 2) * a); }
  return g; }
const cache = {};
export const mat = (c, o = {}) => { const key = c + JSON.stringify(o); return cache[key] ||= new T.MeshStandardMaterial({ color: c, flatShading: true, roughness: .9, side: T.DoubleSide, ...o }); };
export const mesh = (g, c, o) => { const m = new T.Mesh(g.index ? g.toNonIndexed() : g, mat(c, o)); m.geometry.computeVertexNormals(); m.castShadow = m.receiveShadow = true; return m; };
export const at = (m, x, y, z, rx = 0, ry = 0, rz = 0) => { m.position.set(x, y, z); m.rotation.set(rx, ry, rz); return m; };
export const G = (...c) => { const g = new T.Group(); c.flat().forEach(i => i && g.add(i)); return g; };
export const lathe = (pts, seg, c, j = .06, o, ts = 0, tl = Math.PI * 2) => mesh(jit(new T.LatheGeometry(pts.map(p => new T.Vector2(...p)), seg, ts, tl), j), c, o);
export const ico = (r, c, j = .1, d = 1, o) => mesh(jit(new T.IcosahedronGeometry(r, d), j * r), c, o);
export const box = (x, y, z, c, j = .03, o) => mesh(jit(new T.BoxGeometry(x, y, z), j), c, o);
export const cyl = (r1, r2, l, seg, c, j = .04, o) => mesh(jit(new T.CylinderGeometry(r1, r2, l, seg), j), c, o);
export function limb(a, b, r1, r2, c, seg = 6, j = .05, o) { const A = new T.Vector3(...a), B = new T.Vector3(...b), d = B.clone().sub(A);
  const m = cyl(r2, r1, d.length(), seg, c, j, o); m.position.copy(A).addScaledVector(d, .5); m.quaternion.setFromUnitVectors(new T.Vector3(0, 1, 0), d.normalize()); return m; }

export function shroom(k, cap, stem = '#efe3cb', lean = .1, spots = true) {
  const g = G(lathe([[0, 0], [.62, 0], [.42, .5], [.34, 2.2], [.4, 3.1], [0, 3.1]], 7, stem, .04));
  const c = G(lathe([[0, 1.45], [.7, 1.3], [1.6, .75], [2.05, 0], [1.75, -.18], [.4, .1]], 10, cap, .09));
  if (spots) for (let i = 0; i < 5; i++) { const a = i * 1.26 + R(0, .5), r = i ? 1.15 : .15; const d = ico(.24, '#fff4e0', .1, 0); d.scale.y = .4; at(d, Math.cos(a) * r, i ? 1.1 : 1.5, Math.sin(a) * r, Math.sin(a) * .5, 0, -Math.cos(a) * .5); c.add(d); }
  at(c, 0, 3, 0, R(-.12, .12), 0, R(-.12, .12)); g.add(c); g.rotation.z = lean; g.scale.setScalar(k); return G(g); }

export const char = () => G(at(box(2, 2, 1, '#5d7fa8', 0), 0, 3, 0), at(box(.95, 2, .95, '#4a5568', 0), -.5, 1, 0), at(box(.95, 2, .95, '#4a5568', 0), .5, 1, 0),
  at(box(.95, 2, .95, '#e8c39e', 0), -1.5, 3, 0), at(box(.95, 2, .95, '#e8c39e', 0), 1.5, 3, 0), at(cyl(.62, .62, 1.15, 12, '#e8c39e', 0), 0, 4.65, 0));

export function setup(w, hgt, sky, fog) { const r = new T.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true }); r.setSize(w, hgt); r.setPixelRatio(1.5);
  r.shadowMap.enabled = true; r.shadowMap.type = T.PCFSoftShadowMap; r.toneMapping = T.ACESFilmicToneMapping; r.toneMappingExposure = 1.15; document.body.append(r.domElement);
  const sc = new T.Scene(); sc.background = new T.Color(sky); if (fog) sc.fog = new T.Fog(sky, ...fog); return { r, sc }; }
export function sun(sc, x, y, z, size, i = 3) { const l = new T.DirectionalLight('#ffe9c4', i); l.position.set(x, y, z); l.castShadow = true; l.shadow.mapSize.set(4096, 4096); l.shadow.bias = -.0004; l.shadow.normalBias = .05;
  Object.assign(l.shadow.camera, { left: -size, right: size, top: size, bottom: -size, near: 1, far: 400 }); sc.add(l, l.target); return l; }
