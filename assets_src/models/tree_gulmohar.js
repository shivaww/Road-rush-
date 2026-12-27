import * as THREE from 'three';
import { mat, makeRng, paintGeo, mergeByMaterial } from '../lib.js';

export const budget = 800;

function blossom(r, seed, hex, sy = 0.52) {
  const rng = makeRng(seed);
  const g = new THREE.IcosahedronGeometry(r, 1).toNonIndexed();
  const p = g.attributes.position;
  for (let i = 0; i < p.count; i++) {
    const k = 0.86 + rng() * 0.24;
    p.setXYZ(i, p.getX(i) * k, p.getY(i) * k * sy, p.getZ(i) * k);
  }
  g.computeVertexNormals();
  return paintGeo(g, hex, 0.30, -r * sy, r * sy);
}

export function build() {
  const g = new THREE.Group();
  g.name = 'TreeGulmohar';

  // Forked trunk
  const t1 = new THREE.Mesh(paintGeo(new THREE.CylinderGeometry(0.20, 0.30, 2.4, 7), '#523a24', 0.35, -1.2, 1.2), mat.vcol_foliage);
  t1.position.set(0, 1.2, 0);
  g.add(t1);
  for (const s of [-1, 1]) {
    const b = new THREE.Mesh(paintGeo(new THREE.CylinderGeometry(0.11, 0.18, 1.8, 6), '#523a24'), mat.vcol_foliage);
    b.position.set(s * 0.55, 2.8, 0);
    b.rotation.z = -s * 0.42;
    g.add(b);
  }

  // Broad umbrella crown: rich natural vermilion-crimson blossoms with deep botanical green foliage patches
  const patches = [
    [0.0, 4.1, 0.0, 2.3, 301, '#c93a1a', 0.48],
    [-1.7, 3.7, 0.6, 1.6, 302, '#d94b20', 0.50],
    [1.7, 3.8, -0.5, 1.65, 303, '#b83216', 0.50],
    [0.5, 3.6, 1.5, 1.45, 304, '#2c5e22', 0.50],
    [-0.8, 3.6, -1.5, 1.50, 305, '#2a5820', 0.50],
    [0.2, 4.6, 0.2, 1.4, 306, '#e55c26', 0.45],
  ];
  for (const [x, y, z, r, s, hex, sy] of patches) {
    const m = new THREE.Mesh(blossom(r, s, hex, sy), mat.vcol_foliage);
    m.position.set(x, y, z);
    g.add(m);
  }
  return mergeByMaterial(g);
}
