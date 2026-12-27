import * as THREE from 'three';
import { mat, makeRng, paintGeo, mergeByMaterial } from '../lib.js';

export const budget = 800;

function foliageBlob(r, seed, hexTop, hexBot, sx = 1, sy = 1, sz = 1) {
  const rng = makeRng(seed);
  const g = new THREE.IcosahedronGeometry(r, 1).toNonIndexed();
  const p = g.attributes.position;
  // Perturb vertices deterministically by rounded position key so seams stay watertight
  const map = new Map();
  for (let i = 0; i < p.count; i++) {
    const key = `${Math.round(p.getX(i) * 50)},${Math.round(p.getY(i) * 50)},${Math.round(p.getZ(i) * 50)}`;
    if (!map.has(key)) map.set(key, 0.84 + rng() * 0.30);
    const k = map.get(key);
    p.setXYZ(i, p.getX(i) * k * sx, p.getY(i) * k * sy, p.getZ(i) * k * sz);
  }
  g.computeVertexNormals();
  g.computeBoundingBox();
  const cTop = new THREE.Color(hexTop);
  const cBot = new THREE.Color(hexBot);
  const cols = new Float32Array(p.count * 3);
  const y0 = g.boundingBox.min.y, y1 = g.boundingBox.max.y;
  for (let i = 0; i < p.count; i++) {
    const t = THREE.MathUtils.clamp((p.getY(i) - y0) / (y1 - y0), 0, 1);
    const c = cBot.clone().lerp(cTop, t);
    cols[i * 3] = c.r; cols[i * 3 + 1] = c.g; cols[i * 3 + 2] = c.b;
  }
  g.setAttribute('color', new THREE.BufferAttribute(cols, 3));
  return g;
}

export function build() {
  const g = new THREE.Group();
  g.name = 'TreeNeem';

  // Tapered organic trunk with darker root base
  const trunkGeo = paintGeo(new THREE.CylinderGeometry(0.18, 0.32, 3.2, 7), '#5c4028', 0.35, -1.6, 1.6);
  const trunk = new THREE.Mesh(trunkGeo, mat.vcol_foliage);
  trunk.position.set(0, 1.6, 0);
  g.add(trunk);

  // 6 organic perturbed foliage clusters with sunlit/shaded greens
  const clusters = [
    [0.0, 4.4, 0.0, 1.65, 101, '#4f9a38', '#24521c'],
    [-1.1, 3.8, 0.5, 1.35, 102, '#478e32', '#1f4918'],
    [1.1, 3.9, -0.4, 1.40, 103, '#54a23b', '#26581e'],
    [0.3, 3.7, 1.1, 1.25, 104, '#43842d', '#1d4416'],
    [-0.4, 3.8, -1.1, 1.30, 105, '#4b9235', '#224e1a'],
    [0.1, 5.2, 0.1, 1.15, 106, '#62b346', '#2f6823'],
  ];
  for (const [x, y, z, r, seed, top, bot] of clusters) {
    const m = new THREE.Mesh(foliageBlob(r, seed, top, bot, 1.1, 0.85, 1.1), mat.vcol_foliage);
    m.position.set(x, y, z);
    g.add(m);
  }
  return mergeByMaterial(g);
}
