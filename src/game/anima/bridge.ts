import * as THREE from 'three';
import type { GLTF } from 'three/addons/loaders/GLTFLoader.js';
import { insectLibrary as _insectLibrary } from './catalog.js';
import { makeCarnivore as _makeCarnivore } from './carnivores.js';
import {
  makeFrame as _makeFrame,
  makeSurface as _makeSurface,
  orient as _orient,
} from './frame.js';
import { gaitTransition as _gaitTransition } from './stride-blend.js';
import {
  walk as _walkTravel,
  felineTrotTravel as _felineTrotTravel,
} from './wildlife-gaits.js';
import { catTrot as _catTrot } from './stride-tracks.js';

export type AnimaGait = 'idle' | 'sit' | 'walk' | 'trot' | 'run' | 'stalk' | 'jump';

export interface AnimaModelPart {
  geo: THREE.BufferGeometry;
  mat: THREE.Material;
  triangles: number;
}

export interface AnimaAnchors {
  scale: number;
  skin: number;
  hips: [number, number, number];
  chest: [number, number, number];
  neck: [number, number, number];
  head: [number, number, number];
  nose: [number, number, number];
  jaw: [number, number, number];
  eyes: [[number, number, number], [number, number, number]];
  ears: [[number, number, number], [number, number, number]];
  legs: number[][][];
}

export interface AnimaModel {
  key: string;
  foot: number;
  span: number;
  radius: number;
  anchors: AnimaAnchors;
  parts: AnimaModelPart[];
}

export interface AnimaFrame {
  position: THREE.Vector3;
  forward: THREE.Vector3;
  up: THREE.Vector3;
  across: THREE.Vector3;
}

export interface AnimaPose {
  position: THREE.Vector3;
  forward: THREE.Vector3;
  up: THREE.Vector3;
  bank?: number;
  pitch?: number;
  scale?: number;
  aspect?: number;
  visible?: boolean;
  skin: THREE.Matrix4[];
  paws: Array<{
    position: THREE.Vector3;
    toe: THREE.Vector3;
    bindToe: THREE.Vector3;
    bindSole: THREE.Vector3;
    planted: boolean;
    toeDown?: boolean;
  }>;
}

export interface AnimaSampleInput {
  seconds: number;
  gait: AnimaGait;
  heading?: number;
  stridePhase?: number;
  strideSeconds?: number;
  strideWeight?: number;
  actionTime?: number;
  actionRemaining?: number;
  jumpPhase?: number;
  jumpSeconds?: number;
  look?: number;
  bite?: number;
  turning?: boolean;
}

export type AnimaMotionSampler = (frame: AnimaSampleInput) => AnimaPose;

export interface AnimaGaitTransition {
  begin: (input: AnimaSampleInput) => void;
  end: (pose: AnimaPose, base: AnimaFrame) => void;
}

export function buildAnimaLibrary(gltf: GLTF): Map<string, AnimaModel> {
  return _insectLibrary(gltf) as unknown as Map<string, AnimaModel>;
}

export function createFlatSurface(): ReturnType<typeof _makeSurface> {
  return _makeSurface();
}

export function createAnimaFrame(): AnimaFrame {
  return _makeFrame() as AnimaFrame;
}

export function orientAnimaFrame(
  frame: AnimaFrame,
  up: THREE.Vector3,
  forward: THREE.Vector3,
  bank = 0,
  pitch = 0,
): void {
  _orient(frame, up, forward, bank, pitch);
}

export function createCatMotion(options: {
  model: AnimaModel;
  ground: ReturnType<typeof _makeSurface>;
  path?: (t: number, out: THREE.Vector2) => THREE.Vector2;
  activity?: AnimaGait;
  phase?: number;
}): AnimaMotionSampler {
  return _makeCarnivore(options as never) as unknown as AnimaMotionSampler;
}

export function createGaitTransition(
  model: AnimaModel,
  actor: { rigScale: number; rigLength: number },
): AnimaGaitTransition {
  return _gaitTransition(model as never, 'stride', actor as never) as unknown as AnimaGaitTransition;
}

export const KITTEN_WALK_TRAVEL: number = _walkTravel['kitten'] ?? 0.19;
export const KITTEN_TROT_TRAVEL: number = _felineTrotTravel('kitten') ?? 0.274;
export const DOMESTIC_CAT_WALK_TRAVEL: number = _walkTravel['domestic-cat'] ?? 0.416;
export const DOMESTIC_CAT_TROT_TRAVEL: number = _felineTrotTravel('domestic-cat') ?? 0.6;
export const DOMESTIC_CAT_TROT_PERIOD: number = _catTrot?.period ?? 0.39;
