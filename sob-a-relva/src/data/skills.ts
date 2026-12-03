import type { SkillDef, WeaponType } from './types.ts';

const S: SkillDef[] = [
  // ---------- ataques básicos (um por tipo de arma) ----------
  { id: 'b_clava', name: 'Bordoada', desc: 'Golpe pesado com a clava. Toque no tempo certo para acertar em cheio. Gera 1 Seiva.', cost: 0, target: 'enemy', anim: 'melee', vfx: 'smash', power: 1, stat: 'atk', element: 'impacto', qte: true, basic: true },
  { id: 'b_espinho', name: 'Estocada', desc: 'Perfura com o espinho. Toque no tempo certo para acertar em cheio. Gera 1 Seiva.', cost: 0, target: 'enemy', anim: 'melee', vfx: 'pierce', power: 1, stat: 'atk', element: 'perfurar', qte: true, basic: true },
  { id: 'b_cajado', name: 'Cajadada Viva', desc: 'Golpe com o cajado carregado de seiva (usa Essência). Gera 1 Seiva.', cost: 0, target: 'enemy', anim: 'melee', vfx: 'smash', power: 0.92, stat: 'mag', element: 'natureza', qte: true, basic: true },
  { id: 'b_fuso', name: 'Chicote de Seda', desc: 'Lança um fio de seda afiado (usa Essência). Gera 1 Seiva.', cost: 0, target: 'enemy', anim: 'ranged', vfx: 'silk', power: 0.92, stat: 'mag', element: 'seda', qte: true, basic: true },
  { id: 'b_arco', name: 'Disparo de Espinho', desc: 'Dispara uma flecha de espinho. Gera 1 Seiva.', cost: 0, target: 'enemy', anim: 'ranged', vfx: 'thorns', power: 1, stat: 'atk', element: 'perfurar', qte: true, basic: true },
  { id: 'b_frasco', name: 'Arremesso de Pólen', desc: 'Atira uma cápsula de pólen que estoura (usa Essência). Gera 1 Seiva.', cost: 0, target: 'enemy', anim: 'ranged', vfx: 'pollen', power: 0.92, stat: 'mag', element: 'natureza', qte: true, basic: true },
  // Pó das Asas (mariposas e borboletas não empunham armas: o pó define o elemento do ataque)
  { id: 'b_po_natureza', name: 'Rajada de Pólen', desc: 'Bate as asas e lança uma rajada de pólen (usa Essência). Gera 1 Seiva.', cost: 0, target: 'enemy', anim: 'ranged', vfx: 'pollen', power: 0.95, stat: 'mag', element: 'natureza', qte: true, basic: true },
  { id: 'b_po_fogo', name: 'Rajada de Cinzas', desc: 'Cinza ainda quente que gruda e queima (usa Essência). Pode queimar. Gera 1 Seiva.', cost: 0, target: 'enemy', anim: 'ranged', vfx: 'fire', power: 0.95, stat: 'mag', element: 'fogo', qte: true, basic: true, effects: [{ status: 'queimadura', on: 'target', turns: 2, chance: 0.25, k: 0.25, stat: 'mag' }] },
  { id: 'b_po_veneno', name: 'Nuvem de Esporos', desc: 'Esporos roxos que ardem na garganta (usa Essência). Pode envenenar. Gera 1 Seiva.', cost: 0, target: 'enemy', anim: 'ranged', vfx: 'spores', power: 0.9, stat: 'mag', element: 'veneno', qte: true, basic: true, effects: [{ status: 'veneno', on: 'target', turns: 3, chance: 0.35, k: 0.25, stat: 'mag' }] },
  { id: 'b_po_seda', name: 'Véu de Lua', desc: 'Pó prateado que pesa nas patas (usa Essência). Pode deixar Lento. Gera 1 Seiva.', cost: 0, target: 'enemy', anim: 'ranged', vfx: 'dust', power: 0.95, stat: 'mag', element: 'seda', qte: true, basic: true, effects: [{ status: 'lento', on: 'target', turns: 2, chance: 0.3 }] },
  { id: 'b_po_som', name: 'Escamas Zumbidoras', desc: 'Escamas de vitral que vibram e cortam o ar (usa Essência). Pode cegar. Gera 1 Seiva.', cost: 0, target: 'enemy', anim: 'ranged', vfx: 'sonic', power: 1, stat: 'mag', element: 'som', qte: true, basic: true, effects: [{ status: 'cego', on: 'target', turns: 2, chance: 0.2 }] },
  { id: 'defender', name: 'Encolher', desc: 'Encolhe as patas e se protege: recebe metade do dano até o próximo turno. Gera 1 Seiva.', cost: 0, target: 'self', anim: 'buff', vfx: 'shield', effects: [{ status: 'encolhido', on: 'self', turns: 1 }] },

  // ---------- habilidades de raça ----------
  { id: 'r_rolar', name: 'Bola de Terra', desc: 'Rola uma bola de terra compactada contra o inimigo. Pode atordoar.', cost: 3, target: 'enemy', anim: 'ranged', vfx: 'roll', power: 1.4, stat: 'atk', element: 'impacto', effects: [{ status: 'atordoado', on: 'target', turns: 1, chance: 0.3 }] },
  { id: 'r_colonia', name: 'Chamado da Colônia', desc: 'Um enxame de primas formigas morde inimigos aleatórios 5 vezes.', cost: 4, target: 'randomEnemies', hits: 5, anim: 'cast', vfx: 'swarm', power: 0.4, stat: 'atk', element: 'corte' },
  { id: 'r_revoada', name: 'Revoada', desc: 'Uma nuvem de escamas coloridas cura o grupo e deixa todos Velozes.', cost: 3, target: 'allAllies', anim: 'buff', vfx: 'pollen', heal: 0.75, effects: [{ status: 'veloz', on: 'allies', turns: 2 }] },
  { id: 'r_bote', name: 'Bote Fatal', desc: 'Um bote de louva-a-deus: dano altíssimo e grande chance de crítico.', cost: 4, target: 'enemy', anim: 'melee', vfx: 'claw', power: 2, stat: 'atk', element: 'corte', critBonus: 35, qte: true },
  { id: 'r_po', name: 'Pó Hipnótico', desc: 'Sacode as asas: cega os inimigos e pode fazê-los cochilar.', cost: 4, target: 'allEnemies', anim: 'cast', vfx: 'dust', power: 0.5, stat: 'mag', element: 'natureza', effects: [{ status: 'cego', on: 'target', turns: 2, chance: 0.7 }, { status: 'atordoado', on: 'target', turns: 1, chance: 0.2 }] },
  { id: 'r_rasante', name: 'Voo Rasante', desc: 'Atravessa a linha inimiga cortando todos e fica Veloz.', cost: 4, target: 'allEnemies', anim: 'melee', vfx: 'slash', power: 0.9, stat: 'atk', element: 'corte', effects: [{ status: 'veloz', on: 'self', turns: 2 }] },
  { id: 'r_sorte', name: 'Brilho da Sorte', desc: 'As pintas brilham: o grupo fica Focado e recupera um pouco de vida.', cost: 3, target: 'allAllies', anim: 'buff', vfx: 'light', healPct: 0.12, effects: [{ status: 'foco', on: 'allies', turns: 3 }] },
  { id: 'r_canto', name: 'Serenata', desc: 'Um canto que dá +1 de Seiva aos companheiros e deixa todos Velozes.', cost: 3, target: 'allAllies', anim: 'buff', vfx: 'sonic', seivaGain: 1, effects: [{ status: 'veloz', on: 'allies', turns: 2 }] },
  { id: 'r_ferroada', name: 'Ferroada', desc: 'Crava o ferrão: dano e veneno forte por 3 turnos.', cost: 3, target: 'enemy', anim: 'melee', vfx: 'sting', power: 1.2, stat: 'atk', element: 'perfurar', qte: true, effects: [{ status: 'veneno', on: 'target', turns: 3, k: 0.4, stat: 'atk' }] },

  // ---------- Casca-Grossa ----------
  { id: 'c_provocar', name: 'Bater na Casca', desc: 'Bate na própria carapaça desafiando os inimigos: Provoca e ganha Quitina por 2 turnos.', cost: 2, target: 'self', anim: 'buff', vfx: 'shield', effects: [{ status: 'provocar', on: 'self', turns: 2 }, { status: 'quitina', on: 'self', turns: 2 }] },
  { id: 'c_chifrada', name: 'Investida de Chifre', desc: 'Investida com tudo. Pode atordoar.', cost: 3, target: 'enemy', anim: 'melee', vfx: 'smash', power: 1.6, stat: 'atk', element: 'impacto', qte: true, effects: [{ status: 'atordoado', on: 'target', turns: 1, chance: 0.3 }] },
  { id: 'c_muralha', name: 'Muralha de Quitina', desc: 'Todo o grupo ganha Quitina e um escudo baseado na sua Carapaça.', cost: 4, target: 'allAllies', anim: 'buff', vfx: 'shield', effects: [{ status: 'quitina', on: 'allies', turns: 3 }, { status: 'escudo', on: 'allies', turns: 3, k: 2.4, stat: 'def' }] },
  { id: 'c_sismo', name: 'Pisão Sísmico', desc: 'Faz a terra tremer: dano em todos os inimigos e pode deixá-los Lentos.', cost: 6, target: 'allEnemies', anim: 'melee', vfx: 'stomp', power: 1.25, stat: 'atk', element: 'impacto', effects: [{ status: 'lento', on: 'target', turns: 2, chance: 0.6 }] },

  // ---------- Ferrão ----------
  { id: 'f_dupla', name: 'Estocada Dupla', desc: 'Duas estocadas rápidas. Cada uma pode ser cronometrada.', cost: 2, target: 'enemy', hits: 2, anim: 'melee', vfx: 'pierce', power: 0.75, stat: 'atk', element: 'perfurar', qte: true },
  { id: 'f_urtiga', name: 'Seiva de Urtiga', desc: 'Lâmina untada de urtiga: dano e veneno por 3 turnos.', cost: 3, target: 'enemy', anim: 'melee', vfx: 'poison', power: 0.85, stat: 'atk', element: 'veneno', qte: true, effects: [{ status: 'veneno', on: 'target', turns: 3, k: 0.45, stat: 'atk' }] },
  { id: 'f_sombra', name: 'Sumir na Folhagem', desc: 'Some entre as folhas: fica Esquivo e Focado por 2 turnos.', cost: 2, target: 'self', anim: 'buff', vfx: 'dust', effects: [{ status: 'esquiva', on: 'self', turns: 2 }, { status: 'foco', on: 'self', turns: 2 }] },
  { id: 'f_misericordia', name: 'Golpe de Misericórdia', desc: 'Golpe certeiro. Dano dobrado em alvos com menos de 35% de vida.', cost: 5, target: 'enemy', anim: 'melee', vfx: 'slash', power: 2.1, stat: 'atk', element: 'perfurar', execute: 1, qte: true },

  // ---------- Xamã do Musgo ----------
  { id: 'x_seiva', name: 'Seiva Curativa', desc: 'Cura um aliado e remove venenos e males.', cost: 2, target: 'ally', anim: 'cast', vfx: 'heal', heal: 2.4, cleanse: true },
  { id: 'x_espinheiro', name: 'Espinheiro', desc: 'Espinhos brotam do chão sob o inimigo. Pode deixá-lo Lento.', cost: 3, target: 'enemy', anim: 'cast', vfx: 'thorns', power: 1.55, stat: 'mag', element: 'natureza', effects: [{ status: 'lento', on: 'target', turns: 2, chance: 0.5 }] },
  { id: 'x_esporos', name: 'Esporos Calmantes', desc: 'Cura o grupo e o deixa Regenerando por 3 turnos.', cost: 4, target: 'allAllies', anim: 'cast', vfx: 'heal', heal: 0.8, effects: [{ status: 'regen', on: 'allies', turns: 3, k: 0.5, stat: 'mag' }] },
  { id: 'x_renascer', name: 'Renascer da Semente', desc: 'Revive um aliado caído com metade da vida — ou cura muito um aliado de pé.', cost: 6, target: 'anyAlly', anim: 'cast', vfx: 'light', heal: 4, revive: 0.5 },

  // ---------- Tecelão ----------
  { id: 't_teia', name: 'Teia Pegajosa', desc: 'Prende o inimigo na teia: dano leve e Lento por 3 turnos.', cost: 2, target: 'enemy', anim: 'cast', vfx: 'web', power: 0.65, stat: 'mag', element: 'seda', effects: [{ status: 'lento', on: 'target', turns: 3 }] },
  { id: 't_casulo', name: 'Casulo', desc: 'Envolve um aliado num casulo que absorve dano.', cost: 3, target: 'ally', anim: 'cast', vfx: 'shield', effects: [{ status: 'escudo', on: 'target', turns: 3, k: 2.6, stat: 'mag' }] },
  { id: 't_fio', name: 'Fio Cortante', desc: 'Estica fios afiados pelo campo, ferindo todos os inimigos.', cost: 3, target: 'allEnemies', anim: 'cast', vfx: 'silk', power: 0.95, stat: 'mag', element: 'seda' },
  { id: 't_marionete', name: 'Marionete de Seda', desc: 'Controla o inimigo pelos fios: dano e grande chance de atordoar.', cost: 5, target: 'enemy', anim: 'cast', vfx: 'web', power: 1.4, stat: 'mag', element: 'seda', effects: [{ status: 'atordoado', on: 'target', turns: 1, chance: 0.7 }] },

  // ---------- Arqueiro de Espinhos ----------
  { id: 'a_certeiro', name: 'Tiro Certeiro', desc: 'Mira com calma: dano alto e muito mais chance de crítico.', cost: 2, target: 'enemy', anim: 'ranged', vfx: 'thorns', power: 1.5, stat: 'atk', element: 'perfurar', critBonus: 30, qte: true },
  { id: 'a_marcar', name: 'Marcar Presa', desc: 'Marca o alvo: ele recebe +30% de dano por 3 turnos.', cost: 2, target: 'enemy', anim: 'ranged', vfx: 'pierce', power: 0.5, stat: 'atk', element: 'perfurar', effects: [{ status: 'marcado', on: 'target', turns: 3 }] },
  { id: 'a_resina', name: 'Flecha de Resina', desc: 'Flecha melada de resina: pode atordoar e deixa Lento.', cost: 3, target: 'enemy', anim: 'ranged', vfx: 'acid', power: 1, stat: 'atk', element: 'natureza', qte: true, effects: [{ status: 'atordoado', on: 'target', turns: 1, chance: 0.4 }, { status: 'lento', on: 'target', turns: 2 }] },
  { id: 'a_chuva', name: 'Chuva de Espinhos', desc: 'Dispara para o alto: 5 espinhos caem em inimigos aleatórios.', cost: 4, target: 'randomEnemies', hits: 5, anim: 'ranged', vfx: 'thorns', power: 0.55, stat: 'atk', element: 'perfurar' },

  // ---------- Alquimista de Pólen ----------
  { id: 'q_acido', name: 'Néctar Ácido', desc: 'Néctar fermentado que corrói a carapaça: deixa o alvo Frágil.', cost: 2, target: 'enemy', anim: 'ranged', vfx: 'acid', power: 0.85, stat: 'mag', element: 'veneno', effects: [{ status: 'fragil', on: 'target', turns: 3 }] },
  { id: 'q_faisca', name: 'Faísca de Vaga-lume', desc: 'Uma faísca viva: dano de fogo alto e pode queimar.', cost: 3, target: 'enemy', anim: 'cast', vfx: 'fire', power: 1.8, stat: 'mag', element: 'fogo', effects: [{ status: 'queimadura', on: 'target', turns: 3, chance: 0.6, k: 0.3, stat: 'mag' }] },
  { id: 'q_bomba', name: 'Bomba de Pólen', desc: 'Estoura uma nuvem de pólen: dano em todos e pode cegar.', cost: 4, target: 'allEnemies', anim: 'ranged', vfx: 'pollen', power: 0.95, stat: 'mag', element: 'natureza', effects: [{ status: 'cego', on: 'target', turns: 2, chance: 0.4 }] },
  { id: 'q_elixir', name: 'Elixir Efervescente', desc: 'Todos ficam Fortalecidos por 3 turnos e ganham +1 de Seiva.', cost: 4, target: 'allAllies', anim: 'buff', vfx: 'buff', seivaGain: 1, effects: [{ status: 'forca', on: 'allies', turns: 3 }] },

  // ---------- inimigos ----------
  { id: 'e_mordida', name: 'Mordida', desc: '', cost: 0, target: 'enemy', anim: 'melee', vfx: 'bite', power: 1, stat: 'atk', element: 'corte' },
  { id: 'e_investida', name: 'Investida', desc: '', cost: 0, target: 'enemy', anim: 'melee', vfx: 'smash', power: 1.2, stat: 'atk', element: 'impacto' },
  { id: 'e_lanca', name: 'Lança de Espinho', desc: '', cost: 0, target: 'enemy', anim: 'melee', vfx: 'pierce', power: 1.1, stat: 'atk', element: 'perfurar' },
  { id: 'e_melada', name: 'Melada Doce', desc: '', cost: 0, target: 'ally', anim: 'cast', vfx: 'heal', heal: 1.8 },
  { id: 'e_rolar', name: 'Rolar', desc: '', cost: 0, target: 'enemy', anim: 'melee', vfx: 'roll', power: 1.3, stat: 'atk', element: 'impacto' },
  { id: 'e_enrolar', name: 'Enrolar-se', desc: '', cost: 0, target: 'self', anim: 'buff', vfx: 'shield', effects: [{ status: 'quitina', on: 'self', turns: 2 }] },
  { id: 'e_devorar', name: 'Devorar', desc: '', cost: 0, target: 'enemy', anim: 'melee', vfx: 'bite', power: 1.1, stat: 'atk', element: 'corte', drain: 0.5 },
  { id: 'e_pinca', name: 'Pinça de Cervo', desc: '', cost: 0, target: 'enemy', anim: 'melee', vfx: 'claw', power: 1.5, stat: 'atk', element: 'corte', effects: [{ status: 'atordoado', on: 'target', turns: 1, chance: 0.25 }] },
  { id: 'e_veneno', name: 'Mordida Venenosa', desc: '', cost: 0, target: 'enemy', anim: 'melee', vfx: 'poison', power: 0.9, stat: 'atk', element: 'veneno', effects: [{ status: 'veneno', on: 'target', turns: 3, k: 0.35, stat: 'atk' }] },
  { id: 'e_varredura', name: 'Varredura de Patas', desc: '', cost: 0, target: 'allEnemies', anim: 'melee', vfx: 'stomp', power: 0.8, stat: 'atk', element: 'impacto' },
  { id: 'e_frenesi', name: 'Frenesi de Mil Patas', desc: '', cost: 0, target: 'randomEnemies', hits: 3, anim: 'melee', vfx: 'claw', power: 0.75, stat: 'atk', element: 'corte', phase: 2 },
  { id: 'e_sugar', name: 'Sugar', desc: '', cost: 0, target: 'enemy', anim: 'melee', vfx: 'drain', power: 0.95, stat: 'atk', element: 'perfurar', drain: 0.6 },
  { id: 'e_acido', name: 'Gosma Ácida', desc: '', cost: 0, target: 'enemy', anim: 'ranged', vfx: 'acid', power: 0.9, stat: 'mag', element: 'veneno', effects: [{ status: 'fragil', on: 'target', turns: 2 }] },
  { id: 'e_teia', name: 'Rede de Teia', desc: '', cost: 0, target: 'enemy', anim: 'ranged', vfx: 'web', power: 0.6, stat: 'mag', element: 'seda', effects: [{ status: 'lento', on: 'target', turns: 2 }] },
  { id: 'e_salto', name: 'Salto Esmagador', desc: '', cost: 0, target: 'allEnemies', anim: 'melee', vfx: 'stomp', power: 0.95, stat: 'atk', element: 'impacto' },
  { id: 'e_lingua', name: 'Língua Pegajosa', desc: '', cost: 0, target: 'enemy', anim: 'ranged', vfx: 'tongue', power: 1.7, stat: 'atk', element: 'impacto' },
  { id: 'e_coaxar', name: 'Coaxar Trovejante', desc: '', cost: 0, target: 'allEnemies', anim: 'cast', vfx: 'sonic', power: 0.8, stat: 'mag', element: 'som', effects: [{ status: 'atordoado', on: 'target', turns: 1, chance: 0.25 }], phase: 2 },
  { id: 'e_esporos', name: 'Nuvem de Esporos', desc: '', cost: 0, target: 'allEnemies', anim: 'cast', vfx: 'spores', power: 0.5, stat: 'mag', element: 'veneno', effects: [{ status: 'veneno', on: 'target', turns: 2, k: 0.3, stat: 'mag', chance: 0.7 }] },
  { id: 'e_luz', name: 'Luz Pálida', desc: '', cost: 0, target: 'allAllies', anim: 'cast', vfx: 'light', heal: 0.9 },
  { id: 'e_po', name: 'Pó Sombrio', desc: '', cost: 0, target: 'allEnemies', anim: 'cast', vfx: 'dust', power: 0.45, stat: 'mag', element: 'natureza', effects: [{ status: 'cego', on: 'target', turns: 2, chance: 0.5 }] },
  { id: 'e_casulo', name: 'Casulo Pálido', desc: '', cost: 0, target: 'enemy', anim: 'ranged', vfx: 'web', power: 0.8, stat: 'mag', element: 'seda', effects: [{ status: 'atordoado', on: 'target', turns: 1, chance: 0.6 }] },
  { id: 'e_filhotes', name: 'Enxame de Filhotes', desc: '', cost: 0, target: 'randomEnemies', hits: 4, anim: 'cast', vfx: 'swarm', power: 0.55, stat: 'atk', element: 'corte', phase: 2 },
  { id: 'e_ferroada', name: 'Ferroada', desc: '', cost: 0, target: 'enemy', anim: 'melee', vfx: 'sting', power: 1.05, stat: 'atk', element: 'perfurar', effects: [{ status: 'veneno', on: 'target', turns: 3, k: 0.3, stat: 'atk' }] },
  { id: 'e_foice', name: 'Golpe de Foice', desc: '', cost: 0, target: 'enemy', anim: 'melee', vfx: 'claw', power: 1.55, stat: 'atk', element: 'corte', critBonus: 20 },
  { id: 'e_enxame', name: 'Chamar o Enxame', desc: '', cost: 0, target: 'randomEnemies', hits: 5, anim: 'cast', vfx: 'swarm', power: 0.5, stat: 'atk', element: 'perfurar' },
  { id: 'e_furia', name: 'Fúria Real', desc: '', cost: 0, target: 'self', anim: 'buff', vfx: 'buff', effects: [{ status: 'forca', on: 'self', turns: 3 }, { status: 'veloz', on: 'self', turns: 3 }], phase: 2 },
  { id: 'e_couraca', name: 'Couraça', desc: '', cost: 0, target: 'self', anim: 'buff', vfx: 'shield', effects: [{ status: 'quitina', on: 'self', turns: 2 }, { status: 'escudo', on: 'self', turns: 2, k: 2, stat: 'def' }] },
  { id: 'e_roer', name: 'Roer', desc: '', cost: 0, target: 'enemy', anim: 'melee', vfx: 'bite', power: 1, stat: 'atk', element: 'corte', effects: [{ status: 'fragil', on: 'target', turns: 2, chance: 0.5 }] },
  { id: 'e_traca', name: 'Comer Memórias', desc: '', cost: 0, target: 'enemy', anim: 'cast', vfx: 'drain', power: 0.9, stat: 'mag', element: 'natureza', seivaDrain: 2 },
  { id: 'e_chicote', name: 'Chicote de Língua', desc: '', cost: 0, target: 'randomEnemies', hits: 3, anim: 'ranged', vfx: 'tongue', power: 0.85, stat: 'atk', element: 'impacto' },
  { id: 'e_esmagar', name: 'Mordida Esmagadora', desc: '', cost: 0, target: 'enemy', anim: 'melee', vfx: 'bite', power: 1.9, stat: 'atk', element: 'impacto' },
  { id: 'e_cauda', name: 'Nova Cauda', desc: '', cost: 0, target: 'self', anim: 'buff', vfx: 'heal', healPct: 0.12, effects: [{ status: 'forca', on: 'self', turns: 3 }], phase: 2 },
  { id: 'e_zumbido', name: 'Zumbido Atordoante', desc: '', cost: 0, target: 'allEnemies', anim: 'cast', vfx: 'sonic', power: 0.7, stat: 'mag', element: 'som', effects: [{ status: 'atordoado', on: 'target', turns: 1, chance: 0.15 }] },
  { id: 'e_fogo_fatuo', name: 'Fogo-Fátuo', desc: '', cost: 0, target: 'enemy', anim: 'cast', vfx: 'fire', power: 1.2, stat: 'mag', element: 'fogo', effects: [{ status: 'queimadura', on: 'target', turns: 2, k: 0.25, stat: 'mag', chance: 0.5 }] },
  { id: 'e_nevoa', name: 'Névoa Amarga', desc: '', cost: 0, target: 'allEnemies', anim: 'cast', vfx: 'spores', power: 0.6, stat: 'mag', element: 'veneno', effects: [{ status: 'veneno', on: 'target', turns: 3, k: 0.3, stat: 'mag', chance: 0.6 }] },
];

export const SKILLS: Record<string, SkillDef> = Object.fromEntries(S.map((s) => [s.id, s]));

export function skill(id: string): SkillDef {
  const s = SKILLS[id];
  if (!s) throw new Error('Habilidade desconhecida: ' + id);
  return s;
}

export const BASIC_BY_WEAPON: Record<WeaponType, string> = {
  clava: 'b_clava', espinho: 'b_espinho', cajado: 'b_cajado', fuso: 'b_fuso', arco: 'b_arco', frasco: 'b_frasco', po: 'b_po_natureza',
};
