import * as THREE from 'three';
import { mat, vcolMesh, vcolBox, mergeByMaterial } from '../lib.js';

export const budget = 500;

export function build() {
  const root = new THREE.Group();
  root.name = 'Person';

  // Body + legs + head merged as Body
  const body = new THREE.Group();
  body.name = 'Body';
  // Legs (dark trousers)
  body.add(vcolMesh(new THREE.CylinderGeometry(0.09, 0.075, 0.72, 7), '#2a3342', -0.11, 0.36, 0, mat.vcol, 0.2));
  body.add(vcolMesh(new THREE.CylinderGeometry(0.09, 0.075, 0.72, 7), '#2a3342', 0.11, 0.36, 0, mat.vcol, 0.2));
  // Torso (vibrant shirt)
  body.add(vcolMesh(new THREE.CapsuleGeometry(0.20, 0.38, 3, 7), '#e67e22', 0, 1.02, 0, mat.vcol, 0.18));
  // Head + hair cap
  body.add(vcolMesh(new THREE.SphereGeometry(0.17, 7, 6), '#d9a173', 0, 1.56, 0));
  body.add(vcolMesh(new THREE.SphereGeometry(0.176, 7, 5, 0, Math.PI * 2, 0, Math.PI * 0.52), '#1e1a18', 0, 1.58, 0));
  root.add(mergeByMaterial(body));

  // Separate ArmL and ArmR pivoted at shoulders for cheering animation
  for (const [name, side] of [['ArmL', -1], ['ArmR', 1]]) {
    const arm = new THREE.Group();
    arm.name = name;
    arm.position.set(side * 0.26, 1.24, 0);
    const sleeve = vcolBox(0.11, 0.44, 0.11, '#e67e22', 0, -0.18, 0);
    const hand = vcolMesh(new THREE.SphereGeometry(0.06, 6, 6), '#d9a173', 0, -0.42, 0);
    arm.add(sleeve, hand);
    root.add(mergeByMaterial(arm));
  }

  return root;
}
