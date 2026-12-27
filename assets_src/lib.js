import * as THREE from 'three';
import { mergeGeometries, toCreasedNormals } from 'three/addons/utils/BufferGeometryUtils.js';

// Deterministic seeded PRNG (Mulberry32) — never use Math.random()
export function makeRng(seed) {
  let a = seed >>> 0;
  return () => {
    a |= 0;
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const make = (name, color, metalness, roughness, opts = {}) => {
  const m = new THREE.MeshStandardMaterial({ color, metalness, roughness, ...opts });
  m.name = name;
  return m;
};

export const mat = {
  paint: make('paint', '#d9262b', 0.45, 0.25),
  glass: make('glass', '#182b3a', 0.85, 0.08),
  tyre: make('tyre', '#16181c', 0.05, 0.88),
  trim: make('trim', '#1b1f26', 0.22, 0.58),
  chrome: make('chrome', '#d4dae2', 0.92, 0.16),
  lamp_head: make('lamp_head', '#fff6d6', 0.0, 0.18),
  lamp_tail: make('lamp_tail', '#9e1018', 0.0, 0.28),
  vcol: make('vcol', '#ffffff', 0.12, 0.62, { vertexColors: true }),
  vcol_foliage: make('vcol_foliage', '#ffffff', 0.0, 0.82, { vertexColors: true }),
};

export function box(w, h, d, material, x = 0, y = 0, z = 0) {
  const mesh = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), material);
  mesh.position.set(x, y, z);
  return mesh;
}

export function cyl(rt, rb, h, segs, material, x = 0, y = 0, z = 0, rx = 0, rz = 0) {
  const mesh = new THREE.Mesh(new THREE.CylinderGeometry(rt, rb, h, segs), material);
  mesh.position.set(x, y, z);
  mesh.rotation.set(rx, 0, rz);
  return mesh;
}

// Paint a BufferGeometry with a uniform vertex color (optionally darkened at bottom for AO)
export function paintGeo(geo, hexColor, bottomAO = 0.0, yMin = 0.0, yMax = 1.0) {
  const g = geo.index ? geo.toNonIndexed() : geo.clone();
  const c = new THREE.Color(hexColor);
  const pos = g.attributes.position;
  const cols = new Float32Array(pos.count * 3);
  for (let i = 0; i < pos.count; i++) {
    let k = 1.0;
    if (bottomAO > 0.0 && yMax > yMin) {
      const t = THREE.MathUtils.clamp((pos.getY(i) - yMin) / (yMax - yMin), 0, 1);
      k = 1.0 - bottomAO * (1.0 - t);
    }
    cols[i * 3] = c.r * k;
    cols[i * 3 + 1] = c.g * k;
    cols[i * 3 + 2] = c.b * k;
  }
  g.setAttribute('color', new THREE.BufferAttribute(cols, 3));
  return g;
}

export function vcolMesh(geo, hexColor, x = 0, y = 0, z = 0, material = mat.vcol, bottomAO = 0.0) {
  const g = geo.index ? geo.toNonIndexed() : geo.clone();
  g.computeBoundingBox();
  const bb = g.boundingBox;
  const painted = paintGeo(g, hexColor, bottomAO, bb.min.y, bb.max.y);
  const m = new THREE.Mesh(painted, material);
  m.position.set(x, y, z);
  return m;
}

export function vcolBox(w, h, d, hexColor, x = 0, y = 0, z = 0, material = mat.vcol, bottomAO = 0.0) {
  return vcolMesh(new THREE.BoxGeometry(w, h, d), hexColor, x, y, z, material, bottomAO);
}

// Side profile: shape x = forward (+ is front -> world -Z), shape y = height.
export function extrudeSide(shape, width, bevel, material, taper = null, hexColor = null, bottomAO = 0.0) {
  const depth = Math.max(0.02, width - 2 * bevel);
  let g = new THREE.ExtrudeGeometry(shape, {
    depth,
    bevelThickness: bevel,
    bevelSize: bevel,
    bevelOffset: -bevel,
    bevelSegments: 2,
    curveSegments: 8,
  });
  g.rotateY(Math.PI / 2); // shape +x -> world -Z
  g.translate(-depth / 2, 0, 0);
  if (taper) {
    const [y0, y1, amount] = taper;
    const p = g.attributes.position;
    for (let i = 0; i < p.count; i++) {
      const t = THREE.MathUtils.clamp((p.getY(i) - y0) / (y1 - y0), 0, 1);
      p.setX(i, p.getX(i) * (1 - amount * t));
    }
  }
  g = toCreasedNormals(g, Math.PI / 5);
  if (hexColor) {
    g.computeBoundingBox();
    g = paintGeo(g, hexColor, bottomAO, g.boundingBox.min.y, g.boundingBox.max.y);
  }
  return new THREE.Mesh(g, material);
}

