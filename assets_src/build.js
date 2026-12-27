import { chromium } from 'playwright-core';
import { mkdir, writeFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const root = path.dirname(fileURLToPath(import.meta.url));
const outDir = path.join(root, '../game/assets/models');
const texDir = path.join(root, '../game/assets/textures');
const shotDir = path.join(root, '../shots/assets');
await mkdir(outDir, { recursive: true });
await mkdir(texDir, { recursive: true });
await mkdir(shotDir, { recursive: true });

const browser = await chromium.launch({
  executablePath: '/usr/bin/chromium',
  args: [
    '--no-sandbox',
    '--disable-setuid-sandbox',
    '--disable-dev-shm-usage',
    '--use-angle=swiftshader',
    '--enable-unsafe-swiftshader',
    '--enable-webgl',
    '--ignore-gpu-blocklist',
  ],
});
const page = await browser.newPage({ viewport: { width: 900, height: 600 } });
const errors = [];
page.on('pageerror', e => errors.push(e.message));
page.on('console', m => { if (m.type() === 'error') errors.push(m.text()); });

await page.route('http://assets.local/**', route => {
  const name = new URL(route.request().url()).pathname.slice(1);
  route.fulfill({ path: path.join(root, name) });
});

let failed = false;
try {
  await page.goto('http://assets.local/page.html');
  await page.waitForFunction(() => window.ready === true, null, { timeout: 30000 });

  // Export procedural textures (asphalt albedo + normal)
  const textures = await page.evaluate(() => window.buildTextures());
  for (const [tname, b64] of Object.entries(textures)) {
    await writeFile(path.join(texDir, `${tname}.png`), Buffer.from(b64, 'base64'));
    console.log('TEX ', tname);
  }

  // Export all 3D models to GLB and render preview shots
  for (const name of await page.evaluate(() => window.modelNames)) {
    const r = await page.evaluate(n => window.build(n), name);
    await writeFile(path.join(outDir, `${name}.glb`), Buffer.from(r.glb, 'base64'));
    await page.screenshot({ path: path.join(shotDir, `${name}.png`) });
    const ok = r.triangles <= r.budget;
    failed ||= !ok;
    console.log(ok ? 'OK  ' : 'OVER', name.padEnd(20), `${Math.round(r.triangles)}/${r.budget} tris`, `${r.meshes} meshes`, r.size.join(' x '));
  }
} catch (e) {
  errors.push(e.stack || e.message);
}
await browser.close();
if (errors.length) console.log(errors.slice(0, 8).join('\n'));
console.log(failed || errors.length ? 'ASSETS: FAIL' : 'ASSETS: PASS');
process.exit(failed || errors.length ? 1 : 0);
