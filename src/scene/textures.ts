import * as THREE from 'three';

export interface ProceduralTextureSet {
  floorColor: THREE.CanvasTexture;
  floorRoughness: THREE.CanvasTexture;
  metalColor: THREE.CanvasTexture;
  contactShadow: THREE.CanvasTexture;
  distancePlates: Map<string, THREE.CanvasTexture>;
  dispose: () => void;
}

function createFloorAlbedo(anisotropy: number): THREE.CanvasTexture {
  const size = 1024;
  const canvas = document.createElement('canvas');
  canvas.width = size;
  canvas.height = size;
  const ctx = canvas.getContext('2d')!;

  ctx.fillStyle = '#1b2029';
  ctx.fillRect(0, 0, size, size);

  for (let i = 0; i < 9000; i++) {
    const x = (i * 1973) % size;
    const y = (i * 6353 + (i >> 2) * 31) % size;
    const v = 24 + ((i * 29) % 18);
    ctx.fillStyle = `rgba(${v}, ${v + 4}, ${v + 10}, 0.25)`;
    ctx.fillRect(x, y, 2, 2);
  }

  ctx.fillStyle = 'rgba(255,255,255,0.015)';
  ctx.fillRect(0, 0, size / 2, size / 2);
  ctx.fillRect(size / 2, size / 2, size / 2, size / 2);

  ctx.strokeStyle = 'rgba(180, 198, 224, 0.08)';
  ctx.lineWidth = 2;
  const step = size / 4;
  for (let i = 0; i <= 4; i++) {
    const p = i * step;
    ctx.beginPath();
    ctx.moveTo(p, 0);
    ctx.lineTo(p, size);
    ctx.stroke();

    ctx.beginPath();
    ctx.moveTo(0, p);
    ctx.lineTo(size, p);
    ctx.stroke();
  }

  ctx.strokeStyle = 'rgba(245, 158, 11, 0.22)';
  ctx.lineWidth = 3;
  ctx.strokeRect(1.5, 1.5, size - 3, size - 3);

  ctx.strokeStyle = 'rgba(220, 232, 248, 0.28)';
  ctx.lineWidth = 3;
  const tick = 22;
  ctx.beginPath();
  ctx.moveTo(0, tick);
  ctx.lineTo(0, 0);
  ctx.lineTo(tick, 0);
  ctx.moveTo(size - tick, 0);
  ctx.lineTo(size, 0);
  ctx.lineTo(size, tick);
  ctx.moveTo(0, size - tick);
  ctx.lineTo(0, size);
  ctx.lineTo(tick, size);
  ctx.moveTo(size - tick, size);
  ctx.lineTo(size, size);
  ctx.lineTo(size, size - tick);
  ctx.stroke();

  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.repeat.set(16, 16);
  tex.anisotropy = anisotropy;
  return tex;
}

function createFloorRoughness(anisotropy: number): THREE.CanvasTexture {
  const size = 512;
  const canvas = document.createElement('canvas');
  canvas.width = size;
  canvas.height = size;
  const ctx = canvas.getContext('2d')!;

  ctx.fillStyle = '#a8a8a8';
  ctx.fillRect(0, 0, size, size);

  for (let i = 0; i < 4500; i++) {
    const x = (i * 1229) % size;
    const y = (i * 3571) % size;
    const w = 4 + (i % 14);
    const h = 4 + ((i * 3) % 14);
    const v = 135 + ((i * 17) % 55);
    ctx.fillStyle = `rgba(${v}, ${v}, ${v}, 0.2)`;
    ctx.fillRect(x, y, w, h);
  }

  ctx.strokeStyle = '#686868';
  ctx.lineWidth = 4;
  ctx.strokeRect(2, 2, size - 4, size - 4);

  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.NoColorSpace;
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.repeat.set(16, 16);
  tex.anisotropy = anisotropy;
  return tex;
}

function createBrushedMetal(anisotropy: number): THREE.CanvasTexture {
  const size = 512;
  const canvas = document.createElement('canvas');
  canvas.width = size;
  canvas.height = size;
  const ctx = canvas.getContext('2d')!;

  ctx.fillStyle = '#2d3442';
  ctx.fillRect(0, 0, size, size);

  for (let y = 0; y < size; y++) {
    const v = 38 + ((y * 13 + Math.sin(y * 0.21) * 9) | 0) % 14;
    ctx.fillStyle = `rgba(${v + 12}, ${v + 18}, ${v + 28}, 0.45)`;
    ctx.fillRect(0, y, size, 1);
  }

  ctx.strokeStyle = 'rgba(255,255,255,0.08)';
  ctx.lineWidth = 2;
  ctx.strokeRect(1, 1, size - 2, size - 2);

  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.anisotropy = anisotropy;
  return tex;
}

function createContactShadow(): THREE.CanvasTexture {
  const size = 256;
  const canvas = document.createElement('canvas');
  canvas.width = size;
  canvas.height = size;
  const ctx = canvas.getContext('2d')!;

  const grad = ctx.createRadialGradient(size / 2, size / 2, size * 0.08, size / 2, size / 2, size * 0.49);
  grad.addColorStop(0, 'rgba(0, 0, 0, 0.78)');
  grad.addColorStop(0.55, 'rgba(0, 0, 0, 0.34)');
  grad.addColorStop(1, 'rgba(0, 0, 0, 0.0)');

  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, size, size);

  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}

function createDistancePlate(label: string, anisotropy: number): THREE.CanvasTexture {
  const w = 256;
  const h = 128;
  const canvas = document.createElement('canvas');
  canvas.width = w;
  canvas.height = h;
  const ctx = canvas.getContext('2d')!;

  ctx.fillStyle = '#141922';
  ctx.fillRect(0, 0, w, h);

  ctx.strokeStyle = '#f59e0b';
  ctx.lineWidth = 5;
  ctx.strokeRect(8, 8, w - 16, h - 16);

  ctx.fillStyle = '#f59e0b';
  ctx.fillRect(18, 18, 18, h - 36);

  ctx.fillStyle = '#e6ecf2';
  ctx.font = '700 60px "Oxanium", monospace';
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.fillText(label, w / 2 + 10, h / 2 + 4);

  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.anisotropy = anisotropy;
  return tex;
}

export function createProceduralTextures(maxAnisotropy: number): ProceduralTextureSet {
  const floorColor = createFloorAlbedo(maxAnisotropy);
  const floorRoughness = createFloorRoughness(maxAnisotropy);
  const metalColor = createBrushedMetal(maxAnisotropy);
  const contactShadow = createContactShadow();

  const distancePlates = new Map<string, THREE.CanvasTexture>();
  ['05M', '10M', '15M', '20M'].forEach((label) => {
    distancePlates.set(label, createDistancePlate(label, maxAnisotropy));
  });

  return {
    floorColor,
    floorRoughness,
    metalColor,
    contactShadow,
    distancePlates,
    dispose: () => {
      floorColor.dispose();
      floorRoughness.dispose();
      metalColor.dispose();
      contactShadow.dispose();
      distancePlates.forEach((tex) => tex.dispose());
    },
  };
}
