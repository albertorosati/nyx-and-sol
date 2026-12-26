import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { RGBELoader } from 'three/addons/loaders/RGBELoader.js';

export type PropModelId =
  | 'GothicCabinet_01'
  | 'GothicCommode_01'
  | 'ArmChair_01'
  | 'Sofa_01'
  | 'gothic_coffee_table'
  | 'WoodenTable_02'
  | 'WoodenChair_01'
  | 'ornate_mirror_01'
  | 'fancy_picture_frame_01'
  | 'treasure_chest'
  | 'vintage_grandfather_clock_01'
  | 'marble_bust_01'
  | 'vintage_oil_lamp'
  | 'wooden_bookshelf_worn'
  | 'tea_set_01'
  | 'vintage_suitcase';

export interface VictorianHdriSet {
  envMap: THREE.Texture;
  skyMap: THREE.Texture;
}

const gltfLoader = new GLTFLoader();
const rgbeLoader = new RGBELoader();
const texLoader = new THREE.TextureLoader();

const propMasterCache = new Map<PropModelId, Promise<THREE.Group>>();
let hdriPromise: Promise<VictorianHdriSet> | null = null;
const pbrMaterialCache = new Map<string, THREE.MeshPhysicalMaterial>();

export function loadVictorianHdri(renderer: THREE.WebGLRenderer): Promise<VictorianHdriSet> {
  if (hdriPromise) return hdriPromise;

  hdriPromise = rgbeLoader.loadAsync('/assets/hdri/gothic_night.hdr').then((hdrTex) => {
    hdrTex.mapping = THREE.EquirectangularReflectionMapping;
    const pmrem = new THREE.PMREMGenerator(renderer);
    pmrem.compileEquirectangularShader();
    const envRT = pmrem.fromEquirectangular(hdrTex);
    pmrem.dispose();
    return {
      envMap: envRT.texture,
      skyMap: hdrTex,
    };
  });

  return hdriPromise;
}

export function getPhotogrammetryMaterial(
  slug: 'gothic_floor' | 'gothic_wall' | 'gothic_rug',
  repeatX: number,
  repeatY: number,
  maxAnisotropy: number,
  opts?: {
    tint?: number;
    metalness?: number;
    roughness?: number;
    clearcoat?: number;
    clearcoatRoughness?: number;
    normalScale?: number;
  },
): THREE.MeshPhysicalMaterial {
  const key = `${slug}_${repeatX.toFixed(1)}_${repeatY.toFixed(1)}_${opts?.tint ?? 0xffffff}`;
  const existing = pbrMaterialCache.get(key);
  if (existing) return existing;

  const base = `/assets/textures/${slug}`;

  const configureTex = (tex: THREE.Texture, isColor: boolean) => {
    tex.wrapS = THREE.RepeatWrapping;
    tex.wrapT = THREE.RepeatWrapping;
    tex.repeat.set(repeatX, repeatY);
    tex.anisotropy = maxAnisotropy;
    tex.userData.sharedAsset = true;
    if (isColor) {
      tex.colorSpace = THREE.SRGBColorSpace;
    }
    return tex;
  };

  const map = configureTex(texLoader.load(`${base}/diff.jpg`), true);
  const normalMap = configureTex(texLoader.load(`${base}/nor.jpg`), false);
  const roughnessMap = configureTex(texLoader.load(`${base}/rough.jpg`), false);

  const mat = new THREE.MeshPhysicalMaterial({
    map,
    normalMap,
    normalScale: new THREE.Vector2(opts?.normalScale ?? 1.15, opts?.normalScale ?? 1.15),
    roughnessMap,
    roughness: opts?.roughness ?? 0.92,
    metalness: opts?.metalness ?? 0.06,
    color: new THREE.Color(opts?.tint ?? 0xffffff),
    clearcoat: opts?.clearcoat ?? 0,
    clearcoatRoughness: opts?.clearcoatRoughness ?? 0.35,
    envMapIntensity: 0.78,
  });
  mat.userData.sharedAsset = true;

  pbrMaterialCache.set(key, mat);
  return mat;
}

function loadMasterProp(id: PropModelId, maxAnisotropy: number): Promise<THREE.Group> {
  const cached = propMasterCache.get(id);
  if (cached) return cached;

  const url = `/assets/models/props/${id}/${id}.gltf`;
  const promise = gltfLoader.loadAsync(url).then((gltf) => {
    const root = gltf.scene;
    root.updateMatrixWorld(true);

    root.traverse((obj) => {
      obj.userData.sharedAsset = true;
      const mesh = obj as THREE.Mesh;
      if (!mesh.isMesh) return;
      mesh.castShadow = true;
      mesh.receiveShadow = true;
      const mats = Array.isArray(mesh.material) ? mesh.material : [mesh.material];
      for (const m of mats) {
        m.userData.sharedAsset = true;
        if (m instanceof THREE.MeshStandardMaterial) {
          m.envMapIntensity = 0.85;
          if (m.map) m.map.anisotropy = maxAnisotropy;
          if (m.normalMap) m.normalMap.anisotropy = maxAnisotropy;
          if (m.roughnessMap) m.roughnessMap.anisotropy = maxAnisotropy;
        }
      }
    });

    return root;
  });

  propMasterCache.set(id, promise);
  return promise;
}

