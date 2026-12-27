import * as THREE from 'three';
import { mat, box, vcolBox, mergeByMaterial } from '../lib.js';

export const budget = 1500;

export function build() {
  const g = new THREE.Group();
  g.name = 'Apartment';

  const h = 20.0;
  // Off-white urban apartment tower (14 x 10 x 20 m) with ground shadow gradient
  g.add(vcolBox(14.2, h, 10.2, '#ebe8e0', 0, h * 0.5, 0, mat.vcol, 0.26));
  g.add(vcolBox(14.5, 1.2, 10.5, '#7e8691', 0, 0.6, 0));
  // Terracotta accent cornice band & roof parapet
  g.add(vcolBox(14.6, 1.4, 10.6, '#d96b4e', 0, h - 1.4, 0));
  g.add(vcolBox(14.8, 0.45, 10.8, '#d4d0c8', 0, h + 0.15, 0));
  // Rooftop stair/lift penthouse
  g.add(vcolBox(4.0, 3.0, 4.0, '#d8d5cd', -3.0, h + 1.5, -1.0));

  // 5 floors of reflective glass window bands + cantilevered balconies
  for (let f = 0; f < 5; f++) {
    const fy = 3.2 + f * 3.3;
    g.add(box(12.6, 1.45, 10.34, mat.glass, 0, fy, 0));
    // Left and right balconies on front face
    for (const bx of [-3.8, 3.8]) {
      g.add(vcolBox(4.2, 0.24, 1.10, '#dedbd3', bx, fy - 0.85, 5.50));
      g.add(vcolBox(4.2, 0.82, 0.14, '#2d3440', bx, fy - 0.34, 5.98));
    }
  }
  return mergeByMaterial(g);
}
