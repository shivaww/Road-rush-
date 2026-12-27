import * as THREE from 'three';
import { mat, box, vcolBox, mergeByMaterial } from '../lib.js';

export const budget = 1500;

export function build() {
  const g = new THREE.Group();
  g.name = 'GlassOffice';

  // Sleek modern glass corporate tower (16 x 12 x 30 m)
  // Core reflective glass curtain wall
  g.add(box(15.8, 29.4, 11.8, mat.glass, 0, 14.7, 0));
  // Vertical architectural aluminum mullions & horizontal floor spandrel slabs
  for (let f = 0; f <= 8; f++) {
    const fy = 0.6 + f * 3.6;
    g.add(vcolBox(16.3, 0.55, 12.3, '#22455c', 0, fy, 0));
  }
  for (const mx of [-7.9, -2.6, 2.6, 7.9]) {
    g.add(vcolBox(0.55, 29.8, 12.2, '#1c384b', mx, 14.9, 0));
  }
  // Rooftop crown, glowing cyan cornice strip & mechanical penthouse
  g.add(vcolBox(16.8, 1.4, 12.8, '#cad4de', 0, 30.1, 0));
  g.add(box(16.9, 0.24, 12.9, mat.lamp_head, 0, 29.3, 0));
  g.add(vcolBox(6.0, 2.6, 5.0, '#9db0c2', 0, 32.0, 0));

  return mergeByMaterial(g);
}
