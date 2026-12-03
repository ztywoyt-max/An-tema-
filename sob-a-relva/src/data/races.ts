import type { ClassDef, RaceDef } from './types.ts';

export const RACES: RaceDef[] = [
  {
    id: 'besouro', name: 'Besouro',
    desc: 'Couraça grossa e teimosia de pedra. Aguenta o tranco e não arreda a pata.',
    bonus: { hp: 12, def: 3, spd: -1 },
    passive: { id: 'elitro', name: 'Élitro Blindado', desc: 'O primeiro golpe recebido em cada batalha causa só metade do dano.' },
    skill: 'r_rolar',
    grip: 'hand',
    natural: { kind: 'chifre', name: 'Bainha do Chifre', desc: 'Capas e pontas encaixadas no chifre.' },
    look: { kind: 'bug', abdomen: 'round', head: 'beetle', wings: 'elytra', antennae: 'club', eyes: 0.85, horn: true, thorax: 1.1 },
    variants: [
      { name: 'Rinoceronte da Noite', body: '#3d3554', secondary: '#5b4b82', accent: '#b2a4e0', eye: '#2a2033' },
      { name: 'Escaravelho Âmbar', body: '#7a4e22', secondary: '#c8842f', accent: '#f4cb6c', eye: '#2a1a10' },
      { name: 'Jade Iridescente', body: '#2b5a48', secondary: '#3f9270', accent: '#a6e6c0', eye: '#1b2a24', patch: { horn: false, mandibles: true } },
      { name: 'Cobre Queimado', body: '#62301f', secondary: '#a8532e', accent: '#eaa06a', eye: '#1e1410' },
    ],
  },
  {
    id: 'formiga', name: 'Formiga',
    desc: 'Forte para o tamanho, leal até o fim. Luta melhor perto dos seus.',
    bonus: { atk: 2, hp: 4, def: 1 },
    passive: { id: 'colonia', name: 'Força Coletiva', desc: '+8% de dano para cada aliado de pé ao seu lado.' },
    skill: 'r_colonia',
    grip: 'mouth',
    natural: { kind: 'presas', name: 'Presas', desc: 'Capas afiadas para as mandíbulas. Formigas carregam a arma na boca.' },
    look: { kind: 'bug', abdomen: 'ant', head: 'round', wings: 'none', antennae: 'elbow', eyes: 0.72, mandibles: true, thorax: 0.9 },
    variants: [
      { name: 'Formiga-de-Fogo', body: '#8c2f22', secondary: '#b9452f', accent: '#ec8b5c', eye: '#1a0f0c' },
      { name: 'Carpinteira', body: '#2e2622', secondary: '#4a3d35', accent: '#9a8272', eye: '#2a2018' },
      { name: 'Saúva Dourada', body: '#93652a', secondary: '#c48e3e', accent: '#efcb7e', eye: '#24160c' },
      { name: 'Formiga Fantasma', body: '#9fb1a8', secondary: '#cbd9d1', accent: '#ffffff', eye: '#2c4a66' },
    ],
  },
  {
    id: 'louva', name: 'Louva-a-deus',
    desc: 'Paciente como uma folha parada. Quando ataca, é de uma vez só.',
    bonus: { atk: 3, crit: 6, def: -1 },
    passive: { id: 'bote', name: 'Bote Preciso', desc: 'Golpes críticos causam dano dobrado (em vez de +60%).' },
    skill: 'r_bote',
    grip: 'claw',
    natural: { kind: 'laminas', name: 'Gume das Foices', desc: 'Lâminas presas às patas raptoriais.' },
    look: { kind: 'bug', abdomen: 'oval', head: 'triangle', wings: 'folded', antennae: 'long', eyes: 1.05, arms: 'raptor', thorax: 1.25 },
    variants: [
      { name: 'Folha Verde', body: '#5a9638', secondary: '#7dbd52', accent: '#cbee8e', eye: '#3c5a1c' },
      { name: 'Orquídea', body: '#e0a0bf', secondary: '#f2c8da', accent: '#fff2f7', eye: '#7a2f5c' },
      { name: 'Galho Seco', body: '#86663f', secondary: '#a8865e', accent: '#d8be94', eye: '#3a2a1a' },
      { name: 'Fantasma Pálido', body: '#bdb594', secondary: '#ded6b6', accent: '#fffbe8', eye: '#4a6a4a' },
    ],
  },
  {
    id: 'mariposa', name: 'Mariposa',
    desc: 'Filha da lua e do pó. Não empunha armas: luta com o Pó das Asas.',
    bonus: { mag: 3, eva: 6 },
    passive: { id: 'po', name: 'Pó das Asas', desc: 'Quem a atacar corpo a corpo tem 25% de chance de ficar Cego.' },
    skill: 'r_po',
    grip: 'none',
    natural: { kind: 'asas', name: 'Ornato das Asas', desc: 'Escamas e pinturas que mudam o pó que cai das asas.' },
    look: { kind: 'bug', abdomen: 'fuzzy', head: 'round', wings: 'scaled', antennae: 'feather', eyes: 1, fuzz: true, pattern: 'eyespots' },
    variants: [
      { name: 'Lua Verde', body: '#d6e6c0', secondary: '#a6d38a', accent: '#f1cf72', eye: '#24301f', wing: '#b7e29a' },
      { name: 'Atlas', body: '#87472a', secondary: '#c56c3a', accent: '#f2dcb4', eye: '#1a1010', wing: '#cc7a44' },
      { name: 'Cinza de Lareira', body: '#7a7068', secondary: '#9a9088', accent: '#ece4da', eye: '#2a2030', wing: '#a89e93' },
      { name: 'Rosada', body: '#f0b8b0', secondary: '#f4c66a', accent: '#fff0d0', eye: '#5a2030', wing: '#f2a2b6' },
    ],
  },
  {
    id: 'libelula', name: 'Libélula',
    desc: 'O vento tem pressa e ela também. Primeira a chegar, primeira a golpear.',
    bonus: { spd: 3, eva: 3 },
    passive: { id: 'rasante', name: 'Arrancada', desc: 'Sempre age primeiro no começo da batalha.' },
    skill: 'r_rasante',
    grip: 'hand',
    natural: { kind: 'asaLamina', name: 'Gume das Asas', desc: 'Bordas cortantes para as quatro asas.' },
    look: { kind: 'bug', abdomen: 'long', head: 'wide', wings: 'dragonfly', antennae: 'short', eyes: 1.4, thorax: 0.95 },
    variants: [
      { name: 'Azul-Celeste', body: '#2c6aab', secondary: '#4c9fd8', accent: '#c2e8ff', eye: '#43b8cc', wing: '#d8f0ff' },
      { name: 'Rubi', body: '#a2282a', secondary: '#d6493a', accent: '#ffb6a6', eye: '#d65a3c', wing: '#ffe6dc' },
      { name: 'Esmeralda', body: '#26754a', secondary: '#48ad6e', accent: '#c4f2cc', eye: '#56c870', wing: '#e2ffe9' },
      { name: 'Ouro Velho', body: '#9a7420', secondary: '#d6a52e', accent: '#fff0a4', eye: '#c8962c', wing: '#fff6d8' },
    ],
  },
  {
    id: 'joaninha', name: 'Joaninha',
    desc: 'Pintinhas de sorte e um coração enorme. Ninguém sabe como ela sempre escapa.',
    bonus: { hp: 8, def: 1, crit: 2 },
    passive: { id: 'sorte', name: 'Sorte Pintada', desc: 'Uma vez por batalha, sobrevive a um golpe fatal com 1 de vida. Encontra mais sementes.' },
    skill: 'r_sorte',
    grip: 'hand',
    natural: { kind: 'elitro', name: 'Pintura do Élitro', desc: 'Vernizes e placas para a carapaça pintada.' },
    look: { kind: 'bug', abdomen: 'round', head: 'small', wings: 'elytra', antennae: 'club', eyes: 0.85, pattern: 'spots', thorax: 0.95 },
    variants: [
      { name: 'Sete-Pintas', body: '#2a2220', secondary: '#d8322a', accent: '#1e1614', eye: '#151010' },
      { name: 'Dourada', body: '#2a2220', secondary: '#e8a020', accent: '#2a1a10', eye: '#151010' },
      { name: 'Arlequim', body: '#2a2224', secondary: '#2e2628', accent: '#d8322a', eye: '#151010' },
      { name: 'Rosa-Chá', body: '#3a2a2e', secondary: '#ec8ea2', accent: '#5a2a3a', eye: '#151010' },
    ],
  },
  {
    id: 'grilo', name: 'Grilo',
    desc: 'Músico das noites. Seu canto anima os amigos e acelera o coração.',
    bonus: { spd: 2, mag: 1, hp: 4 },
    passive: { id: 'canto', name: 'Abertura', desc: 'Começa a batalha com +2 de Seiva e dá +1 aos aliados.' },
    skill: 'r_canto',
    grip: 'hand',
    natural: { kind: 'arcoPerna', name: 'Arco da Perna', desc: 'O arco que o grilo esfrega na asa para cantar.' },
    look: { kind: 'bug', abdomen: 'oval', head: 'round', wings: 'folded', antennae: 'long', eyes: 0.9, legs: 'jumper' },
    variants: [
      { name: 'Grilo-do-Campo', body: '#3a2e26', secondary: '#5a4636', accent: '#c9a070', eye: '#1a120c' },
      { name: 'Esperança', body: '#58983a', secondary: '#7ac052', accent: '#d8f0a0', eye: '#2e4a16' },
      { name: 'Areia', body: '#b38f55', secondary: '#d4b07a', accent: '#f0dcb0', eye: '#3a2a1a' },
      { name: 'Noturno', body: '#2a3050', secondary: '#3e4670', accent: '#9aa8e0', eye: '#15182a' },
    ],
  },
  {
    id: 'vespa', name: 'Vespa',
    desc: 'Orgulhosa, ágil e perigosa. Cada ataque pode deixar um presente amargo.',
    bonus: { atk: 2, spd: 1, crit: 3 },
    passive: { id: 'ferrao', name: 'Ferrão Natural', desc: 'Ataques básicos têm 30% de chance de envenenar.' },
    skill: 'r_ferroada',
    grip: 'hand',
    natural: { kind: 'ferrao', name: 'Capa do Ferrão', desc: 'Pontas e venenos para o ferrão.' },
    look: { kind: 'bug', abdomen: 'pointed', head: 'round', wings: 'membrane', antennae: 'curved', eyes: 1, pattern: 'stripes', stinger: true, mandibles: true },
    variants: [
      { name: 'Amarela', body: '#2a2016', secondary: '#f0b020', accent: '#2a2016', eye: '#3a2a10' },
      { name: 'Marimbondo-Caboclo', body: '#5a3018', secondary: '#c8682a', accent: '#3a1e10', eye: '#24120a' },
      { name: 'Vespa-Azul', body: '#1e2a4a', secondary: '#3a5aa0', accent: '#9ab8f0', eye: '#101830' },
      { name: 'Vespa-Rubra', body: '#3a1414', secondary: '#c03030', accent: '#1a0a0a', eye: '#1a0808' },
    ],
  },
  {
    id: 'borboleta', name: 'Borboleta',
    desc: 'Leveza que engana. Não empunha armas: cada batida de asa espalha pó e cura os amigos.',
    bonus: { mag: 2, spd: 2, eva: 3 },
    passive: { id: 'polinizar', name: 'Polinizar', desc: 'Ataques básicos curam o aliado mais ferido em 35% do dano causado.' },
    skill: 'r_revoada',
    grip: 'none',
    natural: { kind: 'asas', name: 'Ornato das Asas', desc: 'Escamas e pinturas que mudam o pó que cai das asas.' },
    look: { kind: 'bug', abdomen: 'long', head: 'round', wings: 'butterfly', antennae: 'club', eyes: 1.05, proboscis: true, thorax: 0.85, pattern: 'veins' },
    variants: [
      { name: 'Monarca', body: '#2a1e1a', secondary: '#3a2a22', accent: '#ffffff', eye: '#1a1010', wing: '#ee8a24' },
      { name: 'Morfo-Azul', body: '#1e2236', secondary: '#2a3048', accent: '#bfe8ff', eye: '#0e1220', wing: '#2f8ee8', patch: { pattern: 'bands' } },
      { name: 'Rabo-de-Andorinha', body: '#2a2418', secondary: '#3a3020', accent: '#3a7ad8', eye: '#151008', wing: '#f2d23a', patch: { tails: true, pattern: 'stripes' } },
      { name: 'Asa-de-Vidro', body: '#3a2a26', secondary: '#5a3a30', accent: '#f0a0a8', eye: '#201410', wing: '#e8f2f4', patch: { pattern: 'glass' } },
      { name: 'Coruja', body: '#4a3626', secondary: '#6a4e36', accent: '#f2d08a', eye: '#1a120a', wing: '#8a6844', patch: { pattern: 'eyespots' } },
    ],
  },
];

