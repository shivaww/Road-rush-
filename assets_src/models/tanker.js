import * as THREE from 'three';
import { mat, box, cyl, vcolBox, vcolMesh, extrudeSide, addTrafficWheel, mergeByMaterial } from '../lib.js';

export const budget = 3000;

export function build() {
  const g = new THREE.Group();
  g.name = 'Tanker';

  // Indian Water Tanker (7.0 x 2.4 x 2.8 m, 6 wheels)
  const cab = new THREE.Shape();
  cab.moveTo(1.22, 0.54);
  cab.lineTo(3.42, 0.54);
  cab.quadraticCurveTo(3.52, 0.82, 3.48, 1.54);
  cab.quadraticCurveTo(3.40, 2.36, 3.04, 2.52);
  cab.lineTo(1.26, 2.52);
  cab.lineTo(1.22, 0.54);
  g.add(extrudeSide(cab, 2.24, 0.08, mat.vcol, null, '#e89b1e', 0.16));

  g.add(box(1.98, 0.64, 0.10, mat.glass, 0, 1.92, -3.42));
  g.add(box(2.26, 0.58, 1.08, mat.glass, 0, 1.90, -2.44));
  g.add(vcolBox(2.34, 0.28, 0.20, '#22262e', 0, 0.64, -3.50));
  g.add(box(1.42, 0.42, 0.08, mat.chrome, 0, 1.20, -3.50));

  // Horizontal steel cylindrical water tank + domed end caps
  const tankGeo = new THREE.CylinderGeometry(1.06, 1.06, 4.30, 18).rotateX(Math.PI / 2);
  g.add(vcolMesh(tankGeo, '#2176ae', 0, 1.84, 1.18, mat.vcol, 0.18));
  const capFront = new THREE.SphereGeometry(1.06, 14, 8, 0, Math.PI * 2, 0, Math.PI * 0.5).rotateX(-Math.PI / 2);
  g.add(vcolMesh(capFront, '#2176ae', 0, 1.84, -0.96, mat.vcol, 0.18));
  const capRear = new THREE.SphereGeometry(1.06, 14, 8, 0, Math.PI * 2, 0, Math.PI * 0.5).rotateX(Math.PI / 2);
  g.add(vcolMesh(capRear, '#2176ae', 0, 1.84, 3.32, mat.vcol, 0.18));

  // Chrome structural bands & top filler hatches
  for (const bz of [-0.3, 1.18, 2.66]) {
    const band = new THREE.CylinderGeometry(1.09, 1.09, 0.12, 18).rotateX(Math.PI / 2);
    const bm = new THREE.Mesh(band, mat.chrome); bm.position.set(0, 1.84, bz); g.add(bm);
  }
  for (const hz of [0.3, 2.0]) {
    g.add(cyl(0.28, 0.30, 0.18, 12, mat.chrome, 0, 2.94, hz));
  }
  // Chassis frame & rear valve bumper
  g.add(vcolBox(1.80, 0.34, 6.40, '#1e222a', 0, 0.72, 0.25));
  g.add(vcolBox(2.26, 0.24, 0.16, '#262b34', 0, 0.78, 3.48));

  for (const s of [-1, 1]) {
    g.add(box(0.36, 0.18, 0.08, mat.lamp_head, s * 0.84, 0.98, -3.50));
    g.add(box(0.34, 0.18, 0.08, mat.lamp_tail, s * 0.86, 0.96, 3.52));
    addTrafficWheel(g, s * 1.04, 0.45, -2.35, 0.45, 0.28);
    addTrafficWheel(g, s * 1.04, 0.45, 1.10, 0.45, 0.32);
    addTrafficWheel(g, s * 1.04, 0.45, 2.25, 0.45, 0.32);
  }
  return mergeByMaterial(g);
}
