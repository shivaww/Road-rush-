import * as THREE from 'three';
import { mat, vcolBox, vcolMesh, mergeByMaterial } from '../lib.js';

export const budget = 1500;

export function build() {
  const g = new THREE.Group();
  g.name = 'WaterTower';

  // 4 concrete columns + 2 horizontal tie-beam rings (6 x 6 x 14 m)
  for (const px of [-2.0, 2.0]) {
    for (const pz of [-2.0, 2.0]) {
      g.add(vcolBox(0.68, 10.6, 0.68, '#9aa2ab', px, 5.3, pz, mat.vcol, 0.25));
    }
  }
  for (const by of [3.8, 7.6]) {
    g.add(vcolBox(4.7, 0.38, 0.38, '#8d959f', 0, by, 2.0));
    g.add(vcolBox(4.7, 0.38, 0.38, '#8d959f', 0, by, -2.0));
    g.add(vcolBox(0.38, 0.38, 4.7, '#8d959f', 2.0, by, 0));
    g.add(vcolBox(0.38, 0.38, 4.7, '#8d959f', -2.0, by, 0));
  }
  // Conical concrete hopper + cylindrical tank + dome lid
  g.add(vcolMesh(new THREE.CylinderGeometry(3.15, 1.85, 1.4, 16), '#a5adb6', 0, 10.1, 0, mat.vcol, 0.2));
  g.add(vcolMesh(new THREE.CylinderGeometry(3.15, 3.15, 3.2, 16), '#b9c0c8', 0, 12.4, 0, mat.vcol, 0.16));
  g.add(vcolMesh(new THREE.CylinderGeometry(0.45, 3.22, 0.65, 16), '#9da5ae', 0, 14.3, 0));

  return mergeByMaterial(g);
}
