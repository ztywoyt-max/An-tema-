import type { BugLook, EnemyDef, RegionDef } from './types.ts';

type BL = Omit<BugLook, 'kind'>;
const bug = (l: BL): BugLook => ({ kind: 'bug', ...l });

const E: EnemyDef[] = [
  // ================= Raízes do Velho Carvalho =================
  {
    id: 'formiga_saqueadora', name: 'Formiga Saqueadora', size: 0.95,
    desc: 'Desertora do formigueiro. Rouba migalhas e briga por esporte, com uma lança de espinho.',
    look: bug({ abdomen: 'ant', head: 'round', wings: 'none', antennae: 'elbow', eyes: 0.7, mandibles: true, thorax: 0.9, body: '#5e2419', secondary: '#86351f', accent: '#c8704a', eye: '#1a0a06', weapon: { type: 'espinho', shape: 'espinho', c1: '#6a3a22', c2: '#a86a40' } }),
    mult: { hp: 1, atk: 1, def: 1, mag: 0.6, spd: 1 },
    skills: [{ id: 'e_mordida', w: 3 }, { id: 'e_lanca', w: 2 }], weak: ['impacto'], resist: [],
  },
  {
    id: 'pulgao', name: 'Pulgão Inchado', size: 0.82,
    desc: 'Gordinho de tanta seiva. Fraco sozinho, mas cura os amigos com melada doce.',
    look: bug({ abdomen: 'round', head: 'small', wings: 'none', antennae: 'curved', eyes: 0.95, body: '#74b046', secondary: '#98d65e', accent: '#c8f08a', eye: '#22300f' }),
    mult: { hp: 0.85, atk: 0.75, def: 0.6, mag: 1, spd: 0.9 },
    skills: [{ id: 'e_mordida', w: 2 }, { id: 'e_melada', w: 2 }], weak: ['corte', 'fogo'], resist: [],
  },
  {
    id: 'tatuzinho', name: 'Tatuzinho Blindado', size: 0.9,
    desc: 'Rola como pedra e se fecha como cofre. Espinhos escorregam na sua casca.',
    look: bug({ abdomen: 'flat', head: 'small', wings: 'none', antennae: 'elbow', eyes: 0.6, pattern: 'bands', body: '#55565e', secondary: '#777884', accent: '#a8a8b2', eye: '#121218' }),
    mult: { hp: 1.15, atk: 0.9, def: 1.8, mag: 0.5, spd: 0.8 },
    skills: [{ id: 'e_rolar', w: 3 }, { id: 'e_enrolar', w: 1 }], weak: ['impacto', 'fogo'], resist: ['perfurar', 'corte'],
  },
  {
    id: 'lagarta', name: 'Lagarta Faminta', size: 1,
    desc: 'Come o dobro do próprio peso por dia. Hoje o cardápio é você.',
    look: { kind: 'caterpillar', body: '#86bc48', secondary: '#f0d040', accent: '#26261e', eye: '#141410', segments: 7 },
    mult: { hp: 1.5, atk: 0.9, def: 0.8, mag: 0.5, spd: 0.7 },
    skills: [{ id: 'e_devorar', w: 3 }, { id: 'e_mordida', w: 2 }], weak: ['fogo', 'corte'], resist: [],
  },
  {
    id: 'besouro_lenhador', name: 'Besouro-Lenhador', size: 1.3, elite: true,
    desc: 'Mandíbulas que cortam galhos como capim. Guarda as raízes há gerações.',
    look: bug({ abdomen: 'oval', head: 'beetle', wings: 'elytra', antennae: 'elbow', eyes: 0.75, mandibles: true, thorax: 1.15, body: '#38231a', secondary: '#5a3622', accent: '#8a5a3a', eye: '#0e0806' }),
    mult: { hp: 2.6, atk: 1.3, def: 1.5, mag: 0.6, spd: 0.9 },
    skills: [{ id: 'e_pinca', w: 3 }, { id: 'e_investida', w: 2 }, { id: 'e_enrolar', w: 1 }], weak: ['fogo'], resist: ['corte'],
  },
  {
    id: 'centopeia', name: 'Mil-Passos', size: 2.1,
    desc: 'A Centopeia Rainha das raízes. Cada pata é uma ameaça; o veneno, uma sentença.',
    look: { kind: 'centipede', body: '#7a2a1a', secondary: '#c8582a', accent: '#f0a040', eye: '#ffe060', segments: 11 },
    mult: { hp: 6.2, atk: 1.2, def: 1.1, mag: 1, spd: 1.05 },
    skills: [{ id: 'e_veneno', w: 3 }, { id: 'e_varredura', w: 2 }, { id: 'e_mordida', w: 2 }, { id: 'e_frenesi', w: 3 }],
    weak: ['fogo', 'impacto'], resist: ['veneno'], xp: 4, seeds: 5, sfx: 'roar',
    boss: { title: 'A Centopeia Rainha', phase2: 'Mil-Passos se enrola e ataca em frenesi!' },
  },

  // ================= Brejo da Poça =================
  {
    id: 'mosquito', name: 'Mosquito Sanguessuga', size: 0.85,
    desc: 'Zumbido fino, fome grossa. Suga a vida para se curar.',
    look: bug({ abdomen: 'pointed', head: 'small', wings: 'membrane', antennae: 'feather', eyes: 0.95, proboscis: true, legs: 'long', thorax: 0.85, body: '#4a4a3a', secondary: '#6a6a54', accent: '#d8d0b0', eye: '#8a2a1e', wing: '#e8eef0' }),
    mult: { hp: 0.8, atk: 1.1, def: 0.6, mag: 0.6, spd: 1.3 }, eva: 15,
    skills: [{ id: 'e_sugar', w: 3 }, { id: 'e_mordida', w: 1 }], weak: ['seda', 'fogo'], resist: [], sfx: 'buzz',
  },
  {
    id: 'lesma_acida', name: 'Lesma Ácida', size: 1.1,
    desc: 'Deixa um rastro que derrete carapaça. Devagar, mas sem pressa nenhuma.',
    look: { kind: 'slug', body: '#a2b446', secondary: '#d4de6e', accent: '#667628', eye: '#24241a' },
    mult: { hp: 1.4, atk: 0.8, def: 0.8, mag: 1.2, spd: 0.6 },
    skills: [{ id: 'e_acido', w: 3 }, { id: 'e_mordida', w: 1 }], weak: ['fogo'], resist: ['impacto'],
  },
  {
    id: 'aranha_dagua', name: 'Aranha-d\'Água', size: 0.95,
    desc: 'Caminha sobre a poça e tece redes entre os juncos.',
    look: { kind: 'spider', body: '#38382a', secondary: '#58583e', accent: '#c8c890', eye: '#d8d050' },
    mult: { hp: 1, atk: 1.1, def: 0.9, mag: 1, spd: 1.1 },
    skills: [{ id: 'e_teia', w: 2 }, { id: 'e_veneno', w: 2 }, { id: 'e_mordida', w: 1 }], weak: ['fogo'], resist: ['seda'],
  },
  {
    id: 'alfaiate', name: 'Alfaiate-d\'Água', size: 0.95,
    desc: 'Patas compridas que deslizam na água. Ataca com uma agulha de pinheiro.',
    look: bug({ abdomen: 'long', head: 'small', wings: 'none', antennae: 'short', eyes: 0.8, legs: 'long', thorax: 0.85, body: '#3a3026', secondary: '#5a4a3a', accent: '#a89070', eye: '#100c08', weapon: { type: 'espinho', shape: 'agulha', c1: '#3f6a3a', c2: '#7aa85a' } }),
    mult: { hp: 0.9, atk: 1.05, def: 0.8, mag: 0.6, spd: 1.4 }, eva: 10,
    skills: [{ id: 'e_lanca', w: 2 }, { id: 'e_investida', w: 2 }], weak: ['impacto'], resist: [],
  },
  {
    id: 'libelula_cacadora', name: 'Libélula Caçadora', size: 1.3, elite: true,
    desc: 'A predadora dos céus do brejo. Ninguém escapa da sua visão de mil olhos.',
    look: bug({ abdomen: 'long', head: 'wide', wings: 'dragonfly', antennae: 'short', eyes: 1.4, body: '#6a2a5a', secondary: '#a84a8a', accent: '#f0a0d0', eye: '#d8402a', wing: '#f0e0f0' }),
    mult: { hp: 2.4, atk: 1.35, def: 1, mag: 0.8, spd: 1.5 }, eva: 12,
    skills: [{ id: 'e_mordida', w: 2 }, { id: 'e_investida', w: 2 }, { id: 'e_pinca', w: 2 }], weak: ['seda'], resist: ['impacto'],
  },
  {
    id: 'sapo', name: 'Boca-de-Lodo', size: 3,
    desc: 'O Sapo Ancião. Dorme no fundo da poça há mais verões do que alguém lembra. Acordou com fome.',
    look: { kind: 'toad', body: '#6a7a3a', secondary: '#a2a85e', accent: '#4a5226', eye: '#f0c020' },
    mult: { hp: 7, atk: 1.25, def: 1.15, mag: 1.1, spd: 0.85 },
    skills: [{ id: 'e_lingua', w: 3 }, { id: 'e_salto', w: 2 }, { id: 'e_coaxar', w: 3 }, { id: 'e_devorar', w: 1 }],
    weak: ['perfurar', 'veneno'], resist: ['impacto'], xp: 4, seeds: 5, sfx: 'roar',
    boss: { title: 'O Sapo Ancião', phase2: 'Boca-de-Lodo infla o papo: o brejo inteiro treme!' },
  },

  // ================= Bosque dos Cogumelos =================
  {
    id: 'esporinho', name: 'Esporinho', size: 0.8,
    desc: 'Um cogumelo que aprendeu a andar. Solta esporos quando fica nervoso (sempre).',
    look: { kind: 'sporeling', body: '#e8dcc8', secondary: '#a8508a', accent: '#f6e2f2', eye: '#2a1a2a', glow: true },
    mult: { hp: 0.9, atk: 0.8, def: 0.8, mag: 1.2, spd: 0.9 },
    skills: [{ id: 'e_esporos', w: 2 }, { id: 'e_mordida', w: 1 }], weak: ['fogo', 'corte'], resist: ['veneno'],
  },
  {
    id: 'besouro_fungo', name: 'Besouro-Fungo', size: 1.05,
    desc: 'O fungo tomou conta. Ele ainda anda, mas quem manda são os cogumelos nas costas.',
    look: bug({ abdomen: 'oval', head: 'beetle', wings: 'elytra', antennae: 'short', eyes: 0.7, extra: 'fungus', body: '#4a3a42', secondary: '#6a5260', accent: '#e070b0', eye: '#b8d050' }),
    mult: { hp: 1.3, atk: 1.15, def: 1.3, mag: 0.9, spd: 0.8 },
    skills: [{ id: 'e_investida', w: 2 }, { id: 'e_esporos', w: 1 }, { id: 'e_veneno', w: 2 }], weak: ['fogo'], resist: ['veneno'],
  },
  {
    id: 'mariposa_sombria', name: 'Mariposa Sombria', size: 1,
    desc: 'Atraída por luzes que não existem. Seu pó apaga a visão de quem a enfrenta.',
    look: bug({ abdomen: 'fuzzy', head: 'round', wings: 'scaled', antennae: 'feather', eyes: 1, fuzz: true, pattern: 'eyespots', body: '#2a2430', secondary: '#3a3248', accent: '#a090c8', eye: '#d8d050', wing: '#3e3650' }),
    mult: { hp: 1, atk: 0.9, def: 0.8, mag: 1.25, spd: 1.15 }, eva: 12,
    skills: [{ id: 'e_po', w: 2 }, { id: 'e_fogo_fatuo', w: 2 }, { id: 'e_mordida', w: 1 }], weak: ['fogo'], resist: ['natureza'],
  },
  {
    id: 'lesma_luz', name: 'Lesma-Luz', size: 1,
    desc: 'Brilha azul no escuro do bosque. Sua luz fecha as feridas dos aliados.',
    look: { kind: 'slug', body: '#4f7fae', secondary: '#86ccee', accent: '#c8f4ff', eye: '#16243a', glow: true },
    mult: { hp: 1.3, atk: 0.7, def: 0.9, mag: 1.2, spd: 0.7 },
    skills: [{ id: 'e_luz', w: 2 }, { id: 'e_acido', w: 2 }], weak: ['fogo', 'corte'], resist: [],
  },
  {
    id: 'aranha_lobo', name: 'Aranha-Lobo', size: 1.4, elite: true,
    desc: 'Não tece teias: caça correndo. Oito olhos, nenhum descanso.',
    look: { kind: 'spider', body: '#4a3a2a', secondary: '#7a6044', accent: '#c8a878', eye: '#e85a2a' },
    mult: { hp: 2.6, atk: 1.4, def: 1.2, mag: 0.8, spd: 1.2 },
    skills: [{ id: 'e_veneno', w: 2 }, { id: 'e_mordida', w: 2 }, { id: 'e_investida', w: 1 }], weak: ['fogo'], resist: ['seda'],
  },
  {
    id: 'tecela', name: 'A Tecelã', size: 2.6,
    desc: 'A Tecelã Pálida costura o bosque inteiro com fios brancos. Nada que cai na teia sai igual.',
    look: { kind: 'spider', body: '#d8d0c8', secondary: '#f0ece4', accent: '#a05aa0', eye: '#c02a5a' },
    mult: { hp: 6.8, atk: 1.2, def: 1.1, mag: 1.25, spd: 1 },
    skills: [{ id: 'e_teia', w: 2 }, { id: 'e_casulo', w: 2 }, { id: 'e_veneno', w: 2 }, { id: 'e_filhotes', w: 3 }],
    weak: ['fogo'], resist: ['seda', 'veneno'], xp: 4, seeds: 5, sfx: 'roar',
    boss: { title: 'A Tecelã Pálida', phase2: 'A Tecelã rasga o casulo: centenas de filhotes descem pelos fios!' },
  },

  // ================= Canteiro das Rosas =================
  {
    id: 'vespa_guarda', name: 'Vespa-Guarda', size: 1,
    desc: 'Soldado da Imperatriz. Patrulha os botões de rosa com ferrão e agulha.',
    look: bug({ abdomen: 'pointed', head: 'round', wings: 'membrane', antennae: 'curved', eyes: 1, pattern: 'stripes', stinger: true, mandibles: true, body: '#2a2016', secondary: '#e0a020', accent: '#2a2016', eye: '#7a1a10', weapon: { type: 'espinho', shape: 'agulha', c1: '#5a4a2a', c2: '#9a8a5a' } }),
    mult: { hp: 1.1, atk: 1.2, def: 1, mag: 0.7, spd: 1.2 },
    skills: [{ id: 'e_ferroada', w: 3 }, { id: 'e_lanca', w: 2 }], weak: ['seda'], resist: ['veneno'], sfx: 'buzz',
  },
  {
    id: 'louva_cacador', name: 'Louva-a-deus Caçador', size: 1.15,
    desc: 'Reza, espera e corta. Seu golpe de foice não perdoa.',
    look: bug({ abdomen: 'oval', head: 'triangle', wings: 'folded', antennae: 'long', eyes: 1.05, arms: 'raptor', thorax: 1.25, body: '#768638', secondary: '#98aa4a', accent: '#d8e080', eye: '#8a1a14' }),
    mult: { hp: 1.2, atk: 1.4, def: 0.9, mag: 0.6, spd: 1.2 }, crit: 18,
    skills: [{ id: 'e_foice', w: 3 }, { id: 'e_mordida', w: 1 }], weak: ['fogo'], resist: [],
  },
  {
    id: 'pulgao_rosado', name: 'Pulgão-Rosado', size: 0.85,
    desc: 'Primo chique do pulgão comum. Cura com melada perfumada.',
    look: bug({ abdomen: 'round', head: 'small', wings: 'none', antennae: 'curved', eyes: 0.95, body: '#e48ca4', secondary: '#f2b6c6', accent: '#fff0f4', eye: '#4a1a2a' }),
    mult: { hp: 0.95, atk: 0.7, def: 0.7, mag: 1.2, spd: 0.9 },
    skills: [{ id: 'e_melada', w: 2 }, { id: 'e_mordida', w: 1 }], weak: ['corte', 'fogo'], resist: [],
  },
  {
    id: 'joaninha_merc', name: 'Joaninha Mercenária', size: 1,
    desc: 'Pintas pintadas de amarelo e um porrete de bolota. Luta por quem pagar mais.',
    look: bug({ abdomen: 'round', head: 'small', wings: 'elytra', antennae: 'club', eyes: 0.85, pattern: 'spots', body: '#1a1a1a', secondary: '#262626', accent: '#f0c020', eye: '#0a0a0a', weapon: { type: 'clava', shape: 'bolota', c1: '#7a5634', c2: '#b9853f', c3: '#6b4a2a' } }),
    mult: { hp: 1.3, atk: 1.1, def: 1.4, mag: 0.6, spd: 0.9 },
    skills: [{ id: 'e_investida', w: 2 }, { id: 'e_couraca', w: 1 }, { id: 'e_mordida', w: 1 }], weak: ['perfurar'], resist: ['impacto'],
  },
  {
    id: 'zangao', name: 'Zangão Brutamontes', size: 1.5, elite: true,
    desc: 'Peludo, barulhento e do tamanho de uma ameixa. O zumbido sozinho já derruba.',
    look: bug({ abdomen: 'fuzzy', head: 'round', wings: 'membrane', antennae: 'curved', eyes: 0.95, fuzz: true, pattern: 'stripes', thorax: 1.2, body: '#2a2018', secondary: '#f0c030', accent: '#2a2018', eye: '#100a08' }),
    mult: { hp: 2.8, atk: 1.3, def: 1.3, mag: 1, spd: 0.9 },
    skills: [{ id: 'e_zumbido', w: 2 }, { id: 'e_investida', w: 2 }, { id: 'e_ferroada', w: 1 }], weak: ['seda'], resist: ['impacto'], sfx: 'buzz',
  },
  {
    id: 'imperatriz', name: 'Imperatriz Áurea', size: 2.4,
    desc: 'Rainha das vespas do canteiro. Seu ferrão é ouro, sua fúria é lenda.',
    look: bug({ abdomen: 'pointed', head: 'round', wings: 'membrane', antennae: 'curved', eyes: 1, pattern: 'stripes', stinger: true, mandibles: true, extra: 'crown', thorax: 1.1, body: '#3a2a10', secondary: '#f0b020', accent: '#3a2a10', eye: '#7a1a10' }),
    mult: { hp: 6.2, atk: 1.22, def: 1.1, mag: 1.15, spd: 1 },
    skills: [{ id: 'e_ferroada', w: 2 }, { id: 'e_enxame', w: 2 }, { id: 'e_zumbido', w: 1 }, { id: 'e_furia', w: 2 }],
    weak: ['seda', 'fogo'], resist: ['veneno'], xp: 4, seeds: 5, sfx: 'buzz',
    boss: { title: 'A Vespa-Imperatriz Áurea', phase2: 'A Imperatriz desembainha o ferrão real!' },
  },

  // ================= O Galpão Esquecido =================
  {
    id: 'barata', name: 'Barata Couraçada', size: 1.05,
    desc: 'Sobreviveu a tudo. Vai sobreviver a você também, se depender dela.',
    look: bug({ abdomen: 'flat', head: 'small', wings: 'roach', antennae: 'long', eyes: 0.7, body: '#3a2216', secondary: '#6a3a1e', accent: '#a8683a', eye: '#0e0604' }),
    mult: { hp: 1.4, atk: 1.15, def: 1.4, mag: 0.6, spd: 1.15 },
    skills: [{ id: 'e_roer', w: 3 }, { id: 'e_investida', w: 1 }, { id: 'e_couraca', w: 1 }], weak: ['fogo'], resist: ['veneno'],
  },
  {
    id: 'traca', name: 'Traça-de-Livro', size: 0.9,
    desc: 'Come papel, roupa e lembranças. Quem é mordido esquece até a própria Seiva.',
    look: bug({ abdomen: 'fuzzy', head: 'round', wings: 'scaled', antennae: 'feather', eyes: 0.9, fuzz: true, pattern: 'none', body: '#8a8278', secondary: '#aaa296', accent: '#d8d0c4', eye: '#2a2420', wing: '#b8b0a2' }),
    mult: { hp: 0.95, atk: 0.9, def: 0.8, mag: 1.25, spd: 1.2 }, eva: 15,
    skills: [{ id: 'e_traca', w: 2 }, { id: 'e_po', w: 1 }, { id: 'e_mordida', w: 1 }], weak: ['fogo'], resist: [],
  },
  {
    id: 'lacraia', name: 'Lacraia de Ferrugem', size: 1.25,
    desc: 'Mora entre pregos velhos. Tem gosto de ferrugem e humor de prego.',
    look: { kind: 'centipede', body: '#5a3a2a', secondary: '#8a5a32', accent: '#c87a3a', eye: '#f0d040', segments: 7 },
    mult: { hp: 1.3, atk: 1.3, def: 1.1, mag: 0.8, spd: 1.1 },
    skills: [{ id: 'e_veneno', w: 2 }, { id: 'e_mordida', w: 2 }], weak: ['impacto'], resist: ['veneno'],
  },
  {
    id: 'gorgulho', name: 'Gorgulho Teimoso', size: 1,
    desc: 'Focinho comprido e cabeça dura. Fura sacos de grãos e carapaças.',
    look: bug({ abdomen: 'round', head: 'small', wings: 'elytra', antennae: 'elbow', eyes: 0.6, proboscis: true, body: '#4a3a2e', secondary: '#6a5440', accent: '#a88a6a', eye: '#120e0a' }),
    mult: { hp: 1.2, atk: 1.05, def: 1.6, mag: 0.6, spd: 0.8 },
    skills: [{ id: 'e_investida', w: 2 }, { id: 'e_enrolar', w: 1 }, { id: 'e_roer', w: 1 }], weak: ['perfurar'], resist: ['impacto', 'corte'],
  },
  {
    id: 'aranha_marrom', name: 'Aranha-Marrom', size: 1.5, elite: true,
    desc: 'Discreta e mortal. Vive nos cantos escuros do Galpão, onde a Névoa é mais forte.',
    look: { kind: 'spider', body: '#5a3a22', secondary: '#8a5a32', accent: '#2a1a10', eye: '#e8302a' },
    mult: { hp: 2.8, atk: 1.45, def: 1.2, mag: 1.2, spd: 1.15 },
    skills: [{ id: 'e_veneno', w: 3 }, { id: 'e_teia', w: 1 }, { id: 'e_nevoa', w: 1 }], weak: ['fogo'], resist: ['seda'],
  },
  {
    id: 'lagartixa', name: 'Escamado', size: 3,
    desc: 'A Lagartixa do Galpão. O maior predador do jardim — e a origem da Névoa Amarga que enlouquece os bichos.',
    look: { kind: 'gecko', body: '#c8b890', secondary: '#e8dcb8', accent: '#7a6a4a', eye: '#2a2a20' },
    mult: { hp: 7.4, atk: 1.28, def: 1.2, mag: 1.15, spd: 1 },
    skills: [{ id: 'e_chicote', w: 2 }, { id: 'e_esmagar', w: 2 }, { id: 'e_nevoa', w: 1 }, { id: 'e_cauda', w: 2 }],
    weak: ['perfurar', 'fogo'], resist: ['impacto'], xp: 5, seeds: 6, sfx: 'roar',
    boss: { title: 'Escamado, a Lagartixa do Galpão', phase2: 'Escamado solta a cauda e cresce outra — mais furioso!' },
  },
];

