import * as THREE from 'three';
import { mat, box, vcolBox, extrudeSide, addTrafficWheel, mergeByMaterial } from '../lib.js';

export const budget = 3000;

export function build() {
  const g = new THREE.Group();
  g.name = 'CityBus';

  // Indian City Bus (10.0 x 2.5 x 3.1 m, 6 wheels)
  const hull = new THREE.Shape();
  hull.moveTo(-4.96, 0.46);
  hull.lineTo(4.90, 0.46);
  hull.quadraticCurveTo(5.02, 0.78, 4.98, 2.86);
  hull.quadraticCurveTo(4.92, 3.08, 4.60, 3.10);
  hull.lineTo(-4.72, 3.10);
  hull.quadraticCurveTo(-4.98, 3.06, -4.96, 0.46);
  g.add(extrudeSide(hull, 2.48, 0.09, mat.vcol, [2.2, 3.1, 0.04], '#c92a2e', 0.16));

  // Cream/white mid waist stripe + dark lower skirt
  g.add(vcolBox(2.51, 0.26, 9.88, '#f4efe6', 0, 1.48, 0));
  g.add(vcolBox(2.50, 0.30, 9.88, '#232832', 0, 0.62, 0));
  // Panoramic tinted passenger window band + big front windscreen
  g.add(box(2.50, 0.88, 8.60, mat.glass, 0, 2.22, 0.18));
  g.add(box(2.26, 1.12, 0.10, mat.glass, 0, 2.08, -4.96));
  // Glowing amber LED destination board above windscreen
  g.add(box(1.56, 0.24, 0.08, mat.lamp_head, 0, 2.84, -4.96));
  // Roof AC pod
  g.add(vcolBox(1.54, 0.24, 2.60, '#dce2ea', 0, 3.22, -0.30));
  // Front & rear bumpers + chrome grille
  g.add(vcolBox(2.46, 0.28, 0.18, '#1e232c', 0, 0.64, -5.00));
  g.add(vcolBox(2.46, 0.28, 0.18, '#1e232c', 0, 0.64, 5.00));
  g.add(box(1.40, 0.30, 0.06, mat.chrome, 0, 1.06, -5.00));
  // Two passenger doors on left side
  g.add(vcolBox(0.08, 1.98, 0.96, '#1e2530', -1.25, 1.54, -3.55));
  g.add(vcolBox(0.08, 1.98, 0.96, '#1e2530', -1.25, 1.54, 1.45));

  for (const s of [-1, 1]) {
    g.add(box(0.36, 0.18, 0.08, mat.lamp_head, s * 0.94, 0.98, -5.00));
    g.add(box(0.28, 0.44, 0.08, mat.lamp_tail, s * 1.02, 1.12, 5.00));
    g.add(vcolBox(0.14, 0.36, 0.12, '#1e232c', s * 1.32, 2.18, -4.85));
    addTrafficWheel(g, s * 1.12, 0.46, -3.10, 0.46, 0.30);
    addTrafficWheel(g, s * 1.12, 0.46, 2.25, 0.46, 0.34);
    addTrafficWheel(g, s * 1.12, 0.46, 3.35, 0.46, 0.34);
  }
  return mergeByMaterial(g);
}
