import * as THREE from 'three';

export interface VictorianShell {
  group: THREE.Group;
  fireplaceLight: THREE.PointLight;
  fireplaceEmbersMat: THREE.MeshStandardMaterial;
  fireplaceFlames: THREE.Object3D[];
  walnutMat: THREE.MeshStandardMaterial;
  pilasterMat: THREE.MeshStandardMaterial;
}

export interface ExitDoorRig {
  group: THREE.Group;
  update: (unlocked: boolean, timelineBlend: number, time: number, dt: number) => void;
}

/** Procedural carved walnut oak wood paneling texture for Victorian doors & wainscoting */
function createCarvedWoodTexture(): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 256;
  c.height = 512;
  const ctx = c.getContext('2d')!;
  const grad = ctx.createLinearGradient(0, 0, 256, 0);
  grad.addColorStop(0, '#2a180f');
  grad.addColorStop(0.5, '#3b2216');
  grad.addColorStop(1, '#24140c');
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, 256, 512);

  ctx.strokeStyle = 'rgba(12, 6, 3, 0.35)';
  ctx.lineWidth = 1;
  for (let x = 4; x < 256; x += 6) {
    ctx.beginPath();
    ctx.moveTo(x, 0);
    ctx.bezierCurveTo(x + 3, 170, x - 3, 340, x, 512);
    ctx.stroke();
  }

  const panels = [
    [28, 34, 200, 195],
    [28, 265, 200, 205],
  ];
  for (const [px, py, pw, ph] of panels) {
    ctx.fillStyle = 'rgba(10, 5, 2, 0.45)';
    ctx.fillRect(px, py, pw, ph);
    ctx.strokeStyle = '#5a3824';
    ctx.lineWidth = 5;
    ctx.strokeRect(px + 6, py + 6, pw - 12, ph - 12);
    ctx.strokeStyle = 'rgba(15, 8, 4, 0.8)';
    ctx.lineWidth = 3;
    ctx.strokeRect(px + 14, py + 14, pw - 28, ph - 28);
  }

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}

/**
 * Handcrafted cutaway Victorian Parlor diorama shell:
 * - Full-height sculpted wainscoting, pilasters, blind arches & cornice on North (-Z) and West (-X) walls
 * - Sculpted Victorian fireplace hearth on the West wall (blazing warm amber in 1920, cold shadowed ash in 2022)
 * - Low dark walnut cutaway plinth curbs on South (+Z) and East (+X) + architectural diorama base skirt
 *   so the semi-isometric 3/4 camera ALWAYS has an unobstructed, miniature-diorama view inside the parlor.
 * - Zero neon strips, zero sci-fi elements, zero ceiling slab blocking the elevated view.
 */