export const ENEMIES: Record<string, EnemyDef> = Object.fromEntries(E.map((e) => [e.id, e]));
export const ENEMY_LIST = E;

export function enemyDef(id: string): EnemyDef {
  const e = ENEMIES[id];
  if (!e) throw new Error('Inimigo desconhecido: ' + id);
  return e;
}

export const REGIONS: RegionDef[] = [
  {
    id: 'carvalho', name: 'Raízes do Velho Carvalho', subtitle: 'Onde toda jornada começa',
    desc: 'Raízes do tamanho de montanhas, musgo macio e luz dourada filtrada pelas folhas. Até as formigas daqui perderam o rumo.',
    levels: [1, 3], bossLevel: 4, enemies: ['formiga_saqueadora', 'pulgao', 'tatuzinho', 'lagarta'], elites: ['besouro_lenhador'], boss: 'centopeia', music: 0,
  },
  {
    id: 'brejo', name: 'Brejo da Poça', subtitle: 'A água parada tem memória',
    desc: 'Uma poça que virou mar. Juncos, névoa e algo enorme respirando debaixo d\'água.',
    levels: [4, 6], bossLevel: 8, enemies: ['mosquito', 'lesma_acida', 'aranha_dagua', 'alfaiate'], elites: ['libelula_cacadora'], boss: 'sapo', music: -2,
  },
  {
    id: 'cogumelos', name: 'Bosque dos Cogumelos', subtitle: 'A luz que vem de baixo',
    desc: 'Chapéus gigantes que brilham no escuro, esporos que flutuam como neve. Algo costura tudo com fios brancos.',
    levels: [7, 9], bossLevel: 11, enemies: ['esporinho', 'besouro_fungo', 'mariposa_sombria', 'lesma_luz'], elites: ['aranha_lobo'], boss: 'tecela', music: 3,
  },
  {
    id: 'rosas', name: 'Canteiro das Rosas', subtitle: 'Beleza com espinhos',
    desc: 'Pétalas caindo como chuva vermelha. Lindo — e vigiado pelo exército da Imperatriz.',
    levels: [10, 12], bossLevel: 14, enemies: ['vespa_guarda', 'louva_cacador', 'pulgao_rosado', 'joaninha_merc'], elites: ['zangao'], boss: 'imperatriz', music: 5,
  },
  {
    id: 'galpao', name: 'O Galpão Esquecido', subtitle: 'De onde escorre a Névoa Amarga',
    desc: 'Pregos, latas e poeira dos Gigantes. A Névoa Amarga nasce aqui — e quem a guarda tem escamas.',
    levels: [13, 15], bossLevel: 17, enemies: ['barata', 'traca', 'lacraia', 'gorgulho'], elites: ['aranha_marrom'], boss: 'lagartixa', music: -4,
  },
];

export function regionDef(id: string): RegionDef {
  const r = REGIONS.find((x) => x.id === id);
  if (!r) throw new Error('Região desconhecida: ' + id);
  return r;
}

export const LORE = [
  'Os Gigantes foram embora da casa há muitos verões. O jardim ficou para nós.',
  'Mas agora uma Névoa Amarga escorre do Galpão, e os bichos do jardim estão enlouquecendo.',
  'Da Vila do Toco partem os Errantes: pequenos, teimosos e corajosos demais para o próprio tamanho.',
  'Atravessem as raízes, o brejo, o bosque e o canteiro. Encontrem a origem da Névoa.',
];
