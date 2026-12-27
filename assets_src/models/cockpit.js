import * as THREE from 'three';
import { mat, box, cyl, vcolBox, vcolMesh, mergeByMaterial } from '../lib.js';

export const budget = 6000;

export function build() {
  const root = new THREE.Group();
  root.name = 'Cockpit';

  // --- Static cabin shell (merged by material) ---
  const cabin = new THREE.Group();
  cabin.name = 'CabinShell';

  // 1. Dashboard (1.70 x 0.22 x 0.40, dark Alcantara/carbon with soft rounded top edge)
  cabin.add(box(1.70, 0.20, 0.38, mat.trim, 0, 0.80, -0.56));
  const dashTop = new THREE.Mesh(
    new THREE.CylinderGeometry(0.05, 0.05, 1.70, 12).rotateZ(Math.PI / 2),
    mat.trim
  );
  dashTop.position.set(0, 0.90, -0.39);
  cabin.add(dashTop);
  // Subtle red Ferrari stitching accent strip across dashboard
  cabin.add(vcolBox(1.64, 0.012, 0.014, '#c8141c', 0, 0.885, -0.365));

  // 2. Instrument hood (0.36 x 0.08 x 0.12 at right-hand driver side x=0.38, y=0.96, z=-0.55)
  cabin.add(box(0.38, 0.09, 0.14, mat.trim, 0.38, 0.96, -0.54));
  // Dual Ferrari dials: iconic yellow central tach + dark speedo
  const dialLeft = vcolMesh(
    new THREE.CylinderGeometry(0.068, 0.068, 0.015, 16).rotateX(Math.PI / 2),
    '#f2c200',
    0.31, 0.94, -0.47
  );
  const dialRight = vcolMesh(
    new THREE.CylinderGeometry(0.068, 0.068, 0.015, 16).rotateX(Math.PI / 2),
    '#161b22',
    0.45, 0.94, -0.47
  );
  cabin.add(dialLeft, dialRight);
  // Chrome dial bezels
  cabin.add(
    new THREE.Mesh(new THREE.TorusGeometry(0.069, 0.006, 8, 18), mat.chrome).translateX(0.31).translateY(0.94).translateZ(-0.462),
    new THREE.Mesh(new THREE.TorusGeometry(0.069, 0.006, 8, 18), mat.chrome).translateX(0.45).translateY(0.94).translateZ(-0.462)
  );

  // 3. Centre infotainment / telemetry screen (0.24 x 0.14 at 0.00, 0.90, -0.34)
  cabin.add(box(0.26, 0.16, 0.03, mat.trim, 0.0, 0.89, -0.355));
  cabin.add(vcolBox(0.23, 0.13, 0.012, '#102438', 0.0, 0.89, -0.338));
  // Tiny red/amber telemetry bars on screen
  cabin.add(vcolBox(0.16, 0.016, 0.014, '#ffc300', 0.0, 0.92, -0.335));
  cabin.add(vcolBox(0.11, 0.014, 0.014, '#38bdf8', -0.025, 0.885, -0.335));

  // 4. Slanted Windscreen A-Pillars (0.07 thick at +-0.80, y 0.93 to 1.40)
  for (const side of [-1, 1]) {
    const pillar = box(0.07, 0.62, 0.075, mat.trim, side * 0.79, 1.18, -0.26);
    pillar.rotation.x = 0.68;
    pillar.rotation.z = side * 0.10;
    cabin.add(pillar);
    // Door tops (0.12 x 0.10 x 1.0 at +-0.90, 0.95, 0.00)
    cabin.add(box(0.12, 0.10, 1.05, mat.trim, side * 0.88, 0.93, 0.02));
    cabin.add(box(0.04, 0.04, 0.95, mat.paint, side * 0.94, 0.95, 0.02));
  }

  // 5. Roof edge (1.60 x 0.08 x 0.10 at 0, 1.44, -0.05)
  cabin.add(box(1.62, 0.08, 0.12, mat.trim, 0, 1.44, -0.05));

  // 6. Rear-view mirror (0.20 x 0.07 x 0.03 at 0.00, 1.33, -0.20)
  cabin.add(box(0.025, 0.11, 0.025, mat.trim, 0.0, 1.385, -0.20));
  cabin.add(box(0.21, 0.075, 0.03, mat.trim, 0.0, 1.33, -0.20));
  cabin.add(box(0.19, 0.058, 0.012, mat.glass, 0.0, 1.33, -0.184));

  // 7. Curved painted Ferrari bonnet visible above the dashboard (0, 0.86, -1.40)
  const bonnet = box(1.66, 0.08, 1.45, mat.paint, 0.0, 0.84, -1.42);
  bonnet.rotation.x = 0.085;
  cabin.add(bonnet);
  // Sculpted front fender humps visible on left & right of bonnet (signature Ferrari view!)
  for (const side of [-1, 1]) {
    const hump = new THREE.Mesh(
      new THREE.CylinderGeometry(0.14, 0.18, 1.35, 12).rotateX(Math.PI / 2),
      mat.paint
    );
    hump.scale.set(1.3, 0.55, 1.0);
    hump.position.set(side * 0.72, 0.87, -1.38);
    hump.rotation.x = 0.06;
    cabin.add(hump);
  }
  // Steering column stalk behind wheel
  const col = cyl(0.042, 0.048, 0.24, 10, mat.trim, 0.38, 0.88, -0.42, Math.PI / 2 - 0.34, 0);
  cabin.add(col);

  root.add(mergeByMaterial(cabin));

  // --- Animated SteeringWheel node (right-hand drive x=0.38, y=0.90, z=-0.30, tilted 20 deg) ---
  const wheelPivot = new THREE.Group();
  wheelPivot.name = 'SteeringWheel';
  wheelPivot.position.set(0.38, 0.90, -0.30);
  wheelPivot.rotation.x = -THREE.MathUtils.degToRad(20);

  const wheelGeo = new THREE.Group();
  wheelGeo.name = 'WheelGeo';
  // Ring radius 0.18, tube 0.022
  wheelGeo.add(new THREE.Mesh(new THREE.TorusGeometry(0.18, 0.022, 12, 28), mat.trim));
  // Ferrari red 12 o'clock center marker ring
  wheelGeo.add(vcolBox(0.024, 0.046, 0.048, '#e5383b', 0, 0.18, 0));
  // 3 sculpted spokes + central airbag hub with yellow Ferrari badge
  wheelGeo.add(box(0.32, 0.034, 0.022, mat.chrome, 0, -0.01, -0.005));
  wheelGeo.add(box(0.042, 0.16, 0.022, mat.chrome, 0, -0.09, -0.005));
  wheelGeo.add(cyl(0.062, 0.066, 0.04, 16, mat.trim, 0, 0, 0.005, Math.PI / 2, 0));
  wheelGeo.add(vcolBox(0.032, 0.040, 0.012, '#f2c200', 0, 0, 0.026));
  // Red Engine Start button & Manettino dial on wheel spokes
  wheelGeo.add(vcolBox(0.018, 0.018, 0.012, '#e5383b', -0.085, -0.01, 0.012));
  wheelGeo.add(vcolBox(0.018, 0.018, 0.012, '#f2c200', 0.085, -0.01, 0.012));

  // Gloved racing hands & forearms at 10 and 2 o'clock (children of SteeringWheel)
  for (const side of [-1, 1]) {
    const a = side < 0 ? THREE.MathUtils.degToRad(148) : THREE.MathUtils.degToRad(32);
    const hx = Math.cos(a) * 0.18;
    const hy = Math.sin(a) * 0.18;
    // Gloved grip wrapping wheel rim
    wheelGeo.add(vcolMesh(new THREE.BoxGeometry(0.055, 0.075, 0.065), '#1c2028', hx, hy, 0.015));
    // Red racing stripe across knuckle
    wheelGeo.add(vcolBox(0.048, 0.016, 0.068, '#c8141c', hx, hy + 0.01, 0.018));
    // Forearm sleeve angling back toward driver
    const arm = vcolMesh(new THREE.CylinderGeometry(0.036, 0.044, 0.34, 10).rotateX(Math.PI / 2), '#262b34', hx + side * 0.07, hy - 0.11, 0.17);
    arm.rotation.y = -side * 0.34;
    arm.rotation.x = 0.42;
    wheelGeo.add(arm);
  }
  wheelPivot.add(mergeByMaterial(wheelGeo));
  root.add(wheelPivot);

  // --- Animated NeedleSpeed node (pivots at right dial center: 0.45, 0.94, -0.458) ---
  const needlePivot = new THREE.Group();
  needlePivot.name = 'NeedleSpeed';
  needlePivot.position.set(0.45, 0.94, -0.458);
  const needleMesh = vcolBox(0.008, 0.055, 0.006, '#ff3b30', 0, 0.022, 0);
  needleMesh.name = 'NeedleGeo';
  needlePivot.add(needleMesh);
  root.add(needlePivot);

  return root;
}
