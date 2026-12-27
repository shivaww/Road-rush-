import * as THREE from 'three';
import { mat, box, vcolMesh, vcolBox, mergeByMaterial } from '../lib.js';

export const budget = 800;

export function build() {
  const g = new THREE.Group();
  g.name = 'StreetLamp';

  // Concrete base plinth + tapered galvanized steel highway pole
  g.add(vcolMesh(new THREE.CylinderGeometry(0.22, 0.28, 0.55, 8), '#7a808a', 0, 0.275, 0, mat.vcol, 0.25));
  g.add(vcolMesh(new THREE.CylinderGeometry(0.08, 0.15, 7.6, 8), '#9aa4b0', 0, 4.1, 0, mat.vcol, 0.2));
  // Curved outreach arm pointing toward road (-X)
  const arm = vcolBox(2.2, 0.11, 0.11, '#8d97a4', -1.05, 7.82, 0);
  arm.rotation.z = -0.10;
  g.add(arm);
  // Modern LED streetlamp housing + glowing warm lens
  g.add(vcolBox(0.76, 0.14, 0.34, '#363d48', -2.10, 7.72, 0));
  g.add(box(0.62, 0.06, 0.26, mat.lamp_head, -2.10, 7.63, 0));

  return mergeByMaterial(g);
}