export function buildVictorianDioramaShell(
  width: number,
  depth: number,
  glowTex: THREE.CanvasTexture,
): VictorianShell {
  const group = new THREE.Group();
  const hw = width / 2;
  const hd = depth / 2;
  const wallH = 4.15;

  const walnutMat = new THREE.MeshStandardMaterial({
    color: 0x261710,
    roughness: 0.62,
    metalness: 0.08,
  });
  const darkBaseMat = new THREE.MeshStandardMaterial({
    color: 0x120c09,
    roughness: 0.78,
    metalness: 0.06,
  });
  const pilasterMat = new THREE.MeshStandardMaterial({
    color: 0x352b24,
    roughness: 0.8,
    metalness: 0.08,
  });
  const antiqueBrassMat = new THREE.MeshStandardMaterial({
    color: 0x8f6b36,
    roughness: 0.36,
    metalness: 0.82,
  });
  const stoneMat = new THREE.MeshStandardMaterial({
    color: 0x2c2623,
    roughness: 0.88,
    metalness: 0.05,
  });

  // 1. Museum Diorama Base Plinth Skirt beneath the floor slab
  const plinthSlab = new THREE.Mesh(
    new THREE.BoxGeometry(width + 1.12, 0.56, depth + 1.12),
    darkBaseMat,
  );
  plinthSlab.position.set(0, -0.29, 0);
  plinthSlab.receiveShadow = true;
  group.add(plinthSlab);

  const plinthTrim = new THREE.Mesh(
    new THREE.BoxGeometry(width + 1.24, 0.075, depth + 1.24),
    walnutMat,
  );
  plinthTrim.position.set(0, -0.04, 0);
  group.add(plinthTrim);

  // 2. Full-height West Wall Trim, Wainscoting, Chair Rail, Pilasters & Arches
  const westRun = new THREE.Group();
  westRun.position.set(-hw + 0.05, 0, 0);
  westRun.rotation.y = Math.PI / 2;

  const dadoW = new THREE.Mesh(new THREE.BoxGeometry(depth - 0.3, 1.08, 0.1), walnutMat);
  dadoW.position.y = 0.54;
  dadoW.receiveShadow = true;
  westRun.add(dadoW);

  const railW = new THREE.Mesh(new THREE.BoxGeometry(depth - 0.24, 0.09, 0.16), walnutMat);
  railW.position.y = 1.12;
  railW.castShadow = true;
  westRun.add(railW);

  const brassBeadW = new THREE.Mesh(
    new THREE.BoxGeometry(depth - 0.26, 0.025, 0.17),
    antiqueBrassMat,
  );
  brassBeadW.position.y = 1.17;
  westRun.add(brassBeadW);

  const corniceW = new THREE.Mesh(new THREE.BoxGeometry(depth + 0.12, 0.24, 0.28), walnutMat);
  corniceW.position.y = wallH - 0.12;
  westRun.add(corniceW);

  const westBays = 4;
  for (let i = 0; i <= westBays; i++) {
    const px = -(depth - 0.3) / 2 + (i / westBays) * (depth - 0.3);
    const pil = new THREE.Mesh(new THREE.BoxGeometry(0.32, wallH, 0.24), pilasterMat);
    pil.position.set(px, wallH / 2, 0.08);
    pil.castShadow = true;
    pil.receiveShadow = true;
    westRun.add(pil);

    const plinth = new THREE.Mesh(new THREE.BoxGeometry(0.42, 0.32, 0.3), walnutMat);
    plinth.position.set(px, 0.16, 0.08);
    const cap = new THREE.Mesh(new THREE.BoxGeometry(0.44, 0.2, 0.32), walnutMat);
    cap.position.set(px, wallH - 0.24, 0.09);
    westRun.add(plinth, cap);

    if (i < westBays) {
      const bayW = (depth - 0.3) / westBays;
      const arch = new THREE.Mesh(
        new THREE.TorusGeometry(bayW * 0.42, 0.05, 8, 20, Math.PI),
        walnutMat,
      );
      arch.position.set(px + bayW / 2, 2.75, 0.08);
      westRun.add(arch);
    }
  }
  group.add(westRun);

  // 3. Full-height North Wall Cornice & Flanking Pilasters (leaving window bays & double doors unobstructed)
  const northCornice = new THREE.Mesh(new THREE.BoxGeometry(width + 0.5, 0.26, 0.3), walnutMat);
  northCornice.position.set(0, wallH - 0.13, -hd + 0.1);
  group.add(northCornice);

  const northDadoLeft = new THREE.Mesh(new THREE.BoxGeometry(4.9, 1.02, 0.1), walnutMat);
  northDadoLeft.position.set(-hw + 2.45, 0.51, -hd + 0.05);
  const northDadoRight = new THREE.Mesh(new THREE.BoxGeometry(4.9, 1.02, 0.1), walnutMat);
  northDadoRight.position.set(hw - 2.45, 0.51, -hd + 0.05);
  group.add(northDadoLeft, northDadoRight);

  [-hw + 0.3, -2.25, 2.25, hw - 0.3].forEach((px) => {
    const pil = new THREE.Mesh(new THREE.BoxGeometry(0.32, wallH, 0.24), pilasterMat);
    pil.position.set(px, wallH / 2, -hd + 0.1);
    pil.castShadow = true;
    pil.receiveShadow = true;
    group.add(pil);
  });

  // 4. Low Beveled Cutaway Wainscot Curbs along South (+Z) and East (+X) edges
  const southCurb = new THREE.Mesh(new THREE.BoxGeometry(width + 0.65, 0.28, 0.34), walnutMat);
  southCurb.position.set(0, 0.14, hd + 0.17);
  southCurb.receiveShadow = true;
  const southCap = new THREE.Mesh(new THREE.BoxGeometry(width + 0.72, 0.06, 0.4), pilasterMat);
  southCap.position.set(0, 0.3, hd + 0.17);
  group.add(southCurb, southCap);

  const eastCurb = new THREE.Mesh(new THREE.BoxGeometry(0.34, 0.28, depth + 0.55), walnutMat);
  eastCurb.position.set(hw + 0.17, 0.14, 0);
  eastCurb.receiveShadow = true;
  const eastCap = new THREE.Mesh(new THREE.BoxGeometry(0.4, 0.06, depth + 0.62), pilasterMat);
  eastCap.position.set(hw + 0.17, 0.3, 0);
  group.add(eastCurb, eastCap);

  // Subtle brass floor perimeter parquet inlay (matte antique brass, zero neon)
  const inset = 1.05;
  const strips: [number, number, number, number][] = [
    [0, -hd + inset, width - inset * 2, 0.06],
    [0, hd - inset, width - inset * 2, 0.06],
    [-hw + inset, 0, 0.06, depth - inset * 2],
    [hw - inset, 0, 0.06, depth - inset * 2],
  ];
  for (const [sx, sz, sw, sd] of strips) {
    const m = new THREE.Mesh(
      new THREE.PlaneGeometry(sw, sd),
      new THREE.MeshStandardMaterial({
        color: 0x6b4d28,
        roughness: 0.44,
        metalness: 0.68,
        polygonOffset: true,
        polygonOffsetFactor: -1,
      }),
    );
    m.rotation.x = -Math.PI / 2;
    m.position.set(sx, 0.012, sz);
    group.add(m);
  }

  // 5. Sculpted Victorian Carved Hearth & Fireplace on the West Wall (z = 1.65)
  const fireplace = new THREE.Group();
  fireplace.position.set(-hw + 0.34, 0, 1.65);
  fireplace.rotation.y = Math.PI / 2;

  // Stone hearth slab
  const hearth = new THREE.Mesh(new THREE.BoxGeometry(2.35, 0.1, 0.92), stoneMat);
  hearth.position.set(0, 0.05, 0.18);
  hearth.receiveShadow = true;
  fireplace.add(hearth);

  // Carved firebox surround & pilasters
  [-0.78, 0.78].forEach((sx) => {
    const leg = new THREE.Mesh(new THREE.BoxGeometry(0.38, 1.38, 0.52), walnutMat);
    leg.position.set(sx, 0.74, -0.02);
    leg.castShadow = true;
    leg.receiveShadow = true;
    fireplace.add(leg);
  });
  const breast = new THREE.Mesh(new THREE.BoxGeometry(1.96, 0.34, 0.52), walnutMat);
  breast.position.set(0, 1.36, -0.02);
  breast.castShadow = true;
  fireplace.add(breast);

  const mantleShelf = new THREE.Mesh(new THREE.BoxGeometry(2.24, 0.14, 0.66), walnutMat);
  mantleShelf.position.set(0, 1.58, 0.04);
  mantleShelf.castShadow = true;
  fireplace.add(mantleShelf);

  // Chimney breast rising gracefully up the West wall
  const chimney = new THREE.Mesh(new THREE.BoxGeometry(1.72, 2.48, 0.36), pilasterMat);
  chimney.position.set(0, 2.88, -0.1);
  chimney.receiveShadow = true;
  fireplace.add(chimney);

  // Dark soot firebox interior
  const fireboxBack = new THREE.Mesh(
    new THREE.BoxGeometry(1.22, 1.12, 0.24),
    new THREE.MeshStandardMaterial({ color: 0x0f0b09, roughness: 0.95 }),
  );
  fireboxBack.position.set(0, 0.66, -0.18);
  fireplace.add(fireboxBack);

  // Charred logs & glowing embers bed (glows warm amber in 1920, cools to dark ash in 2022!)
  const fireplaceEmbersMat = new THREE.MeshStandardMaterial({
    color: 0x3a1c10,
    emissive: 0xff6e1a,
    emissiveIntensity: 1.5,
    roughness: 0.82,
  });
  const logMat = new THREE.MeshStandardMaterial({ color: 0x26160e, roughness: 0.92 });
  const emberBed = new THREE.Mesh(new THREE.BoxGeometry(0.86, 0.12, 0.34), fireplaceEmbersMat);
  emberBed.position.set(0, 0.16, -0.04);
  fireplace.add(emberBed);

  [-0.18, 0.18].forEach((lx, idx) => {
    const log = new THREE.Mesh(new THREE.CylinderGeometry(0.06, 0.07, 0.68, 8), logMat);
    log.rotation.z = Math.PI / 2 + (idx === 0 ? 0.14 : -0.18);
    log.rotation.y = idx === 0 ? 0.22 : -0.25;
    log.position.set(lx * 0.4, 0.25, -0.02);
    fireplace.add(log);
  });

  // Soft hearth flames (visible in 1920, gently extinguished in 2022)
  const fireplaceFlames: THREE.Object3D[] = [];
  const flameMat = new THREE.MeshBasicMaterial({
    color: 0xffc66d,
    transparent: true,
    opacity: 0.88,
  });
  [-0.22, 0, 0.22].forEach((fx, idx) => {
    const f = new THREE.Mesh(new THREE.ConeGeometry(0.09, 0.34 + (idx === 1 ? 0.12 : 0), 7), flameMat);
    f.position.set(fx, 0.42, -0.03);
    fireplace.add(f);
    fireplaceFlames.push(f);
  });

  const fireHalo = new THREE.Sprite(
    new THREE.SpriteMaterial({
      map: glowTex,
      color: 0xff8f2b,
      transparent: true,
      opacity: 0.48,
      blending: THREE.AdditiveBlending,
      depthWrite: false,
    }),
  );
  fireHalo.position.set(0, 0.48, 0.06);
  fireHalo.scale.set(1.25, 0.95, 1);
  fireplace.add(fireHalo);
  fireplaceFlames.push(fireHalo);

  // Warm amber fireplace point light (animated smoothly between 1920 warm hearth and 2022 extinguished hearth)
  const fireplaceLight = new THREE.PointLight(0xff9234, 4.8, 12.5, 1.55);
  fireplaceLight.position.set(0, 0.85, 0.78);
  fireplace.add(fireplaceLight);

  group.add(fireplace);

  return { group, fireplaceLight, fireplaceEmbersMat, fireplaceFlames, walnutMat, pilasterMat };
}

