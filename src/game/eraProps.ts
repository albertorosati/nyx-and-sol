import * as THREE from 'three';
import { AgeableMaterialTarget } from './puzzleProps';
import { RoomId } from './types';

export type MemoryFragmentKind = 'radio' | 'laughter' | 'domestic' | 'piano';

export interface MemoryNodeDef {
  id: string;
  x: number;
  y: number;
  z: number;
  radius: number;
  kind: MemoryFragmentKind;
}

export interface EraPropsUpdateResult {
  /** Non-null on the exact frame Nyx (2056) triggers a ~1.5s sensory memory fragment */
  triggeredMemory: { id: string; kind: MemoryFragmentKind } | null;
  /** True on the exact frame Sol (1956) brushes a domestic trace (newspaper/radio/door) warranting a warm off-screen reaction */
  triggeredDomesticCuriosity: boolean;
}

export interface EraPropsRig {
  group: THREE.Group;
  ageableMaterials: AgeableMaterialTarget[];
  /** Triggered when Sol (1956) causes playful mischief or draws attention — shifts the frosted-glass shadow gently */
  triggerHumanAttention: () => void;
  update: (
    timelineBlend: number,
    elapsed: number,
    dt: number,
    activeCatId: 'sol' | 'nyx',
    catX: number,
    catY: number,
    catZ: number,
    catSpeed: number,
    inLobby: boolean,
  ) => EraPropsUpdateResult;
  reset: () => void;
}

// ============================================================================
// PROCEDURAL 1950s TEXTURES (SRGBColorSpace + maxAnisotropy)
// ============================================================================

function createCalendarTexture(mode: '1956' | '1958', maxAnisotropy: number): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 512;
  c.height = 640;
  const ctx = c.getContext('2d')!;
  const isAged = mode === '1958';

  // Paper backdrop (fresh warm ivory in 1956 <-> yellowed water-stained 1958 page in 2056)
  ctx.fillStyle = isAged ? '#d8c79c' : '#f7f1e3';
  ctx.fillRect(0, 0, 512, 640);

  if (isAged) {
    // Subtle century-old foxing & corner moisture patina
    const stain = ctx.createRadialGradient(390, 520, 20, 390, 520, 220);
    stain.addColorStop(0, 'rgba(130, 98, 56, 0.36)');
    stain.addColorStop(1, 'rgba(130, 98, 56, 0)');
    ctx.fillStyle = stain;
    ctx.fillRect(0, 0, 512, 640);
    const topStain = ctx.createRadialGradient(90, 120, 10, 90, 120, 160);
    topStain.addColorStop(0, 'rgba(115, 86, 48, 0.24)');
    topStain.addColorStop(1, 'rgba(115, 86, 48, 0)');
    ctx.fillStyle = topStain;
    ctx.fillRect(0, 0, 512, 640);
  }

  // Vintage 1950s header band
  ctx.fillStyle = isAged ? '#7c4338' : '#a8342a';
  ctx.fillRect(24, 26, 464, 152);

  // Brass hanging eyelet ring at top center
  ctx.fillStyle = isAged ? '#5e5038' : '#c6a256';
  ctx.beginPath();
  ctx.arc(256, 42, 11, 0, Math.PI * 2);
  ctx.fill();
  ctx.fillStyle = '#201812';
  ctx.beginPath();
  ctx.arc(256, 42, 5, 0, Math.PI * 2);
  ctx.fill();

  // Month & Year typography (bold, instantly legible from 3/4 camera!)
  ctx.fillStyle = isAged ? '#e6d8bc' : '#fbf6ea';
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.font = 'bold 42px Georgia, serif';
  ctx.fillText(isAged ? 'OTTOBRE' : 'SETTEMBRE', 256, 86);
  ctx.font = 'bold 64px Georgia, serif';
  ctx.fillText(isAged ? '1958' : '1956', 256, 144);

  // Weekday strip
  const days = ['L', 'M', 'M', 'G', 'V', 'S', 'D'];
  ctx.fillStyle = isAged ? '#5b4b38' : '#3a2c22';
  ctx.font = 'bold 26px Georgia, serif';
  for (let i = 0; i < 7; i++) {
    ctx.fillText(days[i], 64 + i * 64, 214);
  }

  ctx.strokeStyle = isAged ? 'rgba(90, 72, 48, 0.4)' : 'rgba(58, 44, 34, 0.35)';
  ctx.lineWidth = 2;
  ctx.beginPath();
  ctx.moveTo(32, 236);
  ctx.lineTo(480, 236);
  ctx.stroke();

  // Crisp calendar grid
  ctx.font = 'bold 30px Georgia, serif';
  const startOffset = isAged ? 2 : 5;
  const totalDays = isAged ? 31 : 30;
  for (let d = 1; d <= totalDays; d++) {
    const idx = startOffset + (d - 1);
    const col = idx % 7;
    const row = Math.floor(idx / 7);
    const x = 64 + col * 64;
    const y = 276 + row * 62;
    ctx.fillStyle = col === 6 ? (isAged ? '#82463a' : '#a8342a') : isAged ? '#4e4132' : '#261e18';
    ctx.fillText(String(d), x, y);

    // Subtle hand-drawn pencil circle on October 14, 1958 — the quiet day the house stopped
    if (isAged && d === 14) {
      ctx.strokeStyle = 'rgba(130, 44, 34, 0.72)';
      ctx.lineWidth = 4;
      ctx.beginPath();
      ctx.ellipse(x, y, 25, 22, -0.14, 0, Math.PI * 2);
      ctx.stroke();
    }
  }

  // Border frame
  ctx.strokeStyle = isAged ? '#8b7654' : '#c9bca4';
  ctx.lineWidth = 8;
  ctx.strokeRect(12, 12, 488, 616);

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.anisotropy = maxAnisotropy;
  return tex;
}

function createRadioDialTexture(maxAnisotropy: number): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 512;
  c.height = 192;
  const ctx = c.getContext('2d')!;

  const grad = ctx.createLinearGradient(0, 0, 0, 192);
  grad.addColorStop(0, '#442b12');
  grad.addColorStop(0.5, '#7c4c1b');
  grad.addColorStop(1, '#3b240f');
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, 512, 192);

  // Horizontal tuning bands
  ctx.strokeStyle = '#f5cb78';
  ctx.lineWidth = 3;
  [54, 102, 148].forEach((y) => {
    ctx.beginPath();
    ctx.moveTo(24, y);
    ctx.lineTo(488, y);
    ctx.stroke();
  });

  // Frequency tick marks
  ctx.lineWidth = 2;
  for (let x = 36; x <= 476; x += 22) {
    ctx.beginPath();
    ctx.moveTo(x, 42);
    ctx.lineTo(x, 66);
    ctx.moveTo(x, 90);
    ctx.lineTo(x, 114);
    ctx.stroke();
  }

  // Italian 1950s radio stations
  ctx.fillStyle = '#ffe5ad';
  ctx.font = 'bold 20px Georgia, serif';
  ctx.textAlign = 'center';
  const stations = ['ROMA', 'MILANO', 'TORINO', 'NAPOLI', 'FIRENZE'];
  stations.forEach((st, i) => {
    ctx.fillText(st, 72 + i * 92, 34);
  });

  ctx.fillStyle = '#f2be64';
  ctx.font = 'bold 18px monospace';
  ctx.fillText('OM   550   700   900   1100   1400', 256, 134);

  // Warm crimson tuning needle resting near ROMA/MILANO
  ctx.strokeStyle = '#e8482c';
  ctx.lineWidth = 5;
  ctx.beginPath();
  ctx.moveTo(192, 18);
  ctx.lineTo(192, 174);
  ctx.stroke();

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.anisotropy = maxAnisotropy;
  return tex;
}