export const CLASSES: ClassDef[] = [
  {
    id: 'casca', name: 'Casca-Grossa', role: 'Protetor',
    desc: 'Fica na frente, atrai os golpes e protege o grupo com carapaça e escudos.',
    weapon: 'clava',
    base: { hp: 80, atk: 11, def: 9, mag: 6, spd: 8, crit: 4, eva: 3 },
    growth: { hp: 11, atk: 2, def: 1.8, mag: 1, spd: 0.4, crit: 0.1, eva: 0 },
    skills: [{ id: 'c_provocar', level: 1 }, { id: 'c_chifrada', level: 3 }, { id: 'c_muralha', level: 5 }, { id: 'c_sismo', level: 8 }],
    start: { arma: 'graveto', cabeca: 'chapeu_bolota', corpo: 'tunica_folha' },
  },
  {
    id: 'ferrao', name: 'Ferrão', role: 'Duelista',
    desc: 'Rápido e letal. Envenena, some na folhagem e finaliza quem estiver fraco.',
    weapon: 'espinho',
    base: { hp: 58, atk: 13, def: 5, mag: 6, spd: 12, crit: 12, eva: 10 },
    growth: { hp: 8, atk: 2.6, def: 1, mag: 1, spd: 0.7, crit: 0.3, eva: 0.2 },
    skills: [{ id: 'f_dupla', level: 1 }, { id: 'f_urtiga', level: 3 }, { id: 'f_sombra', level: 5 }, { id: 'f_misericordia', level: 8 }],
    start: { arma: 'espinho_rosa', manto: 'manto_petala' },
  },
  {
    id: 'xama', name: 'Xamã do Musgo', role: 'Curandeiro',
    desc: 'Fala com raízes e esporos. Cura, regenera e traz os caídos de volta.',
    weapon: 'cajado',
    base: { hp: 62, atk: 7, def: 6, mag: 13, spd: 9, crit: 4, eva: 5 },
    growth: { hp: 8.5, atk: 1.2, def: 1.2, mag: 2.5, spd: 0.5, crit: 0.1, eva: 0.1 },
    skills: [{ id: 'x_seiva', level: 1 }, { id: 'x_espinheiro', level: 3 }, { id: 'x_esporos', level: 5 }, { id: 'x_renascer', level: 8 }],
    start: { arma: 'galho_raiz', cabeca: 'capuz_petala' },
  },
  {
    id: 'tecelao', name: 'Tecelão', role: 'Controlador',
    desc: 'Mestre da seda. Prende, desacelera e controla os inimigos como marionetes.',
    weapon: 'fuso',
    base: { hp: 58, atk: 7, def: 6, mag: 13, spd: 10, crit: 5, eva: 6 },
    growth: { hp: 7.5, atk: 1.2, def: 1.1, mag: 2.6, spd: 0.55, crit: 0.1, eva: 0.15 },
    skills: [{ id: 't_teia', level: 1 }, { id: 't_casulo', level: 3 }, { id: 't_fio', level: 5 }, { id: 't_marionete', level: 8 }],
    start: { arma: 'fuso_seda', manto: 'manto_petala' },
  },
  {
    id: 'arqueiro', name: 'Arqueiro de Espinhos', role: 'Atirador',
    desc: 'Arco de capim e mira de gavião. Marca a presa e faz chover espinhos.',
    weapon: 'arco',
    base: { hp: 56, atk: 13, def: 5, mag: 7, spd: 11, crit: 10, eva: 8 },
    growth: { hp: 7.5, atk: 2.5, def: 1, mag: 1.2, spd: 0.6, crit: 0.25, eva: 0.15 },
    skills: [{ id: 'a_certeiro', level: 1 }, { id: 'a_marcar', level: 3 }, { id: 'a_resina', level: 5 }, { id: 'a_chuva', level: 8 }],
    start: { arma: 'arco_capim', cabeca: 'chapeu_bolota' },
  },
  {
    id: 'alquimista', name: 'Alquimista de Pólen', role: 'Destruidor',
    desc: 'Néctar ácido, faíscas de vaga-lume e bombas de pólen. Explosivo — literalmente.',
    weapon: 'frasco',
    base: { hp: 54, atk: 6, def: 5, mag: 14, spd: 9, crit: 6, eva: 5 },
    growth: { hp: 7, atk: 1.1, def: 1, mag: 2.8, spd: 0.5, crit: 0.15, eva: 0.1 },
    skills: [{ id: 'q_acido', level: 1 }, { id: 'q_faisca', level: 3 }, { id: 'q_bomba', level: 5 }, { id: 'q_elixir', level: 8 }],
    start: { arma: 'casca_polen', corpo: 'tunica_folha' },
  },
];

export function race(id: string): RaceDef {
  const r = RACES.find((x) => x.id === id);
  if (!r) throw new Error('Raça desconhecida: ' + id);
  return r;
}

export function cls(id: string): ClassDef {
  const c = CLASSES.find((x) => x.id === id);
  if (!c) throw new Error('Classe desconhecida: ' + id);
  return c;
}

export const NAMES = [
  'Zuzu', 'Brotinho', 'Quitino', 'Ferrugem', 'Orvalha', 'Melindro', 'Pipoca', 'Tico', 'Graveto', 'Seivinha',
  'Luzia', 'Zumba', 'Pólen', 'Cascudo', 'Fiapo', 'Garoa', 'Jacinto', 'Bolota', 'Ciscó', 'Trevo',
  'Musgo', 'Pitanga', 'Pintada', 'Zéfiro', 'Lírio', 'Caruncho', 'Nina', 'Bento', 'Amora', 'Tatá',
  'Espiga', 'Formosa', 'Cipó', 'Grão', 'Ninfa', 'Jabu', 'Taioba', 'Urtiga', 'Sereno', 'Brisa',
];