/** Soft feathered warm threshold light gradient spilling out from the open doorway onto the parquet */
function createThresholdLightTexture(): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 256;
  c.height = 256;
  const ctx = c.getContext('2d')!;
  ctx.clearRect(0, 0, 256, 256);

  // Warm feathered fan emanating from top-center (door sill at v=0) fading smoothly into the parquet
  const grad = ctx.createRadialGradient(128, 18, 10, 128, 52, 215);
  grad.addColorStop(0.0, 'rgba(255, 240, 198, 0.92)');
  grad.addColorStop(0.24, 'rgba(255, 216, 146, 0.56)');
  grad.addColorStop(0.55, 'rgba(245, 182, 98, 0.20)');
  grad.addColorStop(0.82, 'rgba(220, 148, 68, 0.05)');
  grad.addColorStop(1.0, 'rgba(200, 125, 50, 0.0)');
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, 256, 256);

  // Soft horizontal edge fade so the light pool never shows rectangular edges
  ctx.globalCompositeOperation = 'destination-in';
  const sideMask = ctx.createLinearGradient(0, 0, 256, 0);
  sideMask.addColorStop(0.0, 'rgba(255,255,255,0)');
  sideMask.addColorStop(0.18, 'rgba(255,255,255,1)');
  sideMask.addColorStop(0.82, 'rgba(255,255,255,1)');
  sideMask.addColorStop(1.0, 'rgba(255,255,255,0)');
  ctx.fillStyle = sideMask;
  ctx.fillRect(0, 0, 256, 256);

  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}

