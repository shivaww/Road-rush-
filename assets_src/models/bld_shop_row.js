import * as THREE from 'three';
import { mat, box, vcolBox, mergeByMaterial } from '../lib.js';

export const budget = 1500;

export function build() {
  const g = new THREE.Group();
  g.name = 'ShopRow';

  // Warm sun-baked cream concrete Indian shop block (12 x 8 x 4.2 m) with darker ground AO band
  g.add(vcolBox(12.2, 4.2, 8.2, '#ddd2be', 0, 2.1, 0, mat.vcol, 0.26));
  // Darker foundation plinth & roof parapet
  g.add(vcolBox(12.4, 0.45, 8.4, '#9e9788', 0, 0.225, 0));
  g.add(vcolBox(12.5, 0.42, 8.5, '#c8beaa', 0, 4.35, 0));

  // 3 recessed shop shutters with realistic weathered slate-teal paint & steps
  for (const sx of [-3.8, 0.0, 3.8]) {
    g.add(vcolBox(3.1, 2.45, 0.16, '#2c5678', sx, 1.32, 4.10, mat.vcol, 0.22));
    g.add(vcolBox(3.3, 0.16, 0.26, '#20252e', sx, 2.58, 4.12));
    g.add(vcolBox(3.4, 0.18, 0.65, '#969084', sx, 0.09, 4.40));
  }

  // Striped corrugated terracotta-crimson/off-white slanted awning
  for (let i = 0; i < 7; i++) {
    const ax = -4.8 + i * 1.6;
    const slat = vcolBox(1.56, 0.10, 1.75, i % 2 === 0 ? '#b2362c' : '#e2ddd3', ax, 2.94, 4.82);
    slat.rotation.x = 0.30;
    g.add(slat);
  }

  // Illuminated signboard housing + glowing accent strip
  g.add(vcolBox(10.8, 1.05, 0.24, '#162c44', 0, 3.74, 4.18));
  g.add(box(11.0, 0.10, 0.28, mat.lamp_head, 0, 4.28, 4.20));

  return mergeByMaterial(g);
}
