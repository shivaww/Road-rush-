import * as THREE from 'three';
import { mat, box, vcolBox, mergeByMaterial } from '../lib.js';

export const budget = 1500;

export function build() {
  const g = new THREE.Group();
  g.name = 'PetrolStation';

  // Concrete forecourt pad
  g.add(vcolBox(19.0, 0.22, 11.2, '#b8bec6', 0, 0.11, 0));
  // Red/white cantilevered canopy + warm glowing fascia strip
  g.add(vcolBox(18.2, 1.05, 10.2, '#d9383a', 0, 4.95, 0));
  g.add(vcolBox(18.4, 0.34, 10.4, '#f4f6f8', 0, 4.35, 0));
  g.add(box(18.5, 0.16, 10.5, mat.lamp_head, 0, 5.42, 0));

  // 4 structural steel columns
  for (const px of [-6.5, 6.5]) {
    for (const pz of [-3.2, 3.2]) {
      g.add(vcolBox(0.62, 4.5, 0.62, '#e4e8ee', px, 2.25, pz, mat.vcol, 0.2));
      g.add(vcolBox(0.95, 0.45, 0.95, '#d9383a', px, 0.35, pz));
    }
  }
  // 2 fuel dispenser islands with illuminated digital screens
  for (const px of [-3.0, 3.0]) {
    g.add(vcolBox(1.5, 0.26, 2.8, '#cfd4dc', px, 0.24, 0));
    g.add(vcolBox(0.96, 1.72, 0.66, '#235796', px, 1.15, 0));
    g.add(box(0.68, 0.38, 0.70, mat.lamp_head, px, 1.54, 0));
  }
  // Tall highway price totem
  g.add(vcolBox(2.1, 5.4, 0.38, '#183654', 8.8, 2.7, 4.5));
  g.add(box(1.7, 0.50, 0.42, mat.lamp_head, 8.8, 4.5, 4.52));

  return mergeByMaterial(g);
}
