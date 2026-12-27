import * as THREE from 'three';
import { mat, box, vcolBox, extrudeSide, addTrafficWheel, mergeByMaterial } from '../lib.js';

export const budget = 3000;

export function build() {
  const g = new THREE.Group();
  g.name = 'Sedan';

  // Sleek 3-box sedan profile (4.4 x 1.8 x 1.45 m)
  const lower = new THREE.Shape();
  lower.moveTo(-2.18, 0.32);
  lower.lineTo(-1.74, 0.32);
  lower.absarc(-1.38, 0.34, 0.38, Math.PI, 0, true);
  lower.lineTo(1.00, 0.32);
  lower.absarc(1.38, 0.34, 0.38, Math.PI, 0, true);
  lower.lineTo(2.12, 0.32);
  lower.quadraticCurveTo(2.22, 0.46, 2.16, 0.70);
  lower.quadraticCurveTo(1.86, 0.88, 0.96, 0.92);
  lower.lineTo(-1.42, 0.94);
  lower.quadraticCurveTo(-2.14, 0.94, -2.18, 0.74);
  lower.lineTo(-2.18, 0.32);
  g.add(extrudeSide(lower, 1.80, 0.08, mat.vcol, null, '#d8dee8', 0.14));

  const cabin = new THREE.Shape();
  cabin.moveTo(0.88, 0.90);
  cabin.quadraticCurveTo(0.38, 1.42, -0.18, 1.44);
  cabin.lineTo(-0.78, 1.43);
  cabin.quadraticCurveTo(-1.18, 1.32, -1.48, 0.92);
  cabin.lineTo(0.88, 0.90);
  g.add(extrudeSide(cabin, 1.58, 0.05, mat.glass, [0.92, 1.44, 0.20]));

  g.add(vcolBox(1.24, 0.06, 1.18, '#cfd6e0', 0, 1.45, 0.32));
  g.add(vcolBox(1.32, 0.30, 4.00, '#22262e', 0, 0.48, 0));
  g.add(vcolBox(1.74, 0.16, 0.14, '#252a34', 0, 0.38, -2.18));
  g.add(vcolBox(1.74, 0.16, 0.14, '#252a34', 0, 0.38, 2.18));
  g.add(box(0.88, 0.16, 0.06, mat.chrome, 0, 0.58, -2.19));

  for (const s of [-1, 1]) {
    g.add(box(0.38, 0.12, 0.06, mat.lamp_head, s * 0.62, 0.68, -2.19));
    g.add(box(0.42, 0.13, 0.06, mat.lamp_tail, s * 0.60, 0.76, 2.19));
    g.add(vcolBox(0.16, 0.10, 0.15, '#cfd6e0', s * 0.93, 1.00, -0.42));
    addTrafficWheel(g, s * 0.82, 0.33, -1.38, 0.33, 0.22);
    addTrafficWheel(g, s * 0.82, 0.33, 1.38, 0.33, 0.22);
  }
  return mergeByMaterial(g);
}
