import * as THREE from 'three';
import { mat, box, vcolBox, extrudeSide, addTrafficWheel, mergeByMaterial } from '../lib.js';

export const budget = 3000;

export function build() {
  const g = new THREE.Group();
  g.name = 'Hatchback';

  // Sculpted modern hatchback silhouette (3.6 x 1.7 x 1.5 m)
  const lower = new THREE.Shape();
  lower.moveTo(-1.78, 0.32);
  lower.lineTo(-1.46, 0.32);
  lower.absarc(-1.12, 0.34, 0.36, Math.PI, 0, true);
  lower.lineTo(0.76, 0.32);
  lower.absarc(1.12, 0.34, 0.36, Math.PI, 0, true);
  lower.lineTo(1.74, 0.32);
  lower.quadraticCurveTo(1.82, 0.48, 1.76, 0.72);
  lower.quadraticCurveTo(1.50, 0.88, 0.82, 0.94);
  lower.lineTo(-1.68, 0.96);
  lower.quadraticCurveTo(-1.80, 0.90, -1.78, 0.32);
  g.add(extrudeSide(lower, 1.70, 0.08, mat.vcol, null, '#e6eaf0', 0.14));

  // Tall rear-reaching hatchback glasshouse
  const cabin = new THREE.Shape();
  cabin.moveTo(0.78, 0.92);
  cabin.quadraticCurveTo(0.32, 1.46, -0.25, 1.48);
  cabin.lineTo(-1.32, 1.46);
  cabin.quadraticCurveTo(-1.64, 1.40, -1.70, 0.94);
  cabin.lineTo(0.78, 0.92);
  g.add(extrudeSide(cabin, 1.52, 0.05, mat.glass, [0.94, 1.48, 0.16]));

  // Roof cap
  g.add(vcolBox(1.28, 0.06, 1.52, '#dfe4ec', 0, 1.49, 0.52));
  // Chassis & bumpers
  g.add(vcolBox(1.24, 0.30, 3.30, '#22262e', 0, 0.48, 0));
  g.add(vcolBox(1.66, 0.18, 0.14, '#252a34', 0, 0.38, -1.78));
  g.add(vcolBox(1.66, 0.18, 0.14, '#252a34', 0, 0.38, 1.78));
  g.add(vcolBox(0.84, 0.16, 0.06, '#1c2028', 0, 0.56, -1.79));

  for (const s of [-1, 1]) {
    g.add(box(0.34, 0.12, 0.06, mat.lamp_head, s * 0.56, 0.68, -1.79));
    g.add(box(0.34, 0.16, 0.06, mat.lamp_tail, s * 0.58, 0.78, 1.79));
    g.add(vcolBox(0.16, 0.10, 0.14, '#cfd6e0', s * 0.88, 1.00, -0.45));
    addTrafficWheel(g, s * 0.78, 0.32, -1.12, 0.32, 0.22);
    addTrafficWheel(g, s * 0.78, 0.32, 1.12, 0.32, 0.22);
  }
  return mergeByMaterial(g);
}
