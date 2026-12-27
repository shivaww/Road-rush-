import * as THREE from 'three';
import { mat, box, cyl, mergeByMaterial } from '../lib.js';

export const budget = 30000;

/**
 * Original Brand-Free GT Hypercar ("Apex V10 GT") — sculpted aerodynamic bodywork,
 * swan-neck carbon GT wing, full-width glowing LED tail-light bar, panoramic tinted canopy,
 * deep side aero intakes, rear diffuser, and 10-spoke forged wheels.
 * Zero real-world brand badges or trademarks.
 */
function buildLoftedHull(stations, halfProfiles, material, name) {
  const segs = halfProfiles[0].length;
  const positions = [];
  const uvs = [];
  const indices = [];
  const ringLen = segs * 2 - 2;

  for (let i = 0; i < stations.length; i++) {
    const z = stations[i];
    const prof = halfProfiles[i];
    const vCoord = i / (stations.length - 1);
    for (let j = 0; j < segs; j++) {
      positions.push(prof[j][0], prof[j][1], z);
      uvs.push(j / (segs - 1), vCoord);
    }
    for (let j = segs - 2; j >= 1; j--) {
      positions.push(-prof[j][0], prof[j][1], z);
      uvs.push(1.0 - j / (segs - 1), vCoord);
    }
  }

  for (let i = 0; i < stations.length - 1; i++) {
    const r0 = i * ringLen;
    const r1 = (i + 1) * ringLen;
    for (let j = 0; j < ringLen; j++) {
      const jn = (j + 1) % ringLen;
      const a = r0 + j;
      const b = r0 + jn;
      const c = r1 + jn;
      const d = r1 + j;
      indices.push(a, c, d, a, b, c);
    }
  }

  const fCenterIdx = positions.length / 3;
  const fProf = halfProfiles[0];
  positions.push(0, (fProf[0][1] + fProf[segs - 1][1]) * 0.5, stations[0]);
  uvs.push(0.5, 0.0);
  for (let j = 0; j < ringLen; j++) {
    const jn = (j + 1) % ringLen;
    indices.push(fCenterIdx, jn, j);
  }

  const bCenterIdx = positions.length / 3;
  const lastR = (stations.length - 1) * ringLen;
  const bProf = halfProfiles[stations.length - 1];
  positions.push(0, (bProf[0][1] + bProf[segs - 1][1]) * 0.5, stations[stations.length - 1]);
  uvs.push(0.5, 1.0);
  for (let j = 0; j < ringLen; j++) {
    const jn = (j + 1) % ringLen;
    indices.push(bCenterIdx, lastR + j, lastR + jn);
  }

  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3));
  geo.setAttribute('uv', new THREE.Float32BufferAttribute(uvs, 2));
  geo.setIndex(indices);
  geo.computeVertexNormals();
  const mesh = new THREE.Mesh(geo, material);
  mesh.name = name;
  return mesh;
}

function buildDetailedWheel(name, radius, width, x, y, z) {
  const g = new THREE.Group();
  g.name = name;
  g.position.set(x, y, z);
  const side = x >= 0 ? 1 : -1;

  const tmp = new THREE.Group();
  tmp.add(cyl(radius, radius, width, 28, mat.tyre, 0, 0, 0, 0, Math.PI / 2));

  const lip = new THREE.Mesh(new THREE.TorusGeometry(radius * 0.72, 0.028, 10, 28), mat.chrome);
  lip.rotation.y = Math.PI / 2;
  lip.position.x = side * (width * 0.46);
  tmp.add(lip);

  tmp.add(cyl(radius * 0.70, radius * 0.70, width * 0.85, 24, mat.trim, 0, 0, 0, 0, Math.PI / 2));
  tmp.add(cyl(radius * 0.56, radius * 0.56, 0.04, 24, mat.chrome, side * (width * 0.16), 0, 0, 0, Math.PI / 2));

  for (let i = 0; i < 10; i++) {
    const ang = (i / 10) * Math.PI * 2;
    const spoke = box(0.035, radius * 0.68, 0.032, mat.chrome,
      side * (width * 0.41),
      Math.cos(ang) * radius * 0.35,
      Math.sin(ang) * radius * 0.35
    );
    spoke.rotation.x = -ang;
    tmp.add(spoke);
  }

  tmp.add(cyl(0.075, 0.085, 0.06, 16, mat.trim, side * (width * 0.43), 0, 0, 0, Math.PI / 2));

  const merged = mergeByMaterial(tmp);
  for (const ch of [...merged.children]) g.add(ch);
  return g;
}