export interface PlacePropOptions {
  x: number;
  y: number;
  z: number;
  rotY?: number;
  rotX?: number;
  rotZ?: number;
  scale?: number;
  targetHeight?: number;
  alignTop?: boolean;
  tint?: number;
  emissive?: number;
  emissiveIntensity?: number;
  cloneMaterials?: boolean;
  onLoaded?: (clone: THREE.Group) => void;
}

export function mountRealProp(
  parent: THREE.Object3D,
  id: PropModelId,
  maxAnisotropy: number,
  opts: PlacePropOptions,
): THREE.Group {
  const anchor = new THREE.Group();
  anchor.name = `prop-${id}`;
  anchor.position.set(opts.x, opts.y, opts.z);
  anchor.rotation.set(opts.rotX ?? 0, opts.rotY ?? 0, opts.rotZ ?? 0);
  parent.add(anchor);

  void loadMasterProp(id, maxAnisotropy)
    .then((master) => {
      if (!anchor.parent) return;
      const clone = master.clone(true);

      const box = new THREE.Box3().setFromObject(clone);
      const size = box.getSize(new THREE.Vector3());
      const center = box.getCenter(new THREE.Vector3());

      let s = opts.scale ?? 1;
      if (opts.targetHeight && size.y > 0.001) {
        s = opts.targetHeight / size.y;
      }

      clone.scale.setScalar(s);
      clone.position.x = -center.x * s;
      clone.position.z = -center.z * s;
      clone.position.y = opts.alignTop ? -box.max.y * s : -box.min.y * s;

      if (opts.cloneMaterials || opts.tint !== undefined || opts.emissive !== undefined) {
        clone.traverse((obj) => {
          const mesh = obj as THREE.Mesh;
          if (!mesh.isMesh || !mesh.material) return;
          const cloneMat = (m: THREE.Material) => {
            const c = m.clone();
            c.userData.sharedAsset = false;
            if (c instanceof THREE.MeshStandardMaterial) {
              if (opts.tint !== undefined) c.color.multiply(new THREE.Color(opts.tint));
              if (opts.emissive !== undefined) {
                c.emissive.setHex(opts.emissive);
                c.emissiveIntensity = opts.emissiveIntensity ?? 0.35;
              }
            }
            return c;
          };
          mesh.material = Array.isArray(mesh.material)
            ? mesh.material.map(cloneMat)
            : cloneMat(mesh.material);
        });
      }

      anchor.add(clone);
      opts.onLoaded?.(clone);
    })
    .catch((err) => {
      console.warn(`Failed to mount prop ${id}:`, err);
    });

  return anchor;
}

/**
 * Grounded antique Victorian wooden chest (pure wood & brass, zero glowing floor rings).
 */
export function buildVictorianPushChest(
  span: number,
  maxAnisotropy: number,
  contactShadowTex: THREE.CanvasTexture,
): THREE.Group {
  const g = new THREE.Group();

  void loadMasterProp('treasure_chest', maxAnisotropy).then((master) => {
    const clone = master.clone(true);
    const box = new THREE.Box3().setFromObject(clone);
    const size = box.getSize(new THREE.Vector3());
    const center = box.getCenter(new THREE.Vector3());

    const targetSpan = span * 0.96;
    const horizMax = Math.max(size.x, size.z, 0.01);
    const s = targetSpan / horizMax;

    clone.scale.setScalar(s);
    clone.position.set(-center.x * s, -box.min.y * s, -center.z * s);
    g.add(clone);
  });

  // Soft natural contact shadow grounding the oak chest onto the floor
  const shadow = new THREE.Mesh(
    new THREE.PlaneGeometry(span * 1.28, span * 1.28),
    new THREE.MeshBasicMaterial({
      map: contactShadowTex,
      transparent: true,
      opacity: 0.5,
      depthWrite: false,
      polygonOffset: true,
      polygonOffsetFactor: -1,
    }),
  );
  shadow.rotation.x = -Math.PI / 2;
  shadow.position.y = 0.012;
  g.add(shadow);

  return g;
}

export function prewarmVictorianAssets(renderer: THREE.WebGLRenderer, maxAnisotropy: number) {
  void loadVictorianHdri(renderer);
  const core: PropModelId[] = [
    'ArmChair_01',
    'Sofa_01',
    'GothicCabinet_01',
    'GothicCommode_01',
    'treasure_chest',
    'vintage_grandfather_clock_01',
    'marble_bust_01',
    'wooden_bookshelf_worn',
    'fancy_picture_frame_01',
    'gothic_coffee_table',
    'vintage_oil_lamp',
    'tea_set_01',
    'vintage_suitcase',
    'ornate_mirror_01',
  ];
  for (const id of core) {
    void loadMasterProp(id, maxAnisotropy);
  }
}
