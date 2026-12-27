import * as THREE from 'three';
import { mat, makeRng, paintGeo, mergeByMaterial } from '../lib.js';

export const budget = 800;

function cluster(r, seed, sx, sy, sz) {
  const rng = makeRng(seed);
  const g = new THREE.IcosahedronGeometry(r, 1).toNonIndexed();
  const p = g.attributes.position;
  for (let i = 0; i < p.count; i++) {
    const k = 0.88 + rng() * 0.22;
    p.setXYZ(i, p.getX(i) * k * sx, p.getY(i) * k * sy, p.getZ(i) * k * sz);
  }
  g.computeVertexNormals();
  return paintGeo(g, '#2e6e28', 0.34, -r * sy, r * sy);
}

export function build() {
  const g = new THREE.Group();
  g.name = 'TreeBanyan';

  // Thick gnarled main trunk
  const trunk = new THREE.Mesh(paintGeo(new THREE.CylinderGeometry(0.62, 0.92, 3.6, 8), '#5a422c', 0.35, -1.8, 1.8), mat.vcol_foliage);
  trunk.position.set(0, 1.8, 0);
  g.add(trunk);

  // 6 iconic hanging aerial prop roots
  for (let i = 0; i < 6; i++) {
    const a = (i * Math.PI * 2) / 6 + 0.3;
    const rad = 1.65 + (i % 2) * 0.55;
    const root = new THREE.Mesh(paintGeo(new THREE.CylinderGeometry(0.06, 0.09, 3.4, 5), '#684f36', 0.3, -1.7, 1.7), mat.vcol_foliage);
    root.position.set(Math.cos(a) * rad, 1.7, Math.sin(a) * rad);
    g.add(root);
  }

  // Sprawling wide umbrella canopy (9 m wide)
  const spots = [
    [0.0, 4.9, 0.0, 2.3, 201, 1.35, 0.72, 1.35],
    [-2.4, 4.2, 0.8, 1.8, 202, 1.2, 0.72, 1.2],
    [2.4, 4.3, -0.7, 1.85, 203, 1.2, 0.72, 1.2],
    [0.7, 4.1, 2.3, 1.75, 204, 1.2, 0.72, 1.2],
    [-0.9, 4.2, -2.3, 1.8, 205, 1.2, 0.72, 1.2],
    [2.0, 4.1, 1.9, 1.5, 206, 1.1, 0.7, 1.1],
  ];
  for (const [x, y, z, r, s, sx, sy, sz] of spots) {
    const m = new THREE.Mesh(cluster(r, s, sx, sy, sz), mat.vcol_foliage);
    m.position.set(x, y, z);
    g.add(m);
  }
  return mergeByMaterial(g);
}