function createNewspaperTexture(maxAnisotropy: number): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 256;
  c.height = 320;
  const ctx = c.getContext('2d')!;

  ctx.fillStyle = '#ede5d2';
  ctx.fillRect(0, 0, 256, 320);

  ctx.fillStyle = '#25211d';
  ctx.fillRect(16, 18, 224, 3);
  ctx.font = 'bold 22px Georgia, serif';
  ctx.textAlign = 'center';
  ctx.fillText('LA GAZZETTA', 128, 44);
  ctx.font = '11px Georgia, serif';
  ctx.fillText('AUTUNNO 1956', 128, 60);
  ctx.fillRect(16, 68, 224, 2);

  // Editorial photo block + text columns
  ctx.fillStyle = '#736c63';
  ctx.fillRect(20, 82, 102, 74);
  ctx.fillStyle = '#403b35';
  for (let y = 84; y < 300; y += 10) {
    if (y < 164) {
      ctx.fillRect(132, y, 102, 4);
    } else {
      ctx.fillRect(20, y, 100, 4);
      ctx.fillRect(132, y, 102, 4);
    }
  }

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.anisotropy = maxAnisotropy;
  return tex;
}

function createTypewrittenTexture(maxAnisotropy: number): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 256;
  c.height = 320;
  const ctx = c.getContext('2d')!;
  ctx.fillStyle = '#f3ebd8';
  ctx.fillRect(0, 0, 256, 320);
  ctx.fillStyle = '#332e29';
  for (let y = 36; y < 274; y += 12) {
    const w = 135 + ((y * 37) % 62);
    ctx.fillRect(28, y, w, 3);
  }
  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.anisotropy = maxAnisotropy;
  return tex;
}

function createGinghamTexture(maxAnisotropy: number): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 256;
  c.height = 256;
  const ctx = c.getContext('2d')!;
  ctx.fillStyle = '#f4ece0';
  ctx.fillRect(0, 0, 256, 256);
  ctx.fillStyle = 'rgba(176, 56, 46, 0.36)';
  for (let i = 0; i < 256; i += 32) {
    ctx.fillRect(i, 0, 16, 256);
    ctx.fillRect(0, i, 256, 16);
  }
  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.repeat.set(2, 2);
  tex.anisotropy = maxAnisotropy;
  return tex;
}

/** Soft, blurred head-and-shoulders human silhouette behind frosted glass (zero 3D mannequin!) */
function createFrostedSilhouetteTexture(): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 256;
  c.height = 384;
  const ctx = c.getContext('2d')!;
  ctx.clearRect(0, 0, 256, 384);

  // Layered soft radial blobs creating a dreamy frosted-glass human presence
  const drawBlurBlob = (cx: number, cy: number, rx: number, ry: number, alpha: number) => {
    ctx.save();
    ctx.translate(cx, cy);
    ctx.scale(1, ry / rx);
    const g = ctx.createRadialGradient(0, 0, rx * 0.12, 0, 0, rx);
    g.addColorStop(0, `rgba(26, 16, 10, ${alpha})`);
    g.addColorStop(0.58, `rgba(34, 21, 13, ${alpha * 0.62})`);
    g.addColorStop(1, 'rgba(34, 21, 13, 0)');
    ctx.fillStyle = g;
    ctx.beginPath();
    ctx.arc(0, 0, rx, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
  };

  // Head + neck + soft shoulders + upper torso
  drawBlurBlob(128, 108, 42, 48, 0.72);
  drawBlurBlob(128, 160, 26, 28, 0.55);
  drawBlurBlob(128, 256, 98, 118, 0.78);
  drawBlurBlob(128, 336, 92, 95, 0.68);

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}

// ============================================================================
// COMPOSITE 1950s PROPS BUILDERS (grounded bottom-center pivots, 3-10 parts)
// ============================================================================

interface SteamWisp {
  sprite: THREE.Sprite;
  baseX: number;
  baseY: number;
  baseZ: number;
  phase: number;
  riseHeight: number;
  baseScale: number;
}

interface ShadowPanelHandle {
  silhouetteMesh: THREE.Mesh;
  silhouetteMat: THREE.MeshBasicMaterial;
  glassBackdropMat: THREE.MeshBasicMaterial;
  hallLight: THREE.PointLight | null;
  baseX: number;
  travelRange: number;
}

interface MemoryAuraVisual {
  node: MemoryNodeDef;
  halo: THREE.Sprite;
  haloMat: THREE.SpriteMaterial;
  motes: THREE.Sprite[];
  activeTimer: number;
  cooldownTimer: number;
}

function buildTubeRadio1950s(
  maxAnisotropy: number,
  registerAgeable: (m: THREE.MeshStandardMaterial) => THREE.MeshStandardMaterial,
  variant: 'walnut' | 'mint_kitchen',
): {
  group: THREE.Group;
  dialMat: THREE.MeshStandardMaterial;
  radioGlow: THREE.PointLight;
  dustFilmMat: THREE.MeshStandardMaterial;
} {
  const group = new THREE.Group();
  const isKitchen = variant === 'mint_kitchen';
  const bodyW = isKitchen ? 0.34 : 0.48;
  const bodyH = isKitchen ? 0.21 : 0.28;
  const bodyD = isKitchen ? 0.17 : 0.22;

  const cabinetMat = registerAgeable(
    new THREE.MeshStandardMaterial({
      color: isKitchen ? 0xb5cbb8 : 0x542c17,
      roughness: isKitchen ? 0.38 : 0.44,
      metalness: 0.06,
    }),
  );
  const grilleMat = registerAgeable(
    new THREE.MeshStandardMaterial({
      color: isKitchen ? 0xe7dfc9 : 0xc6a97b,
      roughness: 0.88,
      metalness: 0.04,
    }),
  );
  const brassTrimMat = registerAgeable(
    new THREE.MeshStandardMaterial({
      color: 0xc59a4a,
      roughness: 0.34,
      metalness: 0.78,
    }),
  );
  const knobMat = registerAgeable(
    new THREE.MeshStandardMaterial({
      color: isKitchen ? 0xf2ead9 : 0x261a12,
      roughness: 0.36,
      metalness: 0.12,
    }),
  );

  // Rubber feet
  [-bodyW * 0.38, bodyW * 0.38].forEach((fx) => {
    const foot = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.018, bodyD * 0.75), knobMat);
    foot.position.set(fx, 0.009, 0);
    group.add(foot);
  });

  // Main rounded vintage cabinet body + arched crown bevel
  const body = new THREE.Mesh(new THREE.BoxGeometry(bodyW, bodyH, bodyD), cabinetMat);
  body.position.y = 0.018 + bodyH / 2;
  body.castShadow = true;
  body.receiveShadow = true;
  group.add(body);

  const topBevel = new THREE.Mesh(
    new THREE.BoxGeometry(bodyW * 0.94, 0.024, bodyD * 0.92),
    cabinetMat,
  );
  topBevel.position.y = 0.018 + bodyH + 0.01;
  group.add(topBevel);

  // Woven speaker cloth grille + brass ribs
  const grille = new THREE.Mesh(
    new THREE.BoxGeometry(bodyW * 0.84, bodyH * 0.44, 0.012),
    grilleMat,
  );
  grille.position.set(0, 0.018 + bodyH * 0.66, bodyD / 2 + 0.003);
  group.add(grille);

  for (let i = -1; i <= 1; i++) {
    const bar = new THREE.Mesh(
      new THREE.BoxGeometry(bodyW * 0.85, 0.009, 0.016),
      brassTrimMat,
    );
    bar.position.set(0, 0.018 + bodyH * 0.66 + i * 0.032, bodyD / 2 + 0.006);
    group.add(bar);
  }

  // Warm backlit 1950s glass tuning dial
  const dialTex = createRadioDialTexture(maxAnisotropy);
  const dialMat = new THREE.MeshStandardMaterial({
    map: dialTex,
    color: 0xffe4b2,
    emissive: 0xffa63d,
    emissiveMap: dialTex,
    emissiveIntensity: 1.35,
    roughness: 0.24,
    metalness: 0.08,
  });
  const dial = new THREE.Mesh(new THREE.PlaneGeometry(bodyW * 0.56, bodyH * 0.28), dialMat);
  dial.position.set(0, 0.018 + bodyH * 0.26, bodyD / 2 + 0.008);
  group.add(dial);

  const dialFrame = new THREE.Mesh(
    new THREE.BoxGeometry(bodyW * 0.6, bodyH * 0.32, 0.01),
    brassTrimMat,
  );
  dialFrame.position.set(0, 0.018 + bodyH * 0.26, bodyD / 2 + 0.002);
  group.add(dialFrame);

  // Twin Bakelite tuning/volume knobs
  [-bodyW * 0.37, bodyW * 0.37].forEach((kx) => {
    const knob = new THREE.Mesh(new THREE.CylinderGeometry(0.022, 0.024, 0.024, 12), knobMat);
    knob.rotation.x = Math.PI / 2;
    knob.position.set(kx, 0.018 + bodyH * 0.24, bodyD / 2 + 0.012);
    group.add(knob);
  });

  // Subtle top dust coat that fades in during 2056
  const dustFilmMat = new THREE.MeshStandardMaterial({
    color: 0x9aa2ab,
    roughness: 0.98,
    transparent: true,
    opacity: 0,
    polygonOffset: true,
    polygonOffsetFactor: -1,
  });
  const dustFilm = new THREE.Mesh(
    new THREE.PlaneGeometry(bodyW * 0.92, bodyD * 0.9),
    dustFilmMat,
  );
  dustFilm.rotation.x = -Math.PI / 2;
  dustFilm.position.set(0, 0.018 + bodyH + 0.025, 0);
  group.add(dustFilm);

  const radioGlow = new THREE.PointLight(0xffaa48, isKitchen ? 0.55 : 0.92, 2.8, 1.8);
  radioGlow.position.set(0, 0.14, bodyD / 2 + 0.16);
  group.add(radioGlow);

  return { group, dialMat, radioGlow, dustFilmMat };
}

