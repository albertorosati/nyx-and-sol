export type CatId = 'nyx' | 'sol';

export type TimelineYear = '1920' | '2022';

export type TimelineView = 'shared' | 'past' | 'future';

export type RunMode = 'local' | 'coop-host' | 'coop-guest';

export interface Vec2 {
  x: number;
  z: number;
}

export interface WallBox {
  id: string;
  x: number;
  z: number;
  w: number;
  d: number;
  h: number;
  kind?: 'wall' | 'cutaway';
}

export interface JumpPlatformDef {
  id: string;
  x: number;
  z: number;
  w: number;
  d: number;
  topY: number;
  /** Optional solid side collider below topY */
  solidBody?: boolean;
  /** Which timeline sees this platform */
  timeline?: TimelineView;
  /** Only active once water has rotted the floor under the bookshelf in 2022 */
  requiresWaterRot?: boolean;
}

export interface RoomBlueprint {
  title: string;
  width: number;
  depth: number;
  spawnSol: Vec2;
  spawnNyx: Vec2;
  doorPos: Vec2;
  walls: WallBox[];
  // Key aligned puzzle landmarks (same coordinates across 1920 & 2022)
  bookshelfPos: Vec2;
  bookshelfTopY: number;
  sideTablePos: Vec2;
  sideTableTopY: number;
  waterPuddlePos: Vec2;
  chestPos: Vec2;
  chestTopY: number;
  woodenBoxLandPos: Vec2;
  brassKeyPos: Vec2;
  drawerLedges: JumpPlatformDef[];
}

export type CatPostureState =
  | 'standing_idle'
  | 'sitting_down'
  | 'sitting_idle'
  | 'standing_up'
  | 'walk'
  | 'trot'
  | 'gallop'
  | 'airborne'
  | 'crouch';

export interface CatActorState {
  id: CatId;
  x: number;
  y: number;
  z: number;
  rotY: number;
  vx: number;
  vy: number;
  vz: number;
  speed: number;
  grounded: boolean;
  inVent: boolean;
  abilityActive: boolean;
  sprinting?: boolean;
  posture?: CatPostureState;
}

export type RoomId = 'room1' | 'room2';

export type LadderStop = 'left' | 'center' | 'right';

export interface RoomRuntimeState {
  /** Active room identifier ('room1' = Il Salotto, 'room2' = Lo Studio) */
  roomId: RoomId;
  /** Room 1 · Action 1 (1920 Sol): Knocked ceramic water pitcher onto parquet under bookshelf's left foot */
  waterSpilled: boolean;
  /** Room 1 · Action 2 (1920 Sol): Scratched & snapped taut hemp rope binding the central chest */
  chestRopeCut: boolean;
  /** Room 1 · Action 3 (2022 Nyx): Knocked the closed wooden box off the tilted bookshelf top */
  woodenBoxDropped: boolean;
  /** Room 1 · Action 4a (2022 Nyx): Carrying the small brass chest key in mouth */
  hasChestKey: boolean;
  /** Room 1 · Action 4b (2022 Nyx): Central chest unlocked & opened (requires chestRopeCut + hasChestKey) */
  chestOpened: boolean;
  /** Room 1 · Action 4c (2022 Nyx): Carrying the wrought-iron door key in mouth */
  hasDoorKey: boolean;
  /** Room 2 · Sliding library ladder stop on the brass rail ('center' until rope cut, then 'right') */
  ladderStop: LadderStop;
  /** Room 2 · Action 2: Sol scratched & snapped the taut hemp tether rope in 1920, releasing the pulley counterweight */
  ropeCut: boolean;
  /** Room 2 · Action 1: Nyx inspected the open moonlit notebook atop Sinistra in 2022 */
  notebookRead: boolean;
  /** Room 2 · Action 3: Sol swatted the highlighted red book atop Destra in 1920 */
  redBookDropped: boolean;
  /** Room 2 · Action 4: Nyx freed the snagged brass counterweight at Centro in 2022 */
  counterweightFreed: boolean;
  /** Finale (Room 1 & Room 2): Double exit doors are unlocked and open */
  doorUnlocked: boolean;
}

export type PuzzleInteractId =
  | 'water_pitcher'
  | 'chest_rope'
  | 'wooden_box'
  | 'brass_key_pickup'
  | 'chest_unlock'
  | 'door_key_pickup'
  | 'parlor_door_unlock'
  | 'study_rope'
  | 'study_notebook'
  | 'study_red_book'
  | 'study_counterweight';

export interface FloatingInteractPrompt {
  id: PuzzleInteractId;
  worldX: number;
  worldY: number;
  worldZ: number;
  screenX: number;
  screenY: number;
  visible: boolean;
  keyHint: string;
}

export interface GameHudSnapshot {
  roomId: RoomId;
  roomLabel: string;
  activeCat: CatId;
  year: TimelineYear;
  doorUnlocked: boolean;
  prompt: FloatingInteractPrompt | null;
}

export type WebRTCMessage =
  | {
      type: 'run:init';
      hostCat: CatId;
      roomState: RoomRuntimeState;
    }
  | {
      type: 'cat:pose';
      cat: CatActorState;
    }
  | {
      type: 'cat:meow';
      catId: CatId;
      x: number;
      z: number;
    }
  | {
      type: 'puzzle:interact';
      catId: CatId;
      targetId: PuzzleInteractId;
    }
  | {
      type: 'room:state';
      state: RoomRuntimeState;
    }
  | {
      type: 'room:completed';
    };
