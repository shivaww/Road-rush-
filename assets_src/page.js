import * as THREE from 'three';
import { GLTFExporter } from 'three/addons/exporters/GLTFExporter.js';
import { models } from './models/index.js';
import { generateTextures } from './lib.js';

const renderer = new THREE.WebGLRenderer({ canvas: document.getElementById('c'), antialias: true });
renderer.setSize(900, 600);
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.05;
const camera = new THREE.PerspectiveCamera(35, 1.5, 0.1, 500);

function toBase64(buffer) {
  const bytes = new Uint8Array(buffer);
  let text = '';
  for (let i = 0; i < bytes.length; i += 0x8000) {
    text += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
  }
  return btoa(text);
}

window.modelNames = Object.keys(models);
window.buildTextures = () => generateTextures();

window.build = async name => {
  const model = models[name].build();
  const scene = new THREE.Scene();
  scene.background = new THREE.Color('#c8e4fa');
  scene.add(new THREE.HemisphereLight('#ffffff', '#7a6d5a', 1.4));
  const sun = new THREE.DirectionalLight('#fff2d9', 2.4);
  sun.position.set(-5, 9, -6);
  scene.add(sun);
  const rim = new THREE.DirectionalLight('#9ecbff', 0.8);
  rim.position.set(6, 4, 5);
  scene.add(rim, model);

  // Ground disc for visual preview only (not exported)
  const ground = new THREE.Mesh(
    new THREE.CircleGeometry(25, 32).rotateX(-Math.PI / 2),
    new THREE.MeshStandardMaterial({ color: '#8f969e', roughness: 0.9 })
  );
  ground.position.y = -0.005;
  scene.add(ground);

  const bounds = new THREE.Box3().setFromObject(model);
  const centre = bounds.getCenter(new THREE.Vector3());
  const size = bounds.getSize(new THREE.Vector3());
  const distance = Math.max(size.length() * 1.65, 2.5);
  camera.position.set(-0.62, 0.36, -0.70).normalize().multiplyScalar(distance).add(centre);
  camera.lookAt(centre);
  renderer.render(scene, camera);

  let triangles = 0, meshes = 0;
  model.traverse(o => {
    if (!o.isMesh) return;
    meshes++;
    const g = o.geometry;
    triangles += (g.index ? g.index.count : g.attributes.position.count) / 3;
  });

  const glb = await new GLTFExporter().parseAsync(model, { binary: true });
  return {
    glb: toBase64(glb),
    triangles,
    meshes,
    budget: models[name].budget,
    size: size.toArray().map(v => +v.toFixed(2)),
  };
};

window.ready = true;
