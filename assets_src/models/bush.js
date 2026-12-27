import * as THREE from 'three';
import { mat, makeRng, paintGeo, mergeByMaterial } from '../lib.js';

export const budget = 800;

export function build() {
  const g = new THREE.Group();
  g.name = 'Bush';

  const rng = makeRng(404);
  const parts = [
    [0.0, 0.55, 0.0, 0.95, '#4f8c30'],
    [-0.65, 0.42, 0.28, 0.68, '#417826'],
    [0.62, 0.44, -0.24, 0.72, '#5a9936'],
  ];
  for (const [x, y, z, r, hex] of parts) {
    const geo = new THREE.IcosahedronGeometry(r, 1).toNonIndexed();
    const p = geo.attributes.position;
    for (let i = 0; i < p.count; i++) {
      const k = 0.85 + rng() * 0.25;
      p.setXYZ(i, p.getX(i) * k, p.getY(i) * k * 0.65, p.getZ(i) * k);
    }
    geo.computeVertexNormals();
    const m = new THREE.Mesh(paintGeo(geo, hex, 0.35, -r * 0.65, r * 0.65), mat.vcol_foliage);
    m.position.set(x, y, z);
    g.add(m);
  }
  return mergeByMaterial(g);
}