export function build() {
  const root = new THREE.Group();
  root.name = 'PlayerCar';

  const staticGroup = new THREE.Group();

  // 1. Sculpted aerodynamic monocoque hull (11 smooth stations from nose to tail)
  const stations = [-2.32, -2.05, -1.62, -1.10, -0.50, 0.15, 0.80, 1.38, 1.88, 2.22, 2.34];
  const profiles = [
    [[0, 0.17], [0.58, 0.18], [0.84, 0.24], [0.86, 0.36], [0.64, 0.44], [0.28, 0.46], [0, 0.46]],
    [[0, 0.16], [0.76, 0.17], [0.98, 0.26], [1.01, 0.48], [0.82, 0.60], [0.36, 0.57], [0, 0.56]],
    [[0, 0.16], [0.84, 0.18], [1.04, 0.32], [1.06, 0.68], [0.92, 0.78], [0.46, 0.68], [0, 0.66]],
    [[0, 0.16], [0.82, 0.18], [1.00, 0.30], [1.02, 0.66], [0.86, 0.77], [0.52, 0.76], [0, 0.76]],
    [[0, 0.16], [0.78, 0.18], [0.95, 0.30], [0.97, 0.68], [0.84, 0.80], [0.55, 0.82], [0, 0.82]],
    [[0, 0.16], [0.82, 0.18], [1.02, 0.32], [1.05, 0.74], [0.94, 0.86], [0.60, 0.88], [0, 0.88]],
    [[0, 0.16], [0.88, 0.19], [1.08, 0.36], [1.10, 0.80], [0.98, 0.92], [0.64, 0.90], [0, 0.89]],
    [[0, 0.18], [0.90, 0.20], [1.09, 0.40], [1.10, 0.84], [0.96, 0.94], [0.62, 0.90], [0, 0.88]],
    [[0, 0.20], [0.86, 0.24], [1.02, 0.44], [1.03, 0.82], [0.90, 0.91], [0.54, 0.88], [0, 0.87]],
    [[0, 0.24], [0.78, 0.28], [0.94, 0.48], [0.95, 0.78], [0.82, 0.86], [0.46, 0.85], [0, 0.85]],
    [[0, 0.28], [0.70, 0.32], [0.86, 0.50], [0.88, 0.76], [0.76, 0.84], [0.40, 0.84], [0, 0.84]],
  ];
  staticGroup.add(buildLoftedHull(stations, profiles, mat.paint, 'Hull'));

  // 2. Teardrop panoramic glass canopy
  const cabZ = [-1.05, -0.62, -0.10, 0.45, 0.98, 1.48];
  const cabP = [
    [[0, 0.73], [0.62, 0.74], [0.64, 0.77], [0.40, 0.80], [0, 0.81]],
    [[0, 0.78], [0.72, 0.80], [0.66, 0.96], [0.42, 1.07], [0, 1.09]],
    [[0, 0.82], [0.74, 0.84], [0.66, 1.06], [0.42, 1.18], [0, 1.21]],
    [[0, 0.84], [0.70, 0.86], [0.62, 1.06], [0.38, 1.17], [0, 1.20]],
    [[0, 0.84], [0.62, 0.86], [0.52, 1.00], [0.32, 1.08], [0, 1.10]],
    [[0, 0.84], [0.44, 0.85], [0.36, 0.91], [0.20, 0.94], [0, 0.95]],
  ];
  staticGroup.add(buildLoftedHull(cabZ, cabP, mat.glass, 'Canopy'));

  // 3. Carbon Aero Kit: splitter, side skirts, intakes, roof scoop, rear diffuser, swan-neck GT wing
  staticGroup.add(box(2.06, 0.05, 0.48, mat.trim, 0, 0.145, -2.18));
  staticGroup.add(box(1.42, 0.22, 0.18, mat.trim, 0, 0.29, -2.28));
  staticGroup.add(box(0.14, 0.08, 2.38, mat.trim, -1.03, 0.16, -0.05));
  staticGroup.add(box(0.14, 0.08, 2.38, mat.trim, 1.03, 0.16, -0.05));
  staticGroup.add(box(0.18, 0.36, 0.72, mat.trim, -1.01, 0.56, 0.42));
  staticGroup.add(box(0.18, 0.36, 0.72, mat.trim, 1.01, 0.56, 0.42));
  staticGroup.add(box(0.32, 0.09, 0.64, mat.trim, 0, 1.22, 0.28));
  // Slim recessed rear light bezel & subtle side bumper vents (keeps sculpted painted bumper visible!)
  staticGroup.add(box(1.56, 0.10, 0.06, mat.trim, 0, 0.75, 2.32));
  staticGroup.add(box(0.36, 0.11, 0.06, mat.trim, -0.58, 0.44, 2.31));
  staticGroup.add(box(0.36, 0.11, 0.06, mat.trim, 0.58, 0.44, 2.31));
  // Sleek subtle license plate recess
  staticGroup.add(box(0.34, 0.14, 0.04, mat.chrome, 0, 0.46, 2.33));
  for (let li = 0; li < 4; li++) {
    staticGroup.add(box(0.76, 0.025, 0.12, mat.trim, 0, 0.92 - li * 0.015, 1.28 + li * 0.21));
  }
  // Low tucked carbon rear diffuser
  staticGroup.add(box(1.54, 0.14, 0.26, mat.trim, 0, 0.22, 2.22));
  for (let fi = -2; fi <= 2; fi++) {
    staticGroup.add(box(0.028, 0.14, 0.28, mat.trim, fi * 0.28, 0.22, 2.24));
  }
  // Sleek GT3 Swan-Neck Rear Wing (thin airfoil + contoured endplates)
  staticGroup.add(box(1.88, 0.036, 0.28, mat.trim, 0, 1.16, 2.15));
  staticGroup.add(box(0.03, 0.15, 0.34, mat.trim, -0.94, 1.14, 2.15));
  staticGroup.add(box(0.03, 0.15, 0.34, mat.trim, 0.94, 1.14, 2.15));
  staticGroup.add(box(0.034, 0.30, 0.13, mat.trim, -0.42, 0.99, 2.10));
  staticGroup.add(box(0.034, 0.30, 0.13, mat.trim, 0.42, 0.99, 2.10));
  // Wing mirrors
  staticGroup.add(box(0.20, 0.08, 0.13, mat.paint, -1.04, 0.86, -0.58));
  staticGroup.add(box(0.20, 0.08, 0.13, mat.paint, 1.04, 0.86, -0.58));

  // 4. Recessed Twin Titanium Centre-Exit Exhausts
  for (const ex of [-0.18, 0.18]) {
    staticGroup.add(cyl(0.052, 0.052, 0.18, 16, mat.chrome, ex, 0.25, 2.29, Math.PI / 2, 0));
  }

  // 5. Angular LED Headlights
  staticGroup.add(box(0.42, 0.09, 0.36, mat.lamp_head, -0.74, 0.56, -2.02));
  staticGroup.add(box(0.42, 0.09, 0.36, mat.lamp_head, 0.74, 0.56, -2.02));

  // 6. Razor-Thin Full-Width Glowing LED Tail-Light Bar (GT3 style)
  staticGroup.add(box(1.58, 0.044, 0.065, mat.lamp_tail, 0, 0.75, 2.34));
  staticGroup.add(box(0.28, 0.072, 0.065, mat.lamp_tail, -0.66, 0.74, 2.34));
  staticGroup.add(box(0.28, 0.072, 0.065, mat.lamp_tail, 0.66, 0.74, 2.34));

  const bodyMerged = mergeByMaterial(staticGroup);
  bodyMerged.name = 'Body';
  root.add(bodyMerged);

  // 7. Separate Detailed 10-Spoke Forged Wheels
  root.add(buildDetailedWheel('WheelFL', 0.36, 0.28, -0.96, 0.36, -1.44));
  root.add(buildDetailedWheel('WheelFR', 0.36, 0.28, 0.96, 0.36, -1.44));
  root.add(buildDetailedWheel('WheelRL', 0.38, 0.32, -1.00, 0.38, 1.38));
  root.add(buildDetailedWheel('WheelRR', 0.38, 0.32, 1.00, 0.38, 1.38));

  return root;
}
