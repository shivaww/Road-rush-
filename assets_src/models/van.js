import * as THREE from 'three';
import { mat, box, vcolBox, extrudeSide, addTrafficWheel, mergeByMaterial } from '../lib.js';

export const budget = 3000;

export function build() {
  const g = new THREE.Group();
  g.name = 'Van';

  // Tall rounded Indian passenger/cargo van (4.6 x 1.9 x 2.1 m)
  const body = new THREE.Shape();
  body.moveTo(-2.28, 0.36);
  body.lineTo(-1.82, 0.36);
  body.absarc(-1.42, 0.38, 0.42, Math.PI, 0, true);
  body.lineTo(1.06, 0.36);
  body.absarc(1.46, 0.38, 0.42, Math.PI, 0, true);
  body.lineTo(2.22, 0.36);
  body.quadraticCurveTo(2.32, 0.56, 2.26, 1.06);
  body.quadraticCurveTo(2.14, 1.94, 1.78, 2.08);
  body.lineTo(-2.14, 2.08);
  body.quadraticCurveTo(-2.30, 2.02, -2.28, 0.36);
  g.add(extrudeSide(body, 1.88, 0.08, mat.vcol, [1.2, 2.1, 0.08], '#e8eef5', 0.14));

  // Recessed panoramic window band
  g.add(box(1.76, 0.56, 3.62, mat.glass, 0, 1.56, -0.10));
  g.add(box(1.62, 0.62, 0.14, mat.glass, 0, 1.58, -2.14));
  // Chassis, bumpers, sliding door track stripe
  g.add(vcolBox(1.42, 0.32, 4.20, '#22262e', 0, 0.50, 0));
  g.add(vcolBox(1.86, 0.22, 0.16, '#272c36', 0, 0.42, -2.28));
  g.add(vcolBox(1.86, 0.22, 0.16, '#272c36', 0, 0.42, 2.28));
  g.add(vcolBox(1.91, 0.09, 3.80, '#3a7cc4', 0, 1.12, 0.10));
  g.add(vcolBox(1.00, 0.22, 0.06, '#1e232c', 0, 0.72, -2.29));

  for (const s of [-1, 1]) {
    g.add(box(0.38, 0.16, 0.06, mat.lamp_head, s * 0.68, 0.78, -2.29));
    g.add(box(0.24, 0.36, 0.06, mat.lamp_tail, s * 0.76, 0.92, 2.29));
    g.add(vcolBox(0.14, 0.22, 0.12, '#22262e', s * 0.98, 1.38, -1.60));
    addTrafficWheel(g, s * 0.86, 0.36, -1.46, 0.36, 0.24);
    addTrafficWheel(g, s * 0.86, 0.36, 1.42, 0.36, 0.24);
  }
  return mergeByMaterial(g);
}
