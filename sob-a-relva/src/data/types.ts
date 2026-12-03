// Tipos compartilhados por dados, regras e desenho.

export type StatKey = 'hp' | 'atk' | 'def' | 'mag' | 'spd' | 'crit' | 'eva';
export type Stats = Record<StatKey, number>;
export const STAT_KEYS: StatKey[] = ['hp', 'atk', 'def', 'mag', 'spd', 'crit', 'eva'];
export const STAT_LABEL: Record<StatKey, string> = {
  hp: 'Vida',
  atk: 'Força',
  def: 'Carapaça',
  mag: 'Essência',
  spd: 'Agilidade',
  crit: 'Crítico',
  eva: 'Esquiva',
};
export const STAT_SHORT: Record<StatKey, string> = {
  hp: 'VID', atk: 'FOR', def: 'CAR', mag: 'ESS', spd: 'AGI', crit: 'CRI', eva: 'ESQ',
};

export function zeroStats(): Stats {
  return { hp: 0, atk: 0, def: 0, mag: 0, spd: 0, crit: 0, eva: 0 };
}

export type Element = 'impacto' | 'corte' | 'perfurar' | 'natureza' | 'fogo' | 'veneno' | 'seda' | 'som';
export const ELEMENT_LABEL: Record<Element, string> = {
  impacto: 'Impacto', corte: 'Corte', perfurar: 'Perfuração', natureza: 'Natureza',
  fogo: 'Fogo', veneno: 'Veneno', seda: 'Seda', som: 'Som',
};
export const ELEMENT_COLOR: Record<Element, string> = {
  impacto: '#e8c27a', corte: '#f1efe4', perfurar: '#d9e2c4', natureza: '#9fd36a',
  fogo: '#ff9a3c', veneno: '#b26fe0', seda: '#f4f0ff', som: '#8fd6ff',
};

export type Slot = 'arma' | 'cabeca' | 'corpo' | 'manto' | 'amuleto' | 'natural';
export const SLOTS: Slot[] = ['arma', 'natural', 'cabeca', 'corpo', 'manto', 'amuleto'];
export const SLOT_LABEL: Record<Slot, string> = {
  arma: 'Arma', cabeca: 'Cabeça', corpo: 'Corpo', manto: 'Manto', amuleto: 'Amuleto', natural: 'Natural',
};

export type WeaponType = 'clava' | 'espinho' | 'cajado' | 'fuso' | 'arco' | 'frasco' | 'po';
export const WEAPON_LABEL: Record<WeaponType, string> = {
  clava: 'Clava', espinho: 'Espinho', cajado: 'Cajado', fuso: 'Fuso', arco: 'Arco', frasco: 'Frasco', po: 'Pó das Asas',
};

/** Peça exclusiva de cada espécie, presa a uma parte do corpo. */
export type NaturalKind = 'chifre' | 'presas' | 'laminas' | 'asas' | 'asaLamina' | 'elitro' | 'arcoPerna' | 'ferrao';
/** Como a espécie segura a arma. */
export type Grip = 'hand' | 'mouth' | 'claw' | 'none';

export type Rarity = 0 | 1 | 2 | 3 | 4;
export const RARITY_NAME = ['Comum', 'Incomum', 'Raro', 'Épico', 'Lendário'];
export const RARITY_COLOR = ['#d8cdb2', '#93c95c', '#62b7e8', '#c98ae0', '#f5b437'];
export const RARITY_MULT = [1, 1.2, 1.45, 1.75, 2.15];

export type StatusId =
  | 'veneno' | 'queimadura' | 'regen' | 'lento' | 'veloz' | 'atordoado' | 'cego' | 'provocar'
  | 'escudo' | 'forca' | 'quitina' | 'fragil' | 'marcado' | 'esquiva' | 'foco' | 'encolhido';

