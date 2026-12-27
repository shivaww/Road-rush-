import * as THREE from 'three';
import { mat, vcolBox, mergeByMaterial } from '../lib.js';

export const budget = 1500;

export function build() {
  const g = new THREE.Group();
  g.name = 'TeaStall';

  // Cozy hill roadside chai stall (4 x 3 x 3 m)
  g.add(vcolBox(4.2, 2.6, 2.8, '#8b5c3e', 0, 1.3, -0.2, mat.vcol, 0.24));
  // Slanted blue corrugated tin roof overhang
  const roof = vcolBox(4.9, 0.14, 4.2, '#2d6fa0', 0, 2.86, 0.25);
  roof.rotation.x = 0.18;
  g.add(roof);
  // Front wooden support posts
  for (const px of [-2.0, 2.0]) {
    g.add(vcolBox(0.16, 2.65, 0.16, '#5c3c24', px, 1.32, 1.85));
  }
  // Serving counter + customer bench
  g.add(vcolBox(3.8, 0.96, 0.72, '#c8966c', 0, 0.48, 1.55, mat.vcol, 0.2));
  g.add(vcolBox(2.9, 0.46, 0.56, '#5e3a24', 0, 0.23, 2.85));
  // Bright yellow fascia signboard
  g.add(vcolBox(3.6, 0.52, 0.10, '#ffc300', 0, 2.48, 1.88));

  return mergeByMaterial(g);
}