function buildWallCalendar(maxAnisotropy: number): {
  group: THREE.Group;
  page1956: THREE.Mesh;
  page1958: THREE.Mesh;
} {
  const group = new THREE.Group();
  const backBoard = new THREE.Mesh(
    new THREE.BoxGeometry(0.48, 0.6, 0.018),
    new THREE.MeshStandardMaterial({ color: 0x3b2619, roughness: 0.72 }),
  );
  backBoard.castShadow = true;
  group.add(backBoard);

  const tex1956 = createCalendarTexture('1956', maxAnisotropy);
  const tex1958 = createCalendarTexture('1958', maxAnisotropy);

  const page1956 = new THREE.Mesh(
    new THREE.PlaneGeometry(0.43, 0.54),
    new THREE.MeshStandardMaterial({
      map: tex1956,
      roughness: 0.88,
      metalness: 0.0,
    }),
  );
  page1956.position.z = 0.012;

  const page1958 = new THREE.Mesh(
    new THREE.PlaneGeometry(0.43, 0.54),
    new THREE.MeshStandardMaterial({
      map: tex1958,
      roughness: 0.96,
      metalness: 0.0,
    }),
  );
  page1958.position.z = 0.012;
  page1958.rotation.z = -0.045; // Slightly crooked after a century on the pin
  page1958.visible = false;

  group.add(page1956, page1958);
  return { group, page1956, page1958 };
}

function buildCoffeeCup1950s(
  softGlowTex: THREE.CanvasTexture,
  registerAgeable: (m: THREE.MeshStandardMaterial) => THREE.MeshStandardMaterial,
  steamWisps: SteamWisp[],
  worldX: number,
  worldY: number,
  worldZ: number,
): {
  group: THREE.Group;
  hotCoffee: THREE.Mesh;
  driedRing: THREE.Mesh;
} {
  const group = new THREE.Group();
  const porcelainMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0xf4ede0, roughness: 0.24, metalness: 0.05 }),
  );
  const rimGoldMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0xc29848, roughness: 0.34, metalness: 0.72 }),
  );

  // Saucer
  const saucer = new THREE.Mesh(new THREE.CylinderGeometry(0.088, 0.056, 0.014, 16), porcelainMat);
  saucer.position.y = 0.007;
  saucer.castShadow = true;
  group.add(saucer);

  // Cup lathe body
  const cupPts = [
    new THREE.Vector2(0.036, 0.012),
    new THREE.Vector2(0.042, 0.016),
    new THREE.Vector2(0.056, 0.084),
    new THREE.Vector2(0.050, 0.084),
    new THREE.Vector2(0.038, 0.022),
  ];
  const cup = new THREE.Mesh(new THREE.LatheGeometry(cupPts, 16), porcelainMat);
  cup.castShadow = true;
  group.add(cup);

  // Gold lip ring + handle
  const lip = new THREE.Mesh(new THREE.TorusGeometry(0.053, 0.003, 6, 16), rimGoldMat);
  lip.rotation.x = Math.PI / 2;
  lip.position.y = 0.084;
  const handle = new THREE.Mesh(new THREE.TorusGeometry(0.022, 0.0055, 8, 12, Math.PI), porcelainMat);
  handle.rotation.z = -Math.PI / 2;
  handle.position.set(0.052, 0.052, 0);
  group.add(lip, handle);

  // Hot glossy espresso (1956)
  const hotCoffee = new THREE.Mesh(
    new THREE.CircleGeometry(0.046, 14),
    new THREE.MeshStandardMaterial({ color: 0x26140a, roughness: 0.14, metalness: 0.1 }),
  );
  hotCoffee.rotation.x = -Math.PI / 2;
  hotCoffee.position.y = 0.072;
  group.add(hotCoffee);

  // Dried dark ring stain at bottom (2056)
  const driedRing = new THREE.Mesh(
    new THREE.RingGeometry(0.016, 0.036, 14),
    new THREE.MeshStandardMaterial({ color: 0x3b2618, roughness: 0.96, side: THREE.DoubleSide }),
  );
  driedRing.rotation.x = -Math.PI / 2;
  driedRing.position.y = 0.026;
  driedRing.visible = false;
  group.add(driedRing);

  // Delicate rising steam wisps (1956 only)
  for (let i = 0; i < 3; i++) {
    const sm = new THREE.SpriteMaterial({
      map: softGlowTex,
      color: 0xf7efe4,
      transparent: true,
      opacity: 0.24,
      depthWrite: false,
    });
    const sp = new THREE.Sprite(sm);
    sp.position.set(0, 0.11, 0);
    group.add(sp);
    steamWisps.push({
      sprite: sp,
      baseX: 0,
      baseY: 0.095,
      baseZ: 0,
      phase: i / 3 + (worldX + worldZ) * 0.13,
      riseHeight: 0.34,
      baseScale: 0.09,
    });
  }

  group.position.set(worldX, worldY, worldZ);
  return { group, hotCoffee, driedRing };
}