/**
 * Grounded Carved Victorian Oak Double Doors flush into the North wall.
 * When unlocked, warm golden light spills softly from the threshold onto the parquet
 * accompanied by slow-drifting golden motes.
 */
export function buildVictorianExitDoor(
  doorX: number,
  northWallZ: number,
  glowTex: THREE.CanvasTexture,
): ExitDoorRig {
  const group = new THREE.Group();

  const doorAnchor = new THREE.Group();
  doorAnchor.position.set(doorX, 0, northWallZ + 0.12);
  group.add(doorAnchor);

  const frameMat = new THREE.MeshStandardMaterial({
    color: 0x261710,
    roughness: 0.66,
    metalness: 0.12,
  });
  const brassMat = new THREE.MeshStandardMaterial({
    color: 0xa67c3c,
    roughness: 0.32,
    metalness: 0.84,
  });
  const ironMat = new THREE.MeshStandardMaterial({
    color: 0x1e1b1a,
    roughness: 0.48,
    metalness: 0.8,
  });

  const doorW = 2.05;
  const doorH = 2.85;

  // Carved surround jambs & header pediment
  [-doorW / 2 - 0.2, doorW / 2 + 0.2].forEach((jx) => {
    const jamb = new THREE.Mesh(new THREE.BoxGeometry(0.4, doorH + 0.28, 0.38), frameMat);
    jamb.position.set(jx, (doorH + 0.28) / 2, 0.08);
    jamb.castShadow = true;
    jamb.receiveShadow = true;
    doorAnchor.add(jamb);
  });

  const lintel = new THREE.Mesh(new THREE.BoxGeometry(doorW + 0.9, 0.42, 0.44), frameMat);
  lintel.position.set(0, doorH + 0.22, 0.1);
  lintel.castShadow = true;
  doorAnchor.add(lintel);

  const archTrim = new THREE.Mesh(
    new THREE.TorusGeometry(doorW * 0.54, 0.08, 10, 26, Math.PI),
    frameMat,
  );
  archTrim.position.set(0, doorH - 0.06, 0.22);
  doorAnchor.add(archTrim);

  // Soft warm golden sanctuary glow behind the open double doors
  const corridorMat = new THREE.MeshBasicMaterial({
    color: 0xffe2aa,
    transparent: true,
    opacity: 0.06,
  });
  const corridorBackdrop = new THREE.Mesh(
    new THREE.PlaneGeometry(doorW - 0.06, doorH - 0.06),
    corridorMat,
  );
  corridorBackdrop.position.set(0, doorH / 2, -0.05);
  doorAnchor.add(corridorBackdrop);

  // Flanking antique brass wall sconces (natural candlelight in 1920, dim unlit glass in 2022)
  const sconceGlassMat = new THREE.MeshStandardMaterial({
    color: 0xffd28a,
    emissive: 0xff9d3b,
    emissiveIntensity: 1.15,
    roughness: 0.25,
  });
  [-doorW / 2 - 0.24, doorW / 2 + 0.24].forEach((sx) => {
    const bracket = new THREE.Mesh(new THREE.BoxGeometry(0.12, 0.28, 0.18), ironMat);
    bracket.position.set(sx, 2.0, 0.28);
    const bulb = new THREE.Mesh(new THREE.CylinderGeometry(0.06, 0.05, 0.2, 10), sconceGlassMat);
    bulb.position.set(sx, 2.18, 0.32);
    doorAnchor.add(bracket, bulb);
  });

  // Physical carved brass deadbolt bar above meeting seam (slides away when unlocked)
  const boltBar = new THREE.Mesh(new THREE.BoxGeometry(0.56, 0.08, 0.07), brassMat);
  boltBar.position.set(0, 1.56, 0.2);
  doorAnchor.add(boltBar);

  // Carved oak double door leaves
  const leafW = doorW / 2 - 0.02;
  const woodTex = createCarvedWoodTexture();
  const leafMat = new THREE.MeshStandardMaterial({
    color: 0xffffff,
    map: woodTex,
    roughness: 0.66,
    metalness: 0.1,
  });

  const leftPivot = new THREE.Group();
  leftPivot.position.set(-doorW / 2, 0, 0.08);
  const rightPivot = new THREE.Group();
  rightPivot.position.set(doorW / 2, 0, 0.08);

  const buildLeaf = (side: -1 | 1) => {
    const g = new THREE.Group();
    const slab = new THREE.Mesh(new THREE.BoxGeometry(leafW, doorH, 0.14), leafMat);
    slab.position.set(side === -1 ? leafW / 2 : -leafW / 2, doorH / 2, 0);
    slab.castShadow = true;
    slab.receiveShadow = true;
    g.add(slab);

    const handleX = side === -1 ? leafW - 0.16 : -(leafW - 0.16);
    const ring = new THREE.Mesh(new THREE.TorusGeometry(0.08, 0.017, 8, 16), brassMat);
    ring.position.set(handleX, 1.24, 0.09);

    const strapTop = new THREE.Mesh(new THREE.BoxGeometry(leafW * 0.82, 0.055, 0.155), ironMat);
    strapTop.position.set(side === -1 ? leafW / 2 : -leafW / 2, 2.3, 0);
    const strapBot = strapTop.clone();
    strapBot.position.y = 0.52;

    g.add(ring, strapTop, strapBot);
    return g;
  };

  leftPivot.add(buildLeaf(-1));
  rightPivot.add(buildLeaf(1));
  doorAnchor.add(leftPivot, rightPivot);

  // Woven faded burgundy entry runner rug (harmonizes with lighter central carpet)
  const runner = new THREE.Mesh(
    new THREE.PlaneGeometry(doorW + 0.16, 1.45),
    new THREE.MeshStandardMaterial({
      color: 0x76363c,
      roughness: 0.94,
      polygonOffset: true,
      polygonOffsetFactor: -1,
    }),
  );
  runner.rotation.x = -Math.PI / 2;
  runner.position.set(doorX, 0.015, northWallZ + 0.85);
  runner.receiveShadow = true;
  group.add(runner);

  // Soft warm golden light wash spilling smoothly from the open threshold onto the parquet
  const thresholdTex = createThresholdLightTexture();
  const spillMat = new THREE.MeshBasicMaterial({
    map: thresholdTex,
    color: 0xffdf9e,
    transparent: true,
    opacity: 0,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
    polygonOffset: true,
    polygonOffsetFactor: -2,
  });
  const spillMesh = new THREE.Mesh(new THREE.PlaneGeometry(3.35, 3.05), spillMat);
  spillMesh.rotation.x = -Math.PI / 2;
  spillMesh.position.set(doorX, 0.024, northWallZ + 1.56);
  group.add(spillMesh);

  // Soft slanted warm threshold light veil filtering out of the open doorway
  const veilMat = new THREE.MeshBasicMaterial({
    map: thresholdTex,
    color: 0xffe4ad,
    transparent: true,
    opacity: 0,
    blending: THREE.AdditiveBlending,
    side: THREE.DoubleSide,
    depthWrite: false,
  });
  const veilMesh = new THREE.Mesh(new THREE.PlaneGeometry(2.35, 2.65), veilMat);
  veilMesh.position.set(doorX, 1.15, northWallZ + 0.86);
  veilMesh.rotation.x = -0.58;
  group.add(veilMesh);

  // 14 delicate slow-floating golden motes drifting lazily from the open threshold
  interface DoorMote {
    sprite: THREE.Sprite;
    mat: THREE.SpriteMaterial;
    baseX: number;
    baseZ: number;
    phase: number;
    speed: number;
    swayAmp: number;
    baseScale: number;
  }
  const motes: DoorMote[] = [];
  for (let i = 0; i < 14; i++) {
    const mat = new THREE.SpriteMaterial({
      map: glowTex,
      color: i % 2 === 0 ? 0xffe29e : 0xffcb72,
      transparent: true,
      opacity: 0,
      blending: THREE.AdditiveBlending,
      depthWrite: false,
    });
    const sprite = new THREE.Sprite(mat);
    const baseScale = 0.08 + (i % 4) * 0.032;
    sprite.scale.set(baseScale, baseScale, 1);
    const baseX = doorX + ((i / 13) - 0.5) * 2.15 + Math.sin(i * 2.7) * 0.18;
    const baseZ = northWallZ + 0.26 + ((i * 0.37) % 1.48);
    sprite.position.set(baseX, 0.25, baseZ);
    group.add(sprite);
    motes.push({
      sprite,
      mat,
      baseX,
      baseZ,
      phase: i * 0.67,
      speed: 0.18 + (i % 5) * 0.045,
      swayAmp: 0.08 + (i % 3) * 0.045,
      baseScale,
    });
  }

  // Warm sanctuary point light spilling gently into the parlor when the oak doors swing open
  const doorLight = new THREE.PointLight(0xffcb82, 0.8, 10.5, 1.55);
  doorLight.position.set(doorX, 1.85, northWallZ + 1.12);
  group.add(doorLight);

  let openAmount = 0;
  const warmCol = new THREE.Color(0xffc97e);
  const coolCol = new THREE.Color(0x8bb8e8);
  const warmOpenCol = new THREE.Color(0xffd993);
  const warmHall = new THREE.Color(0xffe1a6);
  const coolHall = new THREE.Color(0x7aa4d6);

  return {
    group,
    update: (unlocked: boolean, timelineBlend: number, time: number, dt: number) => {
      // timelineBlend: 0 = 1920 (warm amber), 1 = 2022 (cool moonlight blue)
      openAmount = THREE.MathUtils.damp(openAmount, unlocked ? 1 : 0, 3.4, dt);

      leftPivot.rotation.y = -openAmount * 1.18;
      rightPivot.rotation.y = openAmount * 1.18;

      // Slide brass deadbolt aside smoothly when unlocked
      boltBar.position.x = THREE.MathUtils.damp(boltBar.position.x, unlocked ? 0.42 : 0, 6, dt);
      boltBar.visible = openAmount < 0.85;

      // Warm flickering amber sconces in 1920 vs quiet dimmed glass in 2022
      const candleFlicker = 0.95 + Math.sin(time * 6.5) * 0.08;
      sconceGlassMat.emissiveIntensity = THREE.MathUtils.lerp(1.25 * candleFlicker, 0.12, timelineBlend);
      sconceGlassMat.color.copy(warmCol).lerp(coolCol, timelineBlend * 0.7);

      // Warm sanctuary corridor glow always leans golden-warm once the doors open!
      const closedHallCol = warmHall.clone().lerp(coolHall, timelineBlend);
      corridorMat.color.copy(closedHallCol).lerp(warmHall, openAmount * 0.88);
      corridorMat.opacity = 0.05 + openAmount * 0.78;

      const gentleBreath = 0.94 + Math.sin(time * 1.8) * 0.06;
      const closedLightCol = warmCol.clone().lerp(coolCol, timelineBlend);
      doorLight.color.copy(closedLightCol).lerp(warmOpenCol, openAmount * 0.85);
      doorLight.intensity =
        THREE.MathUtils.lerp(1.05, 0.42, timelineBlend) + openAmount * 3.8 * gentleBreath;

      // Soft feathered warm light spilling onto the parquet & threshold veil
      const spillFactor = THREE.MathUtils.smoothstep(openAmount, 0.04, 0.95);
      spillMesh.visible = spillFactor > 0.01;
      spillMat.opacity = spillFactor * 0.62 * gentleBreath;

      veilMesh.visible = spillFactor > 0.01;
      veilMat.opacity = spillFactor * 0.24 * gentleBreath;

      // Slow drifting golden motes floating up from the warm threshold
      const showMotes = spillFactor > 0.02;
      for (const m of motes) {
        m.sprite.visible = showMotes;
        if (!showMotes) continue;
        const cycle = (time * m.speed + m.phase) % 1;
        const y = 0.12 + cycle * 2.25;
        const fade = Math.sin(cycle * Math.PI);
        m.sprite.position.set(
          m.baseX + Math.sin(time * 0.9 + m.phase * 4) * m.swayAmp,
          y,
          m.baseZ + cycle * 0.42 + Math.cos(time * 0.7 + m.phase * 3) * 0.06,
        );
        const s = m.baseScale * (0.75 + fade * 0.45);
        m.sprite.scale.set(s, s, 1);
        m.mat.opacity = spillFactor * fade * 0.74;
      }
    },
  };
}
