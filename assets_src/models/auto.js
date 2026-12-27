import * as THREE from 'three';
import { mat, box, cyl, vcolBox, vcolMesh, extrudeSide, addTrafficWheel, mergeByMaterial } from '../lib.js';

export const budget = 3000;

export function build() {
  const g = new THREE.Group();
  g.name = 'AutoRickshaw';

  // Iconic Indian 3-wheeler Auto Rickshaw (2.7 x 1.4 x 1.8 m)
  // Green lower body tub + classic bright yellow waist band
  const lower = new THREE.Shape();
  lower.moveTo(-1.32, 0.34);
  lower.lineTo(1.06, 0.34);
  lower.quadraticCurveTo(1.36, 0.42, 1.34, 0.78);  // rounded nose cowl
  lower.quadraticCurveTo(1.26, 1.02, 0.84, 1.06);
  lower.lineTo(0.40, 1.06);
  lower.lineTo(0.35, 0.54);                         // open passenger entry cutout
  lower.lineTo(-0.76, 0.54);
  lower.lineTo(-0.84, 1.08);                        // rear passenger back wall
  lower.lineTo(-1.32, 1.04);
  lower.lineTo(-1.32, 0.34);
  g.add(extrudeSide(lower, 1.38, 0.06, mat.vcol, null, '#1e8a4a', 0.16));

  // Yellow classic belt stripe & nose apron
  g.add(vcolBox(1.40, 0.24, 1.10, '#ffc300', 0, 0.88, -0.78));
  g.add(vcolBox(1.40, 0.24, 0.58, '#ffc300', 0, 0.88, 1.04));

  // Curved canvas canopy roof (dark green/black top)
  const roof = new THREE.Shape();
  roof.moveTo(0.72, 1.56);
  roof.quadraticCurveTo(0.10, 1.84, -1.16, 1.78);
  roof.quadraticCurveTo(-1.34, 1.72, -1.32, 1.02);
  roof.lineTo(-1.18, 1.02);
  roof.lineTo(-1.18, 1.62);
  roof.quadraticCurveTo(0.05, 1.68, 0.66, 1.46);
  roof.lineTo(0.72, 1.56);
  g.add(extrudeSide(roof, 1.36, 0.04, mat.vcol, [1.50, 1.82, 0.10], '#1b2028'));

  // Slanted front windscreen glass + frame pillars
  const ws = box(1.12, 0.54, 0.06, mat.glass, 0, 1.30, -0.80);
  ws.rotation.x = 0.24;
  g.add(ws);
  for (const s of [-1, 1]) {
    const pFront = vcolBox(0.06, 0.62, 0.06, '#ffc300', s * 0.60, 1.30, -0.80);
    pFront.rotation.x = 0.24;
    g.add(pFront);
    g.add(vcolBox(0.06, 0.72, 0.06, '#232830', s * 0.62, 1.32, 0.22));
    // Rear tail lamps & rear bumper
    g.add(box(0.22, 0.12, 0.06, mat.lamp_tail, s * 0.46, 0.66, 1.34));
    // 2 rear wheels
    addTrafficWheel(g, s * 0.60, 0.26, 0.86, 0.26, 0.18);
  }
  // Single center front wheel + mudguard + iconic round headlight
  addTrafficWheel(g, 0.0, 0.26, -1.04, 0.26, 0.18);
  g.add(vcolMesh(new THREE.CylinderGeometry(0.32, 0.32, 0.24, 10, 1, false, 0, Math.PI).rotateZ(Math.PI / 2), '#ffc300', 0, 0.28, -1.04));
  g.add(cyl(0.13, 0.13, 0.08, 12, mat.lamp_head, 0, 0.76, -1.36, Math.PI / 2, 0));
  // Interior passenger bench
  g.add(vcolBox(1.18, 0.28, 0.56, '#3a2a22', 0, 0.64, 0.62));
  g.add(vcolBox(1.34, 0.10, 0.10, '#232830', 0, 0.38, 1.34));

  return mergeByMaterial(g);
}