function buildSlippersPair1950s(
  registerAgeable: (m: THREE.MeshStandardMaterial) => THREE.MeshStandardMaterial,
  variant: 'plaid_felt' | 'leather_study',
): {
  group: THREE.Group;
  leftSlipper: THREE.Group;
  rightSlipper: THREE.Group;
} {
  const group = new THREE.Group();
  const upperMat = registerAgeable(
    new THREE.MeshStandardMaterial({
      color: variant === 'plaid_felt' ? 0x6e2d2c : 0x4d3020,
      roughness: variant === 'plaid_felt' ? 0.88 : 0.62,
      metalness: 0.04,
    }),
  );
  const soleMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0x261a14, roughness: 0.9 }),
  );
  const liningMat = registerAgeable(
    new THREE.MeshStandardMaterial({ color: 0xe6dac4, roughness: 0.94 }),
  );

  const makeOne = (): THREE.Group => {
    const s = new THREE.Group();
    const sole = new THREE.Mesh(new THREE.BoxGeometry(0.11, 0.018, 0.27), soleMat);
    sole.position.y = 0.009;
    sole.castShadow = true;
    const vamp = new THREE.Mesh(new THREE.SphereGeometry(0.068, 10, 8), upperMat);
    vamp.scale.set(0.84, 0.62, 1.38);
    vamp.position.set(0, 0.036, 0.045);
    vamp.castShadow = true;
    const heel = new THREE.Mesh(new THREE.BoxGeometry(0.102, 0.038, 0.11), upperMat);
    heel.position.set(0, 0.03, -0.07);
    const cuff = new THREE.Mesh(new THREE.TorusGeometry(0.046, 0.014, 7, 12), liningMat);
    cuff.rotation.x = Math.PI / 2;
    cuff.scale.set(1.0, 1.35, 1.0);
    cuff.position.set(0, 0.056, -0.03);
    s.add(sole, vamp, heel, cuff);
    return s;
  };

  const leftSlipper = makeOne();
  leftSlipper.position.set(-0.085, 0, 0);
  const rightSlipper = makeOne();
  rightSlipper.position.set(0.085, 0, 0.015);
  group.add(leftSlipper, rightSlipper);

  return { group, leftSlipper, rightSlipper };
}

function buildUncollectedLetters(): THREE.Group {
  const group = new THREE.Group();
  const envColors = [0xd8caa6, 0xe0d5b8, 0xcab993, 0xd4c4a0, 0xc4b592];
  const specs = [
    { x: -0.22, z: 0.12, ry: 0.34, y: 0.004 },
    { x: 0.14, z: 0.26, ry: -0.48, y: 0.006 },
    { x: -0.04, z: 0.36, ry: 0.16, y: 0.008 },
    { x: 0.28, z: 0.08, ry: 0.72, y: 0.005 },
    { x: -0.34, z: 0.28, ry: -0.22, y: 0.007 },
  ];
  const stampMat = new THREE.MeshStandardMaterial({ color: 0x8f4034, roughness: 0.9 });

  specs.forEach((sp, i) => {
    const env = new THREE.Group();
    const paperMat = new THREE.MeshStandardMaterial({
      color: envColors[i % envColors.length],
      roughness: 0.94,
    });
    const body = new THREE.Mesh(new THREE.BoxGeometry(0.21, 0.006, 0.13), paperMat);
    body.receiveShadow = true;
    const flap = new THREE.Mesh(new THREE.BoxGeometry(0.19, 0.002, 0.05), paperMat);
    flap.position.set(0, 0.004, -0.032);
    const stamp = new THREE.Mesh(new THREE.BoxGeometry(0.024, 0.002, 0.028), stampMat);
    stamp.position.set(0.072, 0.004, -0.038);
    env.add(body, flap, stamp);
    env.position.set(sp.x, sp.y, sp.z);
    env.rotation.y = sp.ry;
    group.add(env);
  });

  group.visible = false;
  return group;
}

function buildFrostedGlassShadowPanel(
  width: number,
  height: number,
  withHallLight: boolean,
): { group: THREE.Group; handle: ShadowPanelHandle } {
  const group = new THREE.Group();

  const frameMat = new THREE.MeshStandardMaterial({
    color: 0x2c1b12,
    roughness: 0.62,
    metalness: 0.08,
  });
  const glassBackdropMat = new THREE.MeshBasicMaterial({
    color: 0xf4c986,
    transparent: true,
    opacity: 0.85,
  });

  // Outer timber frame
  const fTop = new THREE.Mesh(new THREE.BoxGeometry(width + 0.14, 0.09, 0.09), frameMat);
  fTop.position.set(0, height / 2 + 0.03, 0);
  const fBot = new THREE.Mesh(new THREE.BoxGeometry(width + 0.14, 0.09, 0.09), frameMat);
  fBot.position.set(0, -height / 2 - 0.03, 0);
  const fL = new THREE.Mesh(new THREE.BoxGeometry(0.09, height + 0.12, 0.09), frameMat);
  fL.position.set(-width / 2 - 0.03, 0, 0);
  const fR = new THREE.Mesh(new THREE.BoxGeometry(0.09, height + 0.12, 0.09), frameMat);
  fR.position.set(width / 2 + 0.03, 0, 0);
  group.add(fTop, fBot, fL, fR);

  // Backlit hallway warm glow plane
  const backdrop = new THREE.Mesh(new THREE.PlaneGeometry(width, height), glassBackdropMat);
  backdrop.position.z = 0.01;
  group.add(backdrop);

  // Soft blurred human shadow silhouette moving behind frosted glass (1956 only!)
  const silTex = createFrostedSilhouetteTexture();
  const silhouetteMat = new THREE.MeshBasicMaterial({
    map: silTex,
    transparent: true,
    opacity: 0.0,
    depthWrite: false,
  });
  const silW = Math.min(width * 0.62, 0.68);
  const silH = Math.min(height * 0.86, 1.12);
  const silhouetteMesh = new THREE.Mesh(new THREE.PlaneGeometry(silW, silH), silhouetteMat);
  silhouetteMesh.position.set(0, -height * 0.06, 0.02);
  group.add(silhouetteMesh);

  // Outer frosted ribbed glass pane + wooden mullion crossbars
  const frostedGlassMat = new THREE.MeshStandardMaterial({
    color: 0xf1e7d6,
    roughness: 0.68,
    metalness: 0.04,
    transparent: true,
    opacity: 0.44,
    depthWrite: false,
  });
  const frostedPane = new THREE.Mesh(new THREE.PlaneGeometry(width, height), frostedGlassMat);
  frostedPane.position.z = 0.032;
  group.add(frostedPane);

  const mulV = new THREE.Mesh(new THREE.BoxGeometry(0.036, height, 0.045), frameMat);
  mulV.position.z = 0.036;
  const mulH = new THREE.Mesh(new THREE.BoxGeometry(width, 0.036, 0.045), frameMat);
  mulH.position.set(0, height * 0.08, 0.036);
  group.add(mulV, mulH);

  let hallLight: THREE.PointLight | null = null;
  if (withHallLight) {
    hallLight = new THREE.PointLight(0xf6be6c, 0.95, 4.4, 1.8);
    hallLight.position.set(0, 0.1, 0.42);
    group.add(hallLight);
  }

  return {
    group,
    handle: {
      silhouetteMesh,
      silhouetteMat,
      glassBackdropMat,
      hallLight,
      baseX: 0,
      travelRange: width * 0.22,
    },
  };
}

// ============================================================================
// MAIN ROOM-SPECIFIC 1956 <-> 2056 NARRATIVE PROP RIG BUILDER
// ============================================================================