export interface StatusInfo { name: string; short: string; color: string; good: boolean; desc: string }
export const STATUS: Record<StatusId, StatusInfo> = {
  veneno: { name: 'Envenenado', short: 'VEN', color: '#a865d8', good: false, desc: 'Perde vida no início de cada turno.' },
  queimadura: { name: 'Queimando', short: 'QUE', color: '#ff8a3a', good: false, desc: 'Brasas: perde vida a cada turno.' },
  regen: { name: 'Regenerando', short: 'REG', color: '#7fcf5a', good: true, desc: 'Recupera vida a cada turno.' },
  lento: { name: 'Lento', short: 'LEN', color: '#7a9cc0', good: false, desc: 'Agilidade reduzida.' },
  veloz: { name: 'Veloz', short: 'VEL', color: '#8fe0ff', good: true, desc: 'Agilidade aumentada.' },
  atordoado: { name: 'Atordoado', short: 'ATD', color: '#f0d050', good: false, desc: 'Perde o próximo turno.' },
  cego: { name: 'Cego', short: 'CEG', color: '#8a8a7a', good: false, desc: 'Ataques erram com frequência.' },
  provocar: { name: 'Provocando', short: 'PRV', color: '#e85a4a', good: true, desc: 'Atrai os ataques inimigos.' },
  escudo: { name: 'Escudo', short: 'ESC', color: '#cfe8ff', good: true, desc: 'Absorve dano.' },
  forca: { name: 'Fortalecido', short: 'FOR', color: '#f07a4a', good: true, desc: 'Força e Essência aumentadas.' },
  quitina: { name: 'Quitina', short: 'QUI', color: '#c8a46a', good: true, desc: 'Carapaça aumentada.' },
  fragil: { name: 'Frágil', short: 'FRA', color: '#c07070', good: false, desc: 'Carapaça reduzida.' },
  marcado: { name: 'Marcado', short: 'MAR', color: '#ff5a5a', good: false, desc: 'Recebe mais dano.' },
  esquiva: { name: 'Esquivo', short: 'ESQ', color: '#b0f0d0', good: true, desc: 'Esquiva muito aumentada.' },
  foco: { name: 'Focado', short: 'FOC', color: '#ffd76a', good: true, desc: 'Chance de crítico aumentada.' },
  encolhido: { name: 'Encolhido', short: 'DEF', color: '#c9b48a', good: true, desc: 'Recebe metade do dano até o próximo turno.' },
};

export interface StatusEffect { id: StatusId; turns: number; value: number }

export type TargetKind = 'enemy' | 'allEnemies' | 'randomEnemies' | 'ally' | 'anyAlly' | 'allAllies' | 'otherAllies' | 'self';
export type Anim = 'melee' | 'ranged' | 'cast' | 'buff';
export type VfxKind =
  | 'slash' | 'smash' | 'pierce' | 'thorns' | 'pollen' | 'fire' | 'acid' | 'silk' | 'heal' | 'buff' | 'shield'
  | 'poison' | 'sonic' | 'swarm' | 'roll' | 'bite' | 'spores' | 'web' | 'tongue' | 'stomp' | 'sting' | 'dust'
  | 'claw' | 'drain' | 'light';

export interface SkillEffect {
  status: StatusId;
  on: 'target' | 'self' | 'allies' | 'enemies';
  turns: number;
  chance?: number;
  /** valor = estatística do usuário × k (veneno, escudo, regeneração) */
  k?: number;
  stat?: StatKey;
}

export interface SkillDef {
  id: string;
  name: string;
  desc: string;
  cost: number;
  target: TargetKind;
  anim: Anim;
  vfx: VfxKind;
  power?: number;
  stat?: 'atk' | 'mag';
  element?: Element;
  hits?: number;
  heal?: number;
  healPct?: number;
  revive?: number;
  seivaGain?: number;
  seivaDrain?: number;
  critBonus?: number;
  execute?: number;
  drain?: number;
  cleanse?: boolean;
  effects?: SkillEffect[];
  qte?: boolean;
  color?: string;
  basic?: boolean;
  /** só para inimigos: usar apenas a partir desta fase */
  phase?: number;
}

