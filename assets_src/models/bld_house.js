import * as THREE from 'three';
import { mat, box, vcolBox, vcolMesh, mergeByMaterial } from '../lib.js';

export const budget = 1500;

export function build() {
  const g = new THREE.Group();
  g.name = 'House';

  // 2-story Indian concrete house (8 x 8 x 7.2 m) with darker base AO
  g.add(vcolBox(8.2, 7.2, 8.2, '#f2d3b1', 0, 3.6, 0, mat.vcol, 0.24));
  g.add(vcolBox(8.4, 0.48, 8.4, '#b8a99a', 0, 0.24, 0));
  // Roof slab + parapet walls
  g.add(vcolBox(8.6, 0.32, 8.6, '#e6dcd0', 0, 7.36, 0));
  g.add(vcolBox(8.5, 0.72, 0.24, '#e8c49e', 0, 7.82, 4.18));
  g.add(vcolBox(8.5, 0.72, 0.24, '#e8c49e', 0, 7.82, -4.18));
  g.add(vcolBox(0.24, 0.72, 8.1, '#e8c49e', -4.18, 7.82, 0));
  g.add(vcolBox(0.24, 0.72, 8.1, '#e8c49e', 4.18, 7.82, 0));

  // Front & side recessed glass windows with concrete sunshades (chajjas)
  for (const wy of [2.1, 5.2]) {
    for (const wx of [-2.2, 2.2]) {
      g.add(box(1.5, 1.35, 0.14, mat.glass, wx, wy, 4.08));
      g.add(vcolBox(1.75, 0.14, 0.55, '#e2dad0', wx, wy + 0.74, 4.28));
    }
    for (const side of [-1, 1]) {
      g.add(box(0.14, 1.35, 1.8, mat.glass, side * 4.08, wy, 0.0));
      g.add(vcolBox(0.55, 0.14, 2.0, '#e2dad0', side * 4.28, wy + 0.74, 0.0));
    }
  }
  // Upper balcony slab + dark steel railing
  g.add(vcolBox(4.8, 0.24, 1.45, '#e6e0d6', 0, 3.55, 4.72));
  g.add(vcolBox(4.8, 0.80, 0.12, '#2a303c', 0, 4.06, 5.36));
  // AC outdoor unit + iconic black overhead rooftop water tank
  g.add(vcolBox(0.95, 0.65, 0.48, '#e6eaef', -2.5, 5.1, 4.30));
  g.add(vcolMesh(new THREE.CylinderGeometry(0.68, 0.68, 1.30, 12), '#1c2026', 2.0, 8.15, -1.6, mat.vcol, 0.2));

  return mergeByMaterial(g);
}
