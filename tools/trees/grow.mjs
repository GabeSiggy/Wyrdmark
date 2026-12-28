import * as THREE from 'three';
import { writeFileSync } from 'node:fs';
// No browser, no textures. Godot applies the project's own materials.
THREE.TextureLoader.prototype.load = () => new THREE.Texture();
const { Tree } = await import('@dgreenheck/ez-tree');
for (const [name, preset, seed] of [
  ['ash', 'Ash Medium', 717], ['aspen', 'Aspen Medium', 813],
  ['oak', 'Oak Medium', 327], ['wood', 'Ash Small', 153],
  ['pine', 'Pine Medium', 321], ['birch', 'Aspen Small', 101],
  ['alder', 'Oak Small', 428], ['willow', 'Ash Small', 153]
]) {
  const tree = new Tree();
  tree.loadPreset(preset);
  const { branch, leaves } = tree.options;
  tree.options.seed = seed;
  for (let i = 0; i < 4; i++) {
    branch.twist[i] = 0;
    branch.gnarliness[i] = [0.016, 0.075, 0.11, 0.12][i];
  }
  const far = ['wood','pine','birch','alder','willow'].includes(name);
  branch.levels = far ? 2 : 3;
  Object.assign(branch.children, far ? [7, 3] : [8, 4, 3]);
  Object.assign(branch.segments, far ? [6, 4, 3] : [12, 7, 4, 3]);
  leaves.count = far ? 4 : 10;
  leaves.size = branch.length[0] * (far ? 0.25 : 0.111);
  leaves.sizeVariance = 0.35;
  if (far) {
    Object.assign(branch.sections, [8, 4, 3]);
    Object.assign(branch.children, name === 'pine' ? [24, 3] : [8, 3]);
    leaves.size = branch.length[0] * (name === 'pine' ? 0.105 : 0.2);
    if (name === 'willow') branch.force.strength = -0.075;
  }
  // Hundreds of distant instances. Let broad leaf clusters carry the silhouette.
  if (name === 'wood') {
    branch.levels = 1;
    Object.assign(branch.sections, [6, 3]);
    Object.assign(branch.segments, [5, 3]);
    branch.children[0] = 7;
    leaves.size = branch.length[0] * 0.34;
    leaves.count = 6;
  }
  tree.generate();
  const chunks = [];
  for (const mesh of [tree.branchesMesh, tree.leavesMesh]) {
    const { attributes: a, index } = mesh.geometry;
    const ix = Uint32Array.from(index.array);
    for (let i = 0; i < ix.length; i += 3) [ix[i], ix[i+1]] = [ix[i+1], ix[i]];
    for (const data of [a.position.array, a.normal.array, a.uv.array, ix]) {
      chunks.push(Buffer.from(new Uint32Array([data.byteLength]).buffer), Buffer.from(data.buffer, data.byteOffset, data.byteLength));
    }
  }
  writeFileSync(name + '.bin', Buffer.concat(chunks));
}
