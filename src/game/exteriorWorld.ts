import * as THREE from 'three';

export interface ExteriorRig {
  group: THREE.Group;
  update: (time: number, dt: number, timelineBlend: number) => void;
}

/**
 * Victorian exterior balcony balustrade, gently swaying iron lantern, and moonlight rain
 * outside the tall arched North windows of the Victorian Parlor.
 * Responds seamlessly to the 1920 (warm amber dusk) <-> 2022 (cool midnight moonlight rain) blend.
 */
export function buildVictorianExterior(roomDepth: number): ExteriorRig {
  const group = new THREE.Group();
  const baseZ = -roomDepth / 2 - 0.78;

  const ironMat = new THREE.MeshStandardMaterial({
    color: 0x161920,
    roughness: 0.46,
    metalness: 0.84,
  });
  const stoneLedgeMat = new THREE.MeshStandardMaterial({
    color: 0x262930,
    roughness: 0.86,
    metalness: 0.06,
  });

  // Stone balcony ledge & wrought-iron balustrade
  const ledge = new THREE.Mesh(new THREE.BoxGeometry(10.6, 0.22, 1.2), stoneLedgeMat);
  ledge.position.set(0, 0.72, baseZ - 0.4);
  ledge.receiveShadow = true;
  group.add(ledge);

  const railTop = new THREE.Mesh(new THREE.BoxGeometry(10.5, 0.05, 0.05), ironMat);
  railTop.position.set(0, 1.58, baseZ - 0.94);
  const railMid = new THREE.Mesh(new THREE.BoxGeometry(10.5, 0.032, 0.032), ironMat);
  railMid.position.set(0, 1.0, baseZ - 0.94);
  group.add(railTop, railMid);

  for (let x = -5.0; x <= 5.0; x += 0.34) {
    const bar = new THREE.Mesh(new THREE.CylinderGeometry(0.014, 0.016, 0.86, 6), ironMat);
    bar.position.set(x, 1.18, baseZ - 0.94);
    group.add(bar);
  }

  // Two swaying iron courtyard lanterns (warm amber in 1920, dim unlit iron in 2022)
  const lanternPivots: THREE.Group[] = [];
  const lanternGlassMat = new THREE.MeshStandardMaterial({
    color: 0xffd28a,
    emissive: 0xff9d3b,
    emissiveIntensity: 1.6,
    roughness: 0.25,
  });

  [-4.1, 4.1].forEach((lx) => {
    const bracket = new THREE.Mesh(new THREE.BoxGeometry(0.055, 0.055, 0.85), ironMat);
    bracket.position.set(lx, 3.15, baseZ - 0.45);
    group.add(bracket);

    const pivot = new THREE.Group();
    pivot.position.set(lx, 3.12, baseZ - 0.82);
    const chain = new THREE.Mesh(new THREE.CylinderGeometry(0.012, 0.012, 0.38, 6), ironMat);
    chain.position.y = -0.19;
    const cap = new THREE.Mesh(new THREE.ConeGeometry(0.16, 0.14, 6), ironMat);
    cap.position.y = -0.4;
    const glass = new THREE.Mesh(new THREE.CylinderGeometry(0.1, 0.075, 0.25, 6), lanternGlassMat);
    glass.position.y = -0.6;
    const foot = new THREE.Mesh(new THREE.CylinderGeometry(0.08, 0.045, 0.05, 6), ironMat);
    foot.position.y = -0.74;
    pivot.add(chain, cap, glass, foot);
    group.add(pivot);
    lanternPivots.push(pivot);
  });

  // Gentle falling silver rain streaks visible primarily in 2022 moonlight
  const dropCount = 190;
  const rainPos = new Float32Array(dropCount * 6);
  const dropSeeds = new Float32Array(dropCount * 3);
  for (let i = 0; i < dropCount; i++) {
    dropSeeds[i * 3] = (Math.random() - 0.5) * 12;
    dropSeeds[i * 3 + 1] = Math.random() * 6.5;
    dropSeeds[i * 3 + 2] = baseZ - 0.65 - Math.random() * 4.2;
  }
  const rainGeo = new THREE.BufferGeometry();
  rainGeo.setAttribute('position', new THREE.BufferAttribute(rainPos, 3));
  const rainMat = new THREE.LineBasicMaterial({
    color: 0xbcd8f8,
    transparent: true,
    opacity: 0.06,
    fog: false,
  });
  const rainLines = new THREE.LineSegments(rainGeo, rainMat);
  group.add(rainLines);

  return {
    group,
    update: (time: number, dt: number, timelineBlend: number) => {
      // timelineBlend: 0 = 1920 warm amber, 1 = 2022 cool moonlit rain
      lanternPivots.forEach((p, idx) => {
        p.rotation.z = Math.sin(time * 1.35 + idx * 1.9) * (0.035 + timelineBlend * 0.04);
      });
      lanternGlassMat.emissiveIntensity = THREE.MathUtils.lerp(1.65, 0.14, timelineBlend);

      rainMat.opacity = THREE.MathUtils.lerp(0.04, 0.34, timelineBlend);
      const attr = rainGeo.attributes.position as THREE.BufferAttribute;
      for (let i = 0; i < dropCount; i++) {
        dropSeeds[i * 3 + 1] -= dt * 11.5;
        if (dropSeeds[i * 3 + 1] < -0.4) {
          dropSeeds[i * 3 + 1] = 6.2 + Math.random() * 1.0;
        }
        const rx = dropSeeds[i * 3];
        const ry = dropSeeds[i * 3 + 1];
        const rz = dropSeeds[i * 3 + 2];
        attr.setXYZ(i * 2, rx, ry, rz);
        attr.setXYZ(i * 2 + 1, rx - 0.1, ry - 0.48, rz);
      }
      attr.needsUpdate = true;
    },
  };
}
