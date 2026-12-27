import * as THREE from 'three';
import { mat, box, vcolBox, extrudeSide, addTrafficWheel, mergeByMaterial } from '../lib.js';

export const budget = 3000;

export function build() {
  const g = new THREE.Group();
  g.name = 'Lorry';

  // Iconic colorful Indian Highway Truck / Lorry (7.5 x 2.4 x 3.0 m, 6 wheels)
  // Painted forward cab (orange with decorative crown & visor)
  const cab = new THREE.Shape();
  cab.moveTo(1.30, 0.56);
  cab.lineTo(3.68, 0.56);
  cab.quadraticCurveTo(3.78, 0.85, 3.74, 1.56);
  cab.quadraticCurveTo(3.66, 2.48, 3.30, 2.66);
  cab.lineTo(1.34, 2.66);
  cab.lineTo(1.30, 0.56);
  g.add(extrudeSide(cab, 2.28, 0.08, mat.vcol, null, '#eb6b26', 0.16));

  // Decorative Indian truck forehead crown + sun visor
  g.add(vcolBox(2.14, 0.34, 0.86, '#ffc300', 0, 2.82, -2.70));
  g.add(vcolBox(2.36, 0.12, 0.34, '#1b8a4e', 0, 2.52, -3.66));
  // Windscreen + side cab windows
  g.add(box(2.04, 0.68, 0.10, mat.glass, 0, 2.02, -3.68));
  g.add(box(2.30, 0.64, 1.15, mat.glass, 0, 2.00, -2.62));
  // Heavy steel front bumper + chrome grille
  g.add(vcolBox(2.38, 0.30, 0.22, '#22262e', 0, 0.66, -3.76));
  g.add(box(1.50, 0.44, 0.08, mat.chrome, 0, 1.24, -3.76));

  // Tall wooden/painted cargo bed (deep highway blue with colorful Indian trim stripes)
  g.add(vcolBox(2.38, 1.98, 4.92, '#1f5ea8', 0, 1.88, 1.22, mat.vcol, 0.14));
  // Tarpaulin curved arch cover on top
  g.add(vcolBox(2.26, 0.24, 4.78, '#2b6cb8', 0, 2.94, 1.22));
  // Decorative side stripes (saffron/yellow & green)
  g.add(vcolBox(2.42, 0.18, 4.94, '#ffc300', 0, 1.38, 1.22));
  g.add(vcolBox(2.42, 0.14, 4.94, '#249950', 0, 1.18, 1.22));
  // Vertical cargo bed wooden stakes
  for (const rz of [-0.9, 0.1, 1.1, 2.1, 3.1]) {
    g.add(vcolBox(2.44, 1.96, 0.10, '#143c6e', 0, 1.88, rz));
  }
  // Chassis rails & rear underrun bumper with red-white hazard stripes
  g.add(vcolBox(1.80, 0.34, 6.80, '#1e222a', 0, 0.72, 0.20));
  g.add(vcolBox(2.34, 0.24, 0.14, '#e5383b', 0, 0.78, 3.70));
  g.add(vcolBox(1.50, 0.24, 0.16, '#f5f5f5', 0, 0.78, 3.71));
  g.add(vcolBox(1.40, 0.32, 0.06, '#ffc300', 0, 1.38, 3.70)); // Rear signboard band

  for (const s of [-1, 1]) {
    g.add(box(0.36, 0.18, 0.08, mat.lamp_head, s * 0.88, 1.02, -3.76));
    g.add(box(0.36, 0.20, 0.08, mat.lamp_tail, s * 0.90, 1.06, 3.70));
    g.add(vcolBox(0.14, 0.36, 0.10, '#22262e', s * 1.24, 1.94, -3.40));
    // 6 heavy truck wheels (front + dual rear tandem axle)
    addTrafficWheel(g, s * 1.06, 0.46, -2.55, 0.46, 0.30);
    addTrafficWheel(g, s * 1.06, 0.46, 1.15, 0.46, 0.34);
    addTrafficWheel(g, s * 1.06, 0.46, 2.35, 0.46, 0.34);
  }
  return mergeByMaterial(g);
}