// Build a rounded Lathe wheel (tyre + rim) for traffic vehicles
export function addTrafficWheel(group, x, y, z, radius = 0.34, width = 0.24) {
  const hw = width * 0.5;
  const pts = [
    [radius * 0.62, -hw],
    [radius * 0.90, -hw],
    [radius, -hw * 0.65],
    [radius, hw * 0.65],
    [radius * 0.90, hw],
    [radius * 0.62, hw],
  ].map(p => new THREE.Vector2(...p));
  const tyreGeo = new THREE.LatheGeometry(pts, 14).rotateZ(Math.PI / 2);
  const tyre = new THREE.Mesh(tyreGeo, mat.tyre);
  tyre.position.set(x, y, z);
  group.add(tyre);

  const hubGeo = new THREE.CylinderGeometry(radius * 0.60, radius * 0.60, width * 0.78, 12).rotateZ(Math.PI / 2);
  const hub = new THREE.Mesh(hubGeo, mat.chrome);
  hub.position.set(x, y, z);
  group.add(hub);
}

// Merge meshes by material cleanly (strips mismatched attributes so mergeGeometries never fails)
export function mergeByMaterial(group) {
  group.updateMatrixWorld(true);
  const inverse = group.matrixWorld.clone().invert();
  const buckets = new Map();
  group.traverse(o => {
    if (!o.isMesh) return;
    let g = o.geometry.index ? o.geometry.toNonIndexed() : o.geometry.clone();
    g.applyMatrix4(inverse.clone().multiply(o.matrixWorld));
    if (!g.attributes.normal) g.computeVertexNormals();
    // Keep only position, normal, and (if vertexColors) color
    for (const key of Object.keys(g.attributes)) {
      if (key !== 'position' && key !== 'normal' && !(o.material.vertexColors && key === 'color')) {
        g.deleteAttribute(key);
      }
    }
    if (o.material.vertexColors && !g.attributes.color) {
      const cnt = g.attributes.position.count;
      const arr = new Float32Array(cnt * 3).fill(1.0);
      g.setAttribute('color', new THREE.BufferAttribute(arr, 3));
    }
    if (!buckets.has(o.material)) buckets.set(o.material, []);
    buckets.get(o.material).push(g);
  });
  const out = new THREE.Group();
  out.name = group.name;
  out.position.copy(group.position);
  for (const [material, list] of buckets) {
    const merged = mergeGeometries(list, false);
    if (!merged) throw new Error(`mergeGeometries failed for ${group.name}_${material.name}`);
    const mesh = new THREE.Mesh(merged, material);
    mesh.name = `${group.name}_${material.name}`;
    out.add(mesh);
  }
  return out;
}

// Generate 512x512 realistic highway asphalt albedo & normal map PNGs on canvas
export function generateTextures() {
  const sz = 512;
  const rng = makeRng(202607);

  // 1. Asphalt Albedo (realistic aggregate noise + subtle worn tire tracks)
  const c1 = document.createElement('canvas');
  c1.width = sz; c1.height = sz;
  const ctx1 = c1.getContext('2d');
  const img1 = ctx1.createImageData(sz, sz);
  const hmap = new Float32Array(sz * sz);

  for (let y = 0; y < sz; y++) {
    for (let x = 0; x < sz; x++) {
      const n1 = (rng() - 0.5) * 26;
      const speck = rng() > 0.94 ? 22 : (rng() < 0.05 ? -18 : 0);
      // Subtle longitudinal wear bands
      const wear = Math.sin((x / sz) * Math.PI * 4.0) * 5.0;
      const v = Math.max(36, Math.min(110, 62 + n1 + speck + wear));
      const idx = (y * sz + x) * 4;
      img1.data[idx] = v * 0.98;
      img1.data[idx + 1] = v * 1.0;
      img1.data[idx + 2] = v * 1.05;
      img1.data[idx + 3] = 255;
      hmap[y * sz + x] = v / 255.0;
    }
  }
  ctx1.putImageData(img1, 0, 0);

  // 2. Asphalt Normal map from heightfield (gives real sun micro-glint on highway)
  const c2 = document.createElement('canvas');
  c2.width = sz; c2.height = sz;
  const ctx2 = c2.getContext('2d');
  const img2 = ctx2.createImageData(sz, sz);
  const strength = 2.4;
  for (let y = 0; y < sz; y++) {
    for (let x = 0; x < sz; x++) {
      const xm = (x - 1 + sz) % sz, xp = (x + 1) % sz;
      const ym = (y - 1 + sz) % sz, yp = (y + 1) % sz;
      const dx = (hmap[y * sz + xp] - hmap[y * sz + xm]) * strength;
      const dy = (hmap[yp * sz + x] - hmap[ym * sz + x]) * strength;
      const len = Math.sqrt(dx * dx + dy * dy + 1.0);
      const idx = (y * sz + x) * 4;
      img2.data[idx] = Math.round(((-dx / len) * 0.5 + 0.5) * 255);
      img2.data[idx + 1] = Math.round(((-dy / len) * 0.5 + 0.5) * 255);
      img2.data[idx + 2] = Math.round(((1.0 / len) * 0.5 + 0.5) * 255);
      img2.data[idx + 3] = 255;
    }
  }
  ctx2.putImageData(img2, 0, 0);

  return {
    asphalt_albedo: c1.toDataURL('image/png').split(',')[1],
    asphalt_normal: c2.toDataURL('image/png').split(',')[1],
  };
}
