import * as THREE from 'three';
import { mat, paintGeo, mergeByMaterial } from '../lib.js';

export const budget = 800;

function makeFrond(len, wid) {
  const segs = 5;
  const positions = [];
  const colors = [];
  const cBase = new THREE.Color('#245418');
  const cTip = new THREE.Color('#4e822b');
  for (let i = 0; i < segs; i++) {
    const t0 = i / segs, t1 = (i + 1) / segs;
    const z0 = t0 * len, z1 = t1 * len;
    const y0 = Math.sin(t0 * Math.PI * 0.72) * 0.65 - t0 * t0 * 1.35;
    const y1 = Math.sin(t1 * Math.PI * 0.72) * 0.65 - t1 * t1 * 1.35;
    const w0 = wid * Math.sin((0.15 + t0 * 0.85) * Math.PI) * 0.5;
    const w1 = wid * Math.sin((0.15 + t1 * 0.85) * Math.PI) * 0.5;
    const c0 = cBase.clone().lerp(cTip, t0);
    const c1 = cBase.clone().lerp(cTip, t1);
    // Two angled side leaflets per segment for realistic V-ribbed palm frond
    const drop0 = w0 * 0.35, drop1 = w1 * 0.35;
    // Left half
    positions.push(0, y0, z0, -w0, y0 - drop0, z0, -w1, y1 - drop1, z1);
    positions.push(0, y0, z0, -w1, y1 - drop1, z1, 0, y1, z1);
    // Right half
    positions.push(0, y0, z0, w1, y1 - drop1, z1, w0, y0 - drop0, z0);
    positions.push(0, y0, z0, 0, y1, z1, w1, y1 - drop1, z1);
    for (let k = 0; k < 12; k++) {
      const c = k % 3 === 2 ? c1 : c0;
      colors.push(c.r, c.g, c.b);
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3));
  g.setAttribute('color', new THREE.Float32BufferAttribute(colors, 3));
  g.computeVertexNormals();
  return g;
}

export function build() {
  const g = new THREE.Group();
  g.name = 'TreePalm';

  // Gracefully curved coconut palm trunk via TubeGeometry
  const curve = new THREE.CatmullRomCurve3([
    new THREE.Vector3(0, 0, 0),
    new THREE.Vector3(0.22, 2.6, 0.08),
    new THREE.Vector3(0.62, 5.4, 0.16),
    new THREE.Vector3(0.92, 8.0, 0.22),
  ]);
  const tubeGeo = new THREE.TubeGeometry(curve, 10, 0.21, 7, false);
  // Taper trunk radius slightly toward top
  const p = tubeGeo.attributes.position;
  for (let i = 0; i < p.count; i++) {
    const y = p.getY(i);
    const t = THREE.MathUtils.clamp(y / 8.0, 0, 1);
    const center = curve.getPoint(t);
    const scale = 1.15 - t * 0.45;
    p.setXYZ(i, center.x + (p.getX(i) - center.x) * scale, y, center.z + (p.getZ(i) - center.z) * scale);
  }
  tubeGeo.computeVertexNormals();
  const trunk = new THREE.Mesh(paintGeo(tubeGeo, '#725438', 0.35, 0, 8.0), mat.vcol_foliage);
  g.add(trunk);

  const top = new THREE.Vector3(0.92, 8.0, 0.22);
  // 8 drooping curved fronds
  for (let i = 0; i < 8; i++) {
    const f = new THREE.Mesh(makeFrond(3.2, 0.92), mat.vcol_foliage);
    f.position.copy(top);
    f.rotation.y = (i * Math.PI * 2) / 8 + (i % 2) * 0.12;
    f.rotation.x = i % 2 === 0 ? -0.18 : 0.06;
    g.add(f);
  }
  // 3 brown coconuts tucked under crown
  for (let i = 0; i < 3; i++) {
    const a = (i * Math.PI * 2) / 3;
    const nut = new THREE.Mesh(paintGeo(new THREE.IcosahedronGeometry(0.18, 0), '#4a2e16'), mat.vcol_foliage);
    nut.position.set(top.x + Math.cos(a) * 0.24, top.y - 0.22, top.z + Math.sin(a) * 0.24);
    g.add(nut);
  }
  return mergeByMaterial(g);
}