export function buildEraStoryPropsRig(
  roomId: RoomId,
  maxAnisotropy: number,
  softGlowTex: THREE.CanvasTexture,
): EraPropsRig {
  const group = new THREE.Group();
  const ageableMaterials: AgeableMaterialTarget[] = [];
  const registerAgeable = (mat: THREE.MeshStandardMaterial) => {
    ageableMaterials.push({
      mat,
      baseColor: mat.color.clone(),
      baseRoughness: mat.roughness,
    });
    return mat;
  };

  const steamWisps: SteamWisp[] = [];
  const shadowPanels: ShadowPanelHandle[] = [];
  const memoryVisuals: MemoryAuraVisual[] = [];

  // Shared animation hooks collected per room
  const radios: Array<{
    dialMat: THREE.MeshStandardMaterial;
    radioGlow: THREE.PointLight;
    dustFilmMat: THREE.MeshStandardMaterial;
  }> = [];
  const calendars: Array<{ page1956: THREE.Mesh; page1958: THREE.Mesh }> = [];
  const coffeeCups: Array<{ hotCoffee: THREE.Mesh; driedRing: THREE.Mesh }> = [];
  const slipperPairs: Array<{
    leftSlipper: THREE.Group;
    rightSlipper: THREE.Group;
    displacedOffset: { lx: number; lz: number; lry: number; rx: number; rz: number; rry: number };
  }> = [];
  const futureOnlyGroups: THREE.Object3D[] = [];
  const pastOnlyGroups: THREE.Object3D[] = [];
  const dustOverlayMats: THREE.MeshStandardMaterial[] = [];

  // Domestic curiosity zones for Sol in 1956 (radio / newspaper / door -> warm human off-screen reaction)
  const domesticCuriosityPoints: Array<{ x: number; z: number; radius: number }> = [];

  const registerMemoryNode = (node: MemoryNodeDef) => {
    const haloMat = new THREE.SpriteMaterial({
      map: softGlowTex,
      color: 0xf7c979,
      transparent: true,
      opacity: 0,
      blending: THREE.AdditiveBlending,
      depthWrite: false,
    });
    const halo = new THREE.Sprite(haloMat);
    halo.position.set(node.x, node.y + 0.16, node.z);
    halo.scale.set(0.88, 0.88, 1);
    group.add(halo);

    const motes: THREE.Sprite[] = [];
    for (let i = 0; i < 4; i++) {
      const mm = new THREE.SpriteMaterial({
        map: softGlowTex,
        color: 0xffe2a8,
        transparent: true,
        opacity: 0,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
      });
      const sp = new THREE.Sprite(mm);
      sp.scale.set(0.14, 0.14, 1);
      sp.position.set(node.x, node.y + 0.12, node.z);
      group.add(sp);
      motes.push(sp);
    }

    memoryVisuals.push({
      node,
      halo,
      haloMat,
      motes,
      activeTimer: 0,
      cooldownTimer: 0,
    });
  };

  // ==========================================================================
  // STANZA 1: IL SALOTTO (1956 lived-in <-> 2056 interrupted in Ottobre 1958)
  // ==========================================================================
  if (roomId === 'room1') {
    // 1. 1950s Tube Radio perched cleanly on the fireplace mantel (facing +X into the room!)
    const radio = buildTubeRadio1950s(maxAnisotropy, registerAgeable, 'walnut');
    radio.group.position.set(-5.78, 1.65, 1.08);
    radio.group.rotation.y = Math.PI / 2;
    group.add(radio.group);
    radios.push(radio);
    domesticCuriosityPoints.push({ x: -5.1, z: 1.08, radius: 1.35 });
    registerMemoryNode({
      id: 'parlor_radio',
      x: -5.55,
      y: 1.72,
      z: 1.08,
      radius: 1.85,
      kind: 'radio',
    });

    // 2. Folded 1956 Newspaper + Steaming Coffee Cup on the fireside coffee table (clear of tea set!)
    const newsTex = createNewspaperTexture(maxAnisotropy);
    const newsMat = registerAgeable(
      new THREE.MeshStandardMaterial({ map: newsTex, roughness: 0.9 }),
    );
    const newspaper = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.012, 0.24), newsMat);
    newspaper.position.set(-2.68, 0.468, 1.84);
    newspaper.rotation.y = 0.28;
    newspaper.castShadow = true;
    newspaper.receiveShadow = true;
    group.add(newspaper);
    domesticCuriosityPoints.push({ x: -2.68, z: 1.84, radius: 0.95 });

    const cup = buildCoffeeCup1950s(softGlowTex, registerAgeable, steamWisps, -2.18, 0.462, 1.46);
    group.add(cup.group);
    coffeeCups.push(cup);
    registerMemoryNode({
      id: 'parlor_coffee',
      x: -2.18,
      y: 0.54,
      z: 1.46,
      radius: 1.35,
      kind: 'domestic',
    });

    // 3. Sol's Ceramic Bowl + Cozy Hearth Blanket beside the fireplace (zero collider overlap!)
    const blanketMat = registerAgeable(
      new THREE.MeshStandardMaterial({
        map: createGinghamTexture(maxAnisotropy),
        color: 0xd9b89c,
        roughness: 0.95,
      }),
    );
    const blanket = new THREE.Mesh(new THREE.BoxGeometry(0.76, 0.032, 0.64), blanketMat);
    blanket.position.set(-4.88, 0.018, 0.54);
    blanket.rotation.y = 0.14;
    blanket.receiveShadow = true;
    const blanketFold = new THREE.Mesh(new THREE.BoxGeometry(0.42, 0.026, 0.34), blanketMat);
    blanketFold.position.set(-5.0, 0.042, 0.46);
    blanketFold.rotation.y = -0.18;
    group.add(blanket, blanketFold);

    const bowlGroup = new THREE.Group();
    bowlGroup.position.set(-4.42, 0, 0.72);
    const bowlMat = registerAgeable(
      new THREE.MeshStandardMaterial({ color: 0xc26e44, roughness: 0.38, metalness: 0.06 }),
    );
    const bowlPts = [
      new THREE.Vector2(0.0, 0.0),
      new THREE.Vector2(0.14, 0.0),
      new THREE.Vector2(0.16, 0.072),
      new THREE.Vector2(0.135, 0.072),
      new THREE.Vector2(0.115, 0.018),
      new THREE.Vector2(0.0, 0.018),
    ];
    const bowlMesh = new THREE.Mesh(new THREE.LatheGeometry(bowlPts, 18), bowlMat);
    bowlMesh.castShadow = true;
    bowlGroup.add(bowlMesh);

    // Kibble mound (1956 only -> empty dusty bowl in 2056!)
    const kibbleGroup = new THREE.Group();
    const kibbleMat = new THREE.MeshStandardMaterial({ color: 0x5c361d, roughness: 0.92 });
    const kibbleBase = new THREE.Mesh(new THREE.SphereGeometry(0.115, 10, 8), kibbleMat);
    kibbleBase.scale.set(1.0, 0.34, 1.0);
    kibbleBase.position.y = 0.036;
    kibbleGroup.add(kibbleBase);
    bowlGroup.add(kibbleGroup);
    pastOnlyGroups.push(kibbleGroup);

    const bowlDustMat = new THREE.MeshStandardMaterial({
      color: 0x9aa0a8,
      roughness: 0.98,
      transparent: true,
      opacity: 0,
    });
    const bowlDust = new THREE.Mesh(new THREE.CircleGeometry(0.11, 14), bowlDustMat);
    bowlDust.rotation.x = -Math.PI / 2;
    bowlDust.position.y = 0.022;
    bowlGroup.add(bowlDust);
    dustOverlayMats.push(bowlDustMat);
    group.add(bowlGroup);

    registerMemoryNode({
      id: 'parlor_bowl',
      x: -4.42,
      y: 0.08,
      z: 0.72,
      radius: 1.4,
      kind: 'domestic',
    });

    // 4. Pair of 1950s Slippers in front of the Sofa (neat in 1956 -> askew & abandoned in 2056!)
    const slippers = buildSlippersPair1950s(registerAgeable, 'plaid_felt');
    slippers.group.position.set(-2.96, 0.018, 2.46);
    slippers.group.rotation.y = 0.34;
    group.add(slippers.group);
    slipperPairs.push({
      ...slippers,
      displacedOffset: { lx: -0.09, lz: -0.06, lry: -0.44, rx: 0.14, rz: 0.11, rry: 0.68 },
    });
    registerMemoryNode({
      id: 'parlor_slippers',
      x: -2.96,
      y: 0.08,
      z: 2.46,
      radius: 1.35,
      kind: 'laughter',
    });

    // 5. Frosted-Glass Interior Hallway Door on the open South-West wall bay (soft moving human shadow in 1956!)
    const shadowDoor = buildFrostedGlassShadowPanel(1.06, 1.92, true);
    shadowDoor.group.position.set(-6.19, 1.98, 3.92);
    shadowDoor.group.rotation.y = Math.PI / 2;
    group.add(shadowDoor.group);
    shadowPanels.push(shadowDoor.handle);

    // 6. Uncollected Letters slipped under the North double exit door (2056 only!)
    const letters = buildUncollectedLetters();
    letters.position.set(0.0, 0.015, -4.64);
    group.add(letters);
    futureOnlyGroups.push(letters);
    domesticCuriosityPoints.push({ x: 0.0, z: -4.4, radius: 1.4 });
  }

  // ==========================================================================
  // STANZA 2: LO STUDIO (1956 working study <-> 2056 stopped in Ottobre 1958)
  // ==========================================================================
  if (roomId === 'room2') {
    // 1. Readable Wall Calendar on North-West plaster wall (clear of window & sconces: 1956 <-> Ottobre 1958)
    const cal = buildWallCalendar(maxAnisotropy);
    cal.group.position.set(-6.19, 2.24, -3.22);
    cal.group.rotation.y = Math.PI / 2;
    group.add(cal.group);
    calendars.push(cal);
    registerMemoryNode({
      id: 'study_calendar',
      x: -5.65,
      y: 1.45,
      z: -3.22,
      radius: 1.95,
      kind: 'domestic',
    });

    // 2. Frosted Hallway Interior Window on South-West wall bay (well clear of z=2.55 sconce!)
    const shadowWin = buildFrostedGlassShadowPanel(1.12, 1.38, true);
    shadowWin.group.position.set(-6.19, 2.02, 3.74);
    shadowWin.group.rotation.y = Math.PI / 2;
    group.add(shadowWin.group);
    shadowPanels.push(shadowWin.handle);

    // 3. Study Desk Domestic Traces (espresso cup + amber ashtray with thin smoke wisp + typewritten sheets)
    const cup = buildCoffeeCup1950s(softGlowTex, registerAgeable, steamWisps, 0.94, 0.742, 0.92);
    group.add(cup.group);
    coffeeCups.push(cup);

    // Small 1950s amber glass ashtray with delicate cigarette smoke wisp in 1956 -> cold ash in 2056
    const ashtrayGroup = new THREE.Group();
    ashtrayGroup.position.set(0.68, 0.742, 0.96);
    const ashGlassMat = registerAgeable(
      new THREE.MeshStandardMaterial({
        color: 0x9c5b22,
        roughness: 0.22,
        metalness: 0.12,
        transparent: true,
        opacity: 0.86,
      }),
    );
    const ashRim = new THREE.Mesh(new THREE.CylinderGeometry(0.068, 0.056, 0.026, 8), ashGlassMat);
    ashRim.position.y = 0.013;
    const ashBed = new THREE.Mesh(
      new THREE.CircleGeometry(0.048, 10),
      new THREE.MeshStandardMaterial({ color: 0x6c6e72, roughness: 0.96 }),
    );
    ashBed.rotation.x = -Math.PI / 2;
    ashBed.position.y = 0.022;
    const cigStub = new THREE.Mesh(
      new THREE.CylinderGeometry(0.006, 0.006, 0.058, 6),
      new THREE.MeshStandardMaterial({ color: 0xebe4d4, roughness: 0.9 }),
    );
    cigStub.rotation.z = Math.PI / 2 - 0.14;
    cigStub.rotation.y = 0.4;
    cigStub.position.set(0.016, 0.028, 0.008);
    ashtrayGroup.add(ashRim, ashBed, cigStub);
    group.add(ashtrayGroup);

    for (let i = 0; i < 3; i++) {
      const sm = new THREE.SpriteMaterial({
        map: softGlowTex,
        color: 0xd9dce2,
        transparent: true,
        opacity: 0.18,
        depthWrite: false,
      });
      const sp = new THREE.Sprite(sm);
      ashtrayGroup.add(sp);
      steamWisps.push({
        sprite: sp,
        baseX: -0.01,
        baseY: 0.04,
        baseZ: 0.0,
        phase: i / 3 + 0.4,
        riseHeight: 0.44,
        baseScale: 0.075,
      });
    }

    // Stack of typewritten manuscript sheets on left side of study desk
    const pageTex = createTypewrittenTexture(maxAnisotropy);
    const pageMat = registerAgeable(
      new THREE.MeshStandardMaterial({ map: pageTex, roughness: 0.9 }),
    );
    for (let i = 0; i < 3; i++) {
      const sh = new THREE.Mesh(new THREE.BoxGeometry(0.24, 0.004, 0.31), pageMat);
      sh.position.set(-0.56 + i * 0.014, 0.744 + i * 0.005, 0.96 - i * 0.01);
      sh.rotation.y = -0.18 + i * 0.11;
      group.add(sh);
    }

    // 4. Pair of 1950s leather house slippers resting beneath the study desk
    const deskShoes = buildSlippersPair1950s(registerAgeable, 'leather_study');
    deskShoes.group.position.set(0.24, 0.018, 1.56);
    deskShoes.group.rotation.y = Math.PI;
    group.add(deskShoes.group);
    slipperPairs.push({
      ...deskShoes,
      displacedOffset: { lx: -0.08, lz: 0.05, lry: 0.38, rx: 0.13, rz: -0.06, rry: -0.52 },
    });
    registerMemoryNode({
      id: 'study_desk_shoes',
      x: 0.24,
      y: 0.16,
      z: 1.56,
      radius: 1.55,
      kind: 'radio',
    });

    // 5. Uncollected letters under the East double exit door (2056 only)
    const letters = buildUncollectedLetters();
    letters.position.set(5.74, 0.015, -1.65);
    letters.rotation.y = -Math.PI / 2;
    group.add(letters);
    futureOnlyGroups.push(letters);
    domesticCuriosityPoints.push({ x: 5.2, z: -1.65, radius: 1.3 });
  }

  // ==========================================================================
  // STANZA 3: LA CUCINA (1956 moka & radio <-> 2056 stopped in Ottobre 1958)
  // ==========================================================================
  if (roomId === 'room3') {
    // 1. Classic Octagonal Italian Aluminum Moka Pot on the stove's right burner!
    const mokaGroup = new THREE.Group();
    mokaGroup.position.set(-3.84, 0.942, -4.44);
    const aluMat = registerAgeable(
      new THREE.MeshStandardMaterial({ color: 0xd0d4d8, roughness: 0.28, metalness: 0.86 }),
    );
    const bakeliteMat = registerAgeable(
      new THREE.MeshStandardMaterial({ color: 0x1e1917, roughness: 0.42, metalness: 0.08 }),
    );
    const mokaBoiler = new THREE.Mesh(new THREE.CylinderGeometry(0.058, 0.078, 0.105, 8), aluMat);
    mokaBoiler.position.y = 0.052;
    mokaBoiler.castShadow = true;
    const mokaWaist = new THREE.Mesh(new THREE.CylinderGeometry(0.052, 0.058, 0.022, 8), aluMat);
    mokaWaist.position.y = 0.112;
    const mokaTop = new THREE.Mesh(new THREE.CylinderGeometry(0.072, 0.052, 0.115, 8), aluMat);
    mokaTop.position.y = 0.18;
    mokaTop.castShadow = true;
    const mokaLid = new THREE.Mesh(new THREE.ConeGeometry(0.072, 0.036, 8), aluMat);
    mokaLid.position.y = 0.254;
    const mokaKnob = new THREE.Mesh(new THREE.CylinderGeometry(0.014, 0.012, 0.028, 8), bakeliteMat);
    mokaKnob.position.y = 0.28;
    const mokaHandle = new THREE.Mesh(new THREE.TorusGeometry(0.044, 0.01, 6, 10, Math.PI), bakeliteMat);
    mokaHandle.rotation.z = -Math.PI / 2;
    mokaHandle.position.set(0.068, 0.18, 0);
    mokaGroup.add(mokaBoiler, mokaWaist, mokaTop, mokaLid, mokaKnob, mokaHandle);
    group.add(mokaGroup);

    for (let i = 0; i < 3; i++) {
      const sm = new THREE.SpriteMaterial({
        map: softGlowTex,
        color: 0xf7f2ea,
        transparent: true,
        opacity: 0.24,
        depthWrite: false,
      });
      const sp = new THREE.Sprite(sm);
      mokaGroup.add(sp);
      steamWisps.push({
        sprite: sp,
        baseX: -0.02,
        baseY: 0.28,
        baseZ: 0,
        phase: i / 3 + 0.18,
        riseHeight: 0.42,
        baseScale: 0.11,
      });
    }
    registerMemoryNode({
      id: 'kitchen_moka',
      x: -3.84,
      y: 1.04,
      z: -4.15,
      radius: 1.65,
      kind: 'domestic',
    });

    // 2. Compact 1950s Mint/Cream Kitchen Radio perched cleanly in view on the NE sideboard
    const kitchenRadio = buildTubeRadio1950s(maxAnisotropy, registerAgeable, 'mint_kitchen');
    kitchenRadio.group.position.set(1.52, 0.802, -4.34);
    kitchenRadio.group.rotation.y = -0.18;
    group.add(kitchenRadio.group);
    radios.push(kitchenRadio);
    domesticCuriosityPoints.push({ x: 1.52, z: -3.72, radius: 1.3 });
    registerMemoryNode({
      id: 'kitchen_radio',
      x: 1.52,
      y: 0.92,
      z: -4.2,
      radius: 1.75,
      kind: 'radio',
    });

    // 3. Checked Cotton Dish Towel (`canovaccio`) draped neatly over the prep table's front-right edge
    const towelMat = registerAgeable(
      new THREE.MeshStandardMaterial({
        map: createGinghamTexture(maxAnisotropy),
        roughness: 0.92,
      }),
    );
    const towelTop = new THREE.Mesh(new THREE.BoxGeometry(0.42, 0.012, 0.34), towelMat);
    towelTop.position.set(-1.12, 0.766, 1.56);
    const towelDrop = new THREE.Mesh(new THREE.BoxGeometry(0.42, 0.34, 0.016), towelMat);
    towelDrop.position.set(-1.12, 0.59, 1.735);
    towelDrop.rotation.x = 0.06;
    towelDrop.castShadow = true;
    group.add(towelTop, towelDrop);

    // 4. Readable Wall Calendar on North Kitchen Wall (1956 <-> yellowed Ottobre 1958)
    const cal = buildWallCalendar(maxAnisotropy);
    cal.group.position.set(-2.55, 2.18, -5.11);
    group.add(cal.group);
    calendars.push(cal);
    registerMemoryNode({
      id: 'kitchen_calendar',
      x: -2.55,
      y: 1.35,
      z: -4.55,
      radius: 1.85,
      kind: 'laughter',
    });

    // 5. Frosted Transom Glass above the North Main Kitchen Door (soft passing human shadow in 1956!)
    const transom = buildFrostedGlassShadowPanel(1.36, 0.68, false);
    transom.group.position.set(-1.15, 2.94, -5.11);
    group.add(transom.group);
    shadowPanels.push(transom.handle);

    // 6. Uncollected letters slipped beneath the barricaded main North door (2056 only!)
    const letters = buildUncollectedLetters();
    letters.position.set(-1.15, 0.015, -4.46);
    group.add(letters);
    futureOnlyGroups.push(letters);
    domesticCuriosityPoints.push({ x: -1.15, z: -4.1, radius: 1.3 });
  }

  // ==========================================================================
  // STANZA 4: LA SALA DA MUSICA (1956 warm salon <-> 2056 stopped Ottobre 1958)
  // ==========================================================================
  if (roomId === 'room4') {
    // 1. Readable Wall Calendar on North-West wall (SETTEMBRE 1956 <-> yellowed OTTOBRE 1958)
    const cal = buildWallCalendar(maxAnisotropy);
    cal.group.position.set(-5.05, 2.28, -5.11);
    group.add(cal.group);
    calendars.push(cal);

    // 2. Frosted-Glass Interior Hallway Door on North-West wall bay (soft moving human shadow in 1956!)
    const shadowDoor = buildFrostedGlassShadowPanel(1.06, 1.92, true);
    shadowDoor.group.position.set(-6.19, 1.98, -3.72);
    shadowDoor.group.rotation.y = Math.PI / 2;
    group.add(shadowDoor.group);
    shadowPanels.push(shadowDoor.handle);

    // 3. 1950s Velvet Slippers beside the grand piano pedals (neat in 1956 -> askew in 2056 + distant piano memory chord!)
    const pedalSlippers = buildSlippersPair1950s(registerAgeable, 'plaid_felt');
    pedalSlippers.group.position.set(-2.35, 0.018, 0.56);
    pedalSlippers.group.rotation.y = Math.PI * 0.92;
    group.add(pedalSlippers.group);
    slipperPairs.push({
      ...pedalSlippers,
      displacedOffset: { lx: -0.09, lz: 0.08, lry: 0.44, rx: 0.14, rz: -0.05, rry: -0.58 },
    });
    registerMemoryNode({
      id: 'music_pedal_slippers',
      x: -2.35,
      y: 0.14,
      z: 0.56,
      radius: 1.48,
      kind: 'piano',
    });

    // 4. Dead 1950s Turntable Memory Fragment in 2056 (~1.5s distant 1956 piano chord echo!)
    registerMemoryNode({
      id: 'music_dead_turntable',
      x: -5.20,
      y: 0.88,
      z: 2.55,
      radius: 1.85,
      kind: 'piano',
    });

    // 5. Uncollected 1958 yellowed letters slipped under the East exit double door (2056 only)
    const letters = buildUncollectedLetters();
    letters.position.set(5.72, 0.015, -0.85);
    letters.rotation.y = -Math.PI / 2;
    group.add(letters);
    futureOnlyGroups.push(letters);
    domesticCuriosityPoints.push({ x: 5.15, z: -0.85, radius: 1.35 });
  }

  // ==========================================================================
  // RUNTIME ANIMATION STATE (shadow drift, human reaction, 2056 memory echoes)
  // ==========================================================================
  let shadowReactionTimer = 0;
  let shadowPosX = 0;
  let shadowTargetX = 0;
  let shadowVisibility = 0;
  let nextAmbientPassTimer = 3.5;
  let ambientPassDir = 1;
  let globalMemoryCooldown = 0;
  let domesticCuriosityCooldown = 0;

  const triggerHumanAttention = () => {
    shadowReactionTimer = 3.2;
    shadowTargetX = (Math.random() - 0.5) * 0.22;
  };

  const reset = () => {
    shadowReactionTimer = 0;
    shadowPosX = 0;
    shadowTargetX = 0;
    shadowVisibility = 0;
    nextAmbientPassTimer = 3.5;
    globalMemoryCooldown = 0;
    domesticCuriosityCooldown = 0;
    for (const mv of memoryVisuals) {
      mv.activeTimer = 0;
      mv.cooldownTimer = 0;
      mv.haloMat.opacity = 0;
      mv.motes.forEach((m) => {
        (m.material as THREE.SpriteMaterial).opacity = 0;
      });
    }
  };

  const update = (
    timelineBlend: number,
    elapsed: number,
    dt: number,
    activeCatId: 'sol' | 'nyx',
    catX: number,
    catY: number,
    catZ: number,
    catSpeed: number,
    inLobby: boolean,
  ): EraPropsUpdateResult => {
    const b = timelineBlend;
    const isPast = b < 0.5;
    const warmFactor = Math.max(0, 1 - b * 1.15);
    const futureFactor = THREE.MathUtils.smoothstep(b, 0.25, 0.92);

    // 1. Radios: warm glowing amber tuning dial in 1956 -> cold, dark, dusty in 2056
    for (const r of radios) {
      r.dialMat.emissiveIntensity = warmFactor * (1.28 + Math.sin(elapsed * 3.1) * 0.08);
      r.dialMat.color.setHex(isPast ? 0xffe4b2 : 0x5d5c58);
      r.radioGlow.intensity = warmFactor * 0.82;
      r.dustFilmMat.opacity = futureFactor * 0.42;
    }

    // 2. Wall Calendars: crisp 1956 <-> yellowed Ottobre 1958 stopped forever
    for (const cal of calendars) {
      cal.page1956.visible = isPast;
      cal.page1958.visible = !isPast;
    }

    // 3. Coffee Cups: hot glossy coffee + wisps in 1956 <-> dried dark stain ring in 2056
    for (const c of coffeeCups) {
      c.hotCoffee.visible = isPast;
      c.driedRing.visible = !isPast;
    }

    // 4. Slippers / Shoes: neat parallel pair in 1956 <-> left askew in 2056 as if owner vanished abruptly
    for (const sp of slipperPairs) {
      const t = futureFactor;
      sp.leftSlipper.position.set(-0.085 + sp.displacedOffset.lx * t, 0, sp.displacedOffset.lz * t);
      sp.leftSlipper.rotation.y = sp.displacedOffset.lry * t;
      sp.rightSlipper.position.set(
        0.085 + sp.displacedOffset.rx * t,
        0,
        0.015 + sp.displacedOffset.rz * t,
      );
      sp.rightSlipper.rotation.y = sp.displacedOffset.rry * t;
    }

    // 5. Past-only (kibble) & Future-only (uncollected letters under door) + Bowl dust
    for (const g of pastOnlyGroups) g.visible = isPast;
    for (const g of futureOnlyGroups) g.visible = !isPast;
    for (const dm of dustOverlayMats) dm.opacity = futureFactor * 0.65;

    // 6. Gentle rising steam / smoke wisps (1956 only!)
    for (const s of steamWisps) {
      s.sprite.visible = warmFactor > 0.14;
      if (s.sprite.visible) {
        const t = (elapsed * 0.34 + s.phase) % 1;
        s.sprite.position.set(
          s.baseX + Math.sin(elapsed * 2.1 + s.phase * 6.0) * 0.032 * t,
          s.baseY + t * s.riseHeight,
          s.baseZ + Math.cos(elapsed * 1.7 + s.phase * 5.0) * 0.025 * t,
        );
        const sc = s.baseScale * (0.65 + t * 1.35);
        s.sprite.scale.set(sc, sc, 1);
        (s.sprite.material as THREE.SpriteMaterial).opacity =
          Math.sin(t * Math.PI) * 0.25 * warmFactor;
      }
    }

    // 7. Frosted-Glass Human Shadow Presence (1956 ONLY — NEVER appears in 2056!)
    if (shadowReactionTimer > 0) {
      shadowReactionTimer = Math.max(0, shadowReactionTimer - dt);
    } else {
      nextAmbientPassTimer -= dt;
      if (nextAmbientPassTimer <= 0) {
        nextAmbientPassTimer = 8.5 + Math.random() * 7.5;
        ambientPassDir = -ambientPassDir;
      }
    }

    const ambientWave = Math.sin(elapsed * 0.42 + 0.9);
    const ambientVisible = ambientWave > -0.15 ? (ambientWave + 0.15) / 1.15 : 0;
    const targetVis = shadowReactionTimer > 0 ? 0.86 : 0.16 + ambientVisible * 0.56;
    const targetX =
      shadowReactionTimer > 0
        ? shadowTargetX + Math.sin(elapsed * 2.2) * 0.04
        : Math.cos(elapsed * 0.28) * ambientPassDir;

    shadowVisibility = THREE.MathUtils.damp(shadowVisibility, warmFactor * targetVis, 3.2, dt);
    shadowPosX = THREE.MathUtils.damp(shadowPosX, targetX, 2.2, dt);

    for (const panel of shadowPanels) {
      panel.silhouetteMesh.position.x = panel.baseX + shadowPosX * panel.travelRange;
      panel.silhouetteMat.opacity = shadowVisibility;
      panel.glassBackdropMat.color.setHex(isPast ? 0xf2c67c : 0x16243a);
      panel.glassBackdropMat.opacity = THREE.MathUtils.lerp(0.84, 0.38, b);
      if (panel.hallLight) {
        panel.hallLight.intensity = warmFactor * (0.85 + shadowVisibility * 0.25);
      }
    }

    // 8. Sol (1956) domestic curiosity near radio/newspaper/door -> subtle off-screen human reaction
    let triggeredDomesticCuriosity = false;
    if (domesticCuriosityCooldown > 0) {
      domesticCuriosityCooldown = Math.max(0, domesticCuriosityCooldown - dt);
    }
    if (!inLobby && activeCatId === 'sol' && isPast && catSpeed > 0.35 && domesticCuriosityCooldown <= 0) {
      for (const pt of domesticCuriosityPoints) {
        if (Math.hypot(catX - pt.x, catZ - pt.z) < pt.radius) {
          domesticCuriosityCooldown = 9.5;
          triggerHumanAttention();
          triggeredDomesticCuriosity = true;
          break;
        }
      }
    }

    // 9. Nyx (2056) ~1.5s Golden Sensory Memory Echoes near abandoned 1956 objects (zero popup, zero lock!)
    let triggeredMemory: { id: string; kind: MemoryFragmentKind } | null = null;
    if (globalMemoryCooldown > 0) {
      globalMemoryCooldown = Math.max(0, globalMemoryCooldown - dt);
    }

    for (const mv of memoryVisuals) {
      if (mv.cooldownTimer > 0) {
        mv.cooldownTimer = Math.max(0, mv.cooldownTimer - dt);
      }

      if (
        !inLobby &&
        activeCatId === 'nyx' &&
        !isPast &&
        mv.activeTimer <= 0 &&
        mv.cooldownTimer <= 0 &&
        globalMemoryCooldown <= 0
      ) {
        const dist = Math.hypot(catX - mv.node.x, catZ - mv.node.z);
        if (dist < mv.node.radius && Math.abs(catY - mv.node.y) < 1.8) {
          mv.activeTimer = 1.6;
          mv.cooldownTimer = 18.0;
          globalMemoryCooldown = 4.6;
          triggeredMemory = { id: mv.node.id, kind: mv.node.kind };
        }
      }

      if (mv.activeTimer > 0) {
        mv.activeTimer = Math.max(0, mv.activeTimer - dt);
        const progress = 1 - mv.activeTimer / 1.6;
        // Soft golden bell envelope fading cleanly back into the 2056 rain
        const env = Math.sin(progress * Math.PI) * futureFactor;
        mv.haloMat.opacity = env * 0.42;
        const haloScale = 0.78 + progress * 0.55;
        mv.halo.scale.set(haloScale, haloScale, 1);

        mv.motes.forEach((m, idx) => {
          const ang = elapsed * 1.4 + idx * (Math.PI / 2);
          const rad = 0.16 + progress * 0.24;
          m.position.set(
            mv.node.x + Math.cos(ang) * rad,
            mv.node.y + 0.12 + progress * 0.46 + (idx % 2) * 0.08,
            mv.node.z + Math.sin(ang) * rad,
          );
          (m.material as THREE.SpriteMaterial).opacity = env * 0.62;
        });
      } else {
        mv.haloMat.opacity = 0;
        mv.motes.forEach((m) => {
          (m.material as THREE.SpriteMaterial).opacity = 0;
        });
      }
    }

    return { triggeredMemory, triggeredDomesticCuriosity };
  };

  return {
    group,
    ageableMaterials,
    triggerHumanAttention,
    update,
    reset,
  };
}
