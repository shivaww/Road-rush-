import * as THREE from 'three';
import { mat, paintGeo, mergeByMaterial } from '../lib.js';

export const budget = 800;

export function build() {
  const g = new THREE.Group();
  g.name = 'TreeAshoka';

  // Slender trunk
  const trunk = new THREE.Mesh(paintGeo(new THREE.CylinderGeometry(0.12, 0.19, 1.4, 7), '#5c4129', 0.35, -0.7, 0.7), mat.vcol_foliage);
  trunk.position.set(0, 0.7, 0);
  g.add(trunk);

  // Sculpted 3-tier narrow Ashoka spire
  const tiers = [
    [0.95, 0.52, 2.4, 2.3, '#225824'],
    [0.78, 0.36, 2.2, 4.1, '#2b6b2d'],
    [0.52, 0.04, 2.1, 5.8, '#388238'],
  ];
  for (const [rb, rt, h, y, hex] of tiers) {
    const cone = new THREE.Mesh(paintGeo(new THREE.CylinderGeometry(rt, rb, h, 9), hex, 0.30, -h * 0.5, h * 0.5), mat.vcol_foliage);
    cone.position.set(0, y, 0);
    g.add(cone);
  }
  return mergeByMaterial(g);
}