// ---------- aparência ----------
export interface BugLook {
  kind: 'bug';
  abdomen: 'oval' | 'round' | 'long' | 'pointed' | 'fuzzy' | 'ant' | 'flat';
  head: 'round' | 'triangle' | 'wide' | 'beetle' | 'small';
  wings: 'none' | 'elytra' | 'membrane' | 'dragonfly' | 'scaled' | 'folded' | 'roach' | 'butterfly';
  antennae: 'elbow' | 'feather' | 'long' | 'short' | 'club' | 'curved';
  eyes: number;
  body: string;
  secondary: string;
  accent: string;
  eye: string;
  wing?: string;
  mandibles?: boolean;
  horn?: boolean;
  stinger?: boolean;
  proboscis?: boolean;
  pattern?: 'spots' | 'stripes' | 'eyespots' | 'bands' | 'veins' | 'glass' | 'none';
  /** caudas nas asas de trás (borboleta rabo-de-andorinha) */
  tails?: boolean;
  /** como segura a arma (padrão: mãos) */
  grip?: Grip;
  arms?: 'normal' | 'raptor';
  legs?: 'normal' | 'long' | 'jumper';
  fuzz?: boolean;
  thorax?: number;
  extra?: 'fungus' | 'crown' | 'ball' | 'glow' | 'none';
  /** arma natural ou improvisada usada por inimigos */
  weapon?: ItemLook & { type: WeaponType };
}

export interface CreatureLook {
  kind: 'caterpillar' | 'centipede' | 'slug' | 'snail' | 'spider' | 'sporeling' | 'toad' | 'gecko';
  body: string;
  secondary: string;
  accent: string;
  eye: string;
  segments?: number;
  glow?: boolean;
  extra?: 'crown' | 'none';
}

export type Look = BugLook | CreatureLook;

export interface ItemLook { shape: string; c1: string; c2: string; c3?: string; glow?: string }
export type GearLooks = Partial<Record<Slot, ItemLook & { type?: WeaponType; natural?: NaturalKind }>>;

// ---------- definições ----------
export interface Variant {
  name: string;
  body: string;
  secondary: string;
  accent: string;
  eye: string;
  wing?: string;
  patch?: Partial<BugLook>;
}

export interface RaceDef {
  id: string;
  name: string;
  desc: string;
  bonus: Partial<Stats>;
  passive: { id: string; name: string; desc: string };
  skill: string;
  /** como segura a arma: mãos, boca (formigas), garras (louva-a-deus) ou nenhuma (usa Pó das Asas) */
  grip: Grip;
  natural: { kind: NaturalKind; name: string; desc: string };
  look: Omit<BugLook, 'body' | 'secondary' | 'accent' | 'eye' | 'wing'>;
  variants: Variant[];
}

export interface ClassDef {
  id: string;
  name: string;
  role: string;
  desc: string;
  weapon: WeaponType;
  base: Stats;
  growth: Stats;
  skills: { id: string; level: number }[];
  start: Partial<Record<Slot, string>>;
}

export interface ItemBase {
  id: string;
  name: string;
  slot: Slot;
  tier: number;
  desc: string;
  stats: Partial<Stats>;
  weapon?: WeaponType;
  /** peças naturais: espécies que podem usar */
  races?: string[];
  natural?: NaturalKind;
  /** ataque básico próprio (Pó das Asas) */
  basic?: string;
  element?: Element;
  look: ItemLook;
}

export interface ItemInst {
  uid: string;
  base: string;
  rarity: Rarity;
  stats: Partial<Stats>;
  affixes: string[];
}

export interface ConsumableDef {
  id: string;
  name: string;
  desc: string;
  price: number;
  target: 'ally' | 'anyAlly' | 'allEnemies' | 'self';
  healPct?: number;
  seiva?: number;
  cleanse?: boolean;
  revive?: number;
  damage?: number;
  look: ItemLook;
}

export interface Hero {
  id: string;
  name: string;
  race: string;
  variant: number;
  hue: number;
  cls: string;
  level: number;
  xp: number;
  hp: number;
  equip: Partial<Record<Slot, ItemInst>>;
}

export interface EnemyDef {
  id: string;
  name: string;
  desc: string;
  look: Look;
  size: number;
  mult: { hp: number; atk: number; def: number; mag: number; spd: number };
  crit?: number;
  eva?: number;
  skills: { id: string; w: number }[];
  weak: Element[];
  resist: Element[];
  xp?: number;
  seeds?: number;
  boss?: { title: string; phase2: string };
  elite?: boolean;
  sfx?: 'buzz' | 'roar' | 'chirp';
}

export interface RegionDef {
  id: string;
  name: string;
  subtitle: string;
  desc: string;
  levels: [number, number];
  bossLevel: number;
  enemies: string[];
  elites: string[];
  boss: string;
  music: number;
}
