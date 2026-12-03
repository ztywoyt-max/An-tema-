import type { ConsumableDef, ItemBase, StatKey } from './types.ts';

// Nada de espadas: tudo é achado no jardim — gravetos, espinhos, cacos, tampinhas e restos dos Gigantes.
const I: ItemBase[] = [
  // ---- clavas (Casca-Grossa)
  { id: 'graveto', name: 'Graveto Nodoso', slot: 'arma', weapon: 'clava', tier: 1, desc: 'Um graveto cheio de nós, com um broto teimoso na ponta.', stats: { atk: 3 }, look: { shape: 'graveto', c1: '#8a6a44', c2: '#6fa244' } },
  { id: 'clava_bolota', name: 'Clava de Bolota', slot: 'arma', weapon: 'clava', tier: 2, desc: 'Uma bolota inteira amarrada a um cabo de raiz.', stats: { atk: 7, def: 1 }, look: { shape: 'bolota', c1: '#7a5634', c2: '#b9853f', c3: '#6b4a2a' } },
  { id: 'martelo_seixo', name: 'Martelo de Seixo', slot: 'arma', weapon: 'clava', tier: 3, desc: 'Um seixo de rio preso com fibra de capim. Pesado e honesto.', stats: { atk: 12, def: 1 }, look: { shape: 'seixo', c1: '#7a5634', c2: '#9aa2a8', c3: '#c9b98a' } },
  { id: 'maca_pinha', name: 'Maça de Pinha', slot: 'arma', weapon: 'clava', tier: 4, desc: 'Escamas de pinha duras como pedra.', stats: { atk: 17, def: 2 }, look: { shape: 'pinha', c1: '#6b4a2a', c2: '#9a6436', c3: '#5a3a1e' } },
  { id: 'osso_pardal', name: 'Fêmur de Pardal', slot: 'arma', weapon: 'clava', tier: 5, desc: 'Um osso de passarinho. Os mais velhos dizem que dá azar. Os inimigos concordam.', stats: { atk: 24, crit: 4 }, look: { shape: 'osso', c1: '#ece2c8', c2: '#d6c8a4', glow: '#fff4cc' } },
  // ---- espinhos (Ferrão)
  { id: 'espinho_rosa', name: 'Espinho de Roseira', slot: 'arma', weapon: 'espinho', tier: 1, desc: 'Curvo e afiado, arrancado da roseira velha.', stats: { atk: 3, crit: 2 }, look: { shape: 'espinho', c1: '#8a3a2a', c2: '#c86a4a' } },
  { id: 'lasca_vidro', name: 'Lasca de Vidro', slot: 'arma', weapon: 'espinho', tier: 2, desc: 'Um caco de garrafa verde, enrolado em folha no cabo.', stats: { atk: 7, crit: 4 }, look: { shape: 'vidro', c1: '#6f9a54', c2: '#bfe6b0', glow: '#e8ffe0' } },
  { id: 'agulha_pinheiro', name: 'Agulha de Pinheiro', slot: 'arma', weapon: 'espinho', tier: 3, desc: 'Longa, fina e com cheiro de resina.', stats: { atk: 11, spd: 1, crit: 4 }, look: { shape: 'agulha', c1: '#3f6a3a', c2: '#7aa85a' } },
  { id: 'alfinete', name: 'Alfinete Enferrujado', slot: 'arma', weapon: 'espinho', tier: 4, desc: 'Arma dos Gigantes. A ferrugem só deixa mais malvado.', stats: { atk: 16, crit: 6 }, look: { shape: 'alfinete', c1: '#9aa0a8', c2: '#c8562e', c3: '#b04a3a' } },
  { id: 'caco_espelho', name: 'Caco de Espelho', slot: 'arma', weapon: 'espinho', tier: 5, desc: 'Reflete o céu. Quem olha demais esquece de se defender.', stats: { atk: 22, crit: 9, eva: 3 }, look: { shape: 'espelho', c1: '#bcd6e6', c2: '#ffffff', glow: '#e6f6ff' } },
  // ---- cajados (Xamã)
  { id: 'galho_raiz', name: 'Galho de Raiz', slot: 'arma', weapon: 'cajado', tier: 1, desc: 'Uma raiz torta que ainda pulsa de seiva.', stats: { mag: 3, hp: 4 }, look: { shape: 'raiz', c1: '#7a5634', c2: '#8cc05a' } },
  { id: 'cajado_dente', name: 'Cajado de Dente-de-leão', slot: 'arma', weapon: 'cajado', tier: 2, desc: 'Cada sopro solta sementes que curam.', stats: { mag: 7, hp: 6 }, look: { shape: 'dente', c1: '#8aa05a', c2: '#f6f2e4' } },
  { id: 'bordao_samambaia', name: 'Bordão de Samambaia', slot: 'arma', weapon: 'cajado', tier: 3, desc: 'O broto enrolado guarda segredos antigos.', stats: { mag: 11, hp: 10 }, look: { shape: 'samambaia', c1: '#4a7a3a', c2: '#7ab85a' } },
  { id: 'cajado_orvalho', name: 'Cajado da Gota Eterna', slot: 'arma', weapon: 'cajado', tier: 4, desc: 'Uma gota de orvalho que nunca evapora brilha no topo.', stats: { mag: 16, hp: 14 }, look: { shape: 'gota', c1: '#6a5236', c2: '#9fe0f4', glow: '#d8f6ff' } },
  { id: 'raiz_ancestral', name: 'Raiz Ancestral', slot: 'arma', weapon: 'cajado', tier: 5, desc: 'Arrancada do coração do Velho Carvalho, com uma flor eterna.', stats: { mag: 22, hp: 20 }, look: { shape: 'ancestral', c1: '#5a3e26', c2: '#f2a0c0', glow: '#ffe0ee' } },
  // ---- fusos (Tecelão)
  { id: 'fuso_seda', name: 'Fuso de Seda', slot: 'arma', weapon: 'fuso', tier: 1, desc: 'Um palito com seda de casulo enrolada.', stats: { mag: 3, spd: 1 }, look: { shape: 'fuso', c1: '#9a7a54', c2: '#f4eee0' } },
  { id: 'carretel', name: 'Carretel de Linha', slot: 'arma', weapon: 'fuso', tier: 2, desc: 'Um carretel dos Gigantes, com linha vermelha.', stats: { mag: 7, spd: 1 }, look: { shape: 'carretel', c1: '#c9a46a', c2: '#c83a3a' } },
  { id: 'fuso_teia', name: 'Fuso de Teia Orvalhada', slot: 'arma', weapon: 'fuso', tier: 3, desc: 'Teia com gotinhas que brilham como contas.', stats: { mag: 11, eva: 3 }, look: { shape: 'fuso', c1: '#7a6a5a', c2: '#dfeaf2', glow: '#bfe8ff' } },
  { id: 'agulha_costura', name: 'Agulha de Costura', slot: 'arma', weapon: 'fuso', tier: 4, desc: 'Agulha de verdade, com linha dourada.', stats: { mag: 16, spd: 2 }, look: { shape: 'costura', c1: '#b8c0c8', c2: '#f0c040' } },
  { id: 'fuso_lua', name: 'Fuso de Fio-de-Lua', slot: 'arma', weapon: 'fuso', tier: 5, desc: 'Fiado com luar numa noite sem nuvens.', stats: { mag: 22, eva: 5 }, look: { shape: 'fuso', c1: '#4a4a6a', c2: '#e8f0ff', glow: '#cfe0ff' } },
  // ---- arcos (Arqueiro)
  { id: 'arco_capim', name: 'Arco de Capim', slot: 'arma', weapon: 'arco', tier: 1, desc: 'Uma folha de capim dobrada e uma fibra esticada.', stats: { atk: 3, spd: 1 }, look: { shape: 'capim', c1: '#7aa84a', c2: '#e8e0c8' } },
  { id: 'arco_junco', name: 'Arco de Junco', slot: 'arma', weapon: 'arco', tier: 2, desc: 'Junco do brejo, flexível e firme.', stats: { atk: 7, crit: 3 }, look: { shape: 'junco', c1: '#a89050', c2: '#e8e0c8' } },
  { id: 'arco_pena', name: 'Arco de Pena de Pardal', slot: 'arma', weapon: 'arco', tier: 3, desc: 'A haste de uma pena caída. Leve como o vento.', stats: { atk: 11, spd: 2 }, look: { shape: 'pena', c1: '#8a6a4a', c2: '#c8a888', c3: '#e8e0c8' } },
  { id: 'arco_grampo', name: 'Arco de Grampo', slot: 'arma', weapon: 'arco', tier: 4, desc: 'Um grampo de cabelo dos Gigantes. Tensão perfeita.', stats: { atk: 16, crit: 5 }, look: { shape: 'grampo', c1: '#3a3a42', c2: '#e8e0c8' } },
  { id: 'arco_corda', name: 'Arco de Corda de Violão', slot: 'arma', weapon: 'arco', tier: 5, desc: 'A corda ainda canta quando dispara.', stats: { atk: 22, crit: 8 }, look: { shape: 'violao', c1: '#c8a040', c2: '#f0e8d0', glow: '#fff0b0' } },
  // ---- frascos (Alquimista)
  { id: 'casca_polen', name: 'Casca de Semente com Pólen', slot: 'arma', weapon: 'frasco', tier: 1, desc: 'Uma cápsula de semente cheia de pólen espirrento.', stats: { mag: 3, crit: 2 }, look: { shape: 'semente', c1: '#9a7a44', c2: '#f4cf4a' } },
  { id: 'orvalho_engarrafado', name: 'Orvalho Engarrafado', slot: 'arma', weapon: 'frasco', tier: 2, desc: 'Uma gota presa numa casquinha transparente.', stats: { mag: 7, hp: 4 }, look: { shape: 'frasco', c1: '#a8d8e8', c2: '#5ab0d0', glow: '#d8f6ff' } },
  { id: 'tampinha_fumegante', name: 'Tampinha Fumegante', slot: 'arma', weapon: 'frasco', tier: 3, desc: 'Uma tampinha de garrafa virada em caldeirão.', stats: { mag: 11, crit: 4 }, look: { shape: 'tampinha', c1: '#c83a2a', c2: '#9fe05a', glow: '#d8ffb0' } },
  { id: 'lanterna_vagalume', name: 'Lanterna de Vaga-lume', slot: 'arma', weapon: 'frasco', tier: 4, desc: 'Um vaga-lume amigo mora aqui dentro. Ele gosta de explodir coisas.', stats: { mag: 16, spd: 1 }, look: { shape: 'lanterna', c1: '#b89a5a', c2: '#ffe066', glow: '#fff3a0' } },
  { id: 'frasco_ambar', name: 'Frasco de Âmbar Vivo', slot: 'arma', weapon: 'frasco', tier: 5, desc: 'Âmbar que ainda escorre, quente como o sol.', stats: { mag: 22, crit: 6 }, look: { shape: 'ambar', c1: '#e89a20', c2: '#ffd070', glow: '#ffe6a0' } },

  // ---- Pó das Asas (mariposas e borboletas: não empunham armas)
  { id: 'po_polen', name: 'Pólen Espirrento', slot: 'arma', weapon: 'po', tier: 1, desc: 'Pólen dourado de margarida. Faz qualquer um espirrar.', stats: { mag: 3, eva: 1 }, basic: 'b_po_natureza', element: 'natureza', look: { shape: 'po', c1: '#e8b8c8', c2: '#f4d040', glow: '#fff0a0' } },
  { id: 'po_cinza', name: 'Cinza de Lareira', slot: 'arma', weapon: 'po', tier: 2, desc: 'Cinza que nunca esfria de todo. Cheira a fogão a lenha.', stats: { mag: 7 }, basic: 'b_po_fogo', element: 'fogo', look: { shape: 'po', c1: '#8a7a70', c2: '#ff8a3a', glow: '#ffb070' } },
  { id: 'po_esporo', name: 'Esporo Roxo', slot: 'arma', weapon: 'po', tier: 2, desc: 'Colhido de um cogumelo que ninguém deveria cheirar.', stats: { mag: 6, crit: 2 }, basic: 'b_po_veneno', element: 'veneno', look: { shape: 'po', c1: '#6a4a7a', c2: '#c080f0', glow: '#d8a8ff' } },
  { id: 'po_lua', name: 'Pó de Lua', slot: 'arma', weapon: 'po', tier: 3, desc: 'Pó prateado que só cai das asas em noites claras.', stats: { mag: 11, eva: 3 }, basic: 'b_po_seda', element: 'seda', look: { shape: 'po', c1: '#5a6a8a', c2: '#e8f0ff', glow: '#d8e8ff' } },
  { id: 'po_vitral', name: 'Pó de Vitral', slot: 'arma', weapon: 'po', tier: 4, desc: 'Lascas coloridas de uma janela de igreja, finas como escamas.', stats: { mag: 16, spd: 1 }, basic: 'b_po_som', element: 'som', look: { shape: 'po', c1: '#3a7ac8', c2: '#8fd6ff', glow: '#c8f0ff' } },
  { id: 'po_estrela', name: 'Poeira de Estrela Cadente', slot: 'arma', weapon: 'po', tier: 5, desc: 'Caiu do céu e ainda está quente. Brilha mesmo de dia.', stats: { mag: 22, crit: 6 }, basic: 'b_po_fogo', element: 'fogo', look: { shape: 'po', c1: '#3a2a5a', c2: '#ffe070', glow: '#fff4c0' } },

  // ---- peças naturais (exclusivas de cada espécie)
  // Besouro: chifre
  { id: 'bainha_noz', name: 'Bainha de Casca de Noz', slot: 'natural', natural: 'chifre', races: ['besouro'], tier: 1, desc: 'Encaixa no chifre como uma luva.', stats: { def: 2, atk: 1 }, look: { shape: 'bainha', c1: '#8a6036', c2: '#5a3a1e' } },
  { id: 'ponta_quartzo', name: 'Ponta de Quartzo', slot: 'natural', natural: 'chifre', races: ['besouro'], tier: 2, desc: 'Um cristal de quartzo amarrado na ponta do chifre.', stats: { atk: 4, crit: 2 }, look: { shape: 'quartzo', c1: '#e8e0f0', c2: '#b8a8d8' } },
  { id: 'chifre_prego', name: 'Chifre de Prego Torto', slot: 'natural', natural: 'chifre', races: ['besouro'], tier: 3, desc: 'Um prego dos Gigantes, dobrado no formato certo.', stats: { atk: 7, def: 2 }, look: { shape: 'prego', c1: '#9aa0a8', c2: '#c8562e' } },
  { id: 'chifre_solar', name: 'Chifre do Sol Poente', slot: 'natural', natural: 'chifre', races: ['besouro'], tier: 5, desc: 'Âmbar polido que guarda a última luz do dia.', stats: { atk: 12, def: 4 }, look: { shape: 'solar', c1: '#f0a020', c2: '#ffe080', glow: '#ffd070' } },
  // Formiga: presas
  { id: 'presas_espinho', name: 'Presas de Espinho', slot: 'natural', natural: 'presas', races: ['formiga'], tier: 1, desc: 'Espinhos encaixados nas mandíbulas.', stats: { atk: 2, crit: 1 }, look: { shape: 'espinho', c1: '#8a3a2a', c2: '#c86a4a' } },
  { id: 'presas_caco', name: 'Presas de Caco', slot: 'natural', natural: 'presas', races: ['formiga'], tier: 2, desc: 'Caquinhos de garrafa verde. Mordida que corta.', stats: { atk: 4, crit: 3 }, look: { shape: 'caco', c1: '#6f9a54', c2: '#bfe6b0' } },
  { id: 'serrilha_tampinha', name: 'Serrilha de Tampinha', slot: 'natural', natural: 'presas', races: ['formiga'], tier: 3, desc: 'A borda dentada de uma tampinha, dobrada em duas.', stats: { atk: 7, def: 1 }, look: { shape: 'serra', c1: '#c83a2a', c2: '#e8e0d0' } },
  { id: 'presas_ambar', name: 'Presas de Âmbar', slot: 'natural', natural: 'presas', races: ['formiga'], tier: 5, desc: 'Âmbar afiado que derrete na mordida.', stats: { atk: 11, crit: 5 }, look: { shape: 'ambar', c1: '#e89a20', c2: '#ffd070', glow: '#ffe6a0' } },
  // Louva-a-deus: lâminas nas foices
  { id: 'fio_capim', name: 'Fio de Capim', slot: 'natural', natural: 'laminas', races: ['louva'], tier: 1, desc: 'Folha de capim afiada amarrada às foices.', stats: { atk: 2, crit: 2 }, look: { shape: 'capim', c1: '#7aa84a', c2: '#c8e890' } },
  { id: 'serrilha_vidro', name: 'Serrilha de Vidro', slot: 'natural', natural: 'laminas', races: ['louva'], tier: 2, desc: 'Lascas de vidro coladas com resina.', stats: { atk: 4, crit: 4 }, look: { shape: 'vidro', c1: '#8ac0a8', c2: '#e0fff0' } },
  { id: 'foice_lua', name: 'Foice Crescente', slot: 'natural', natural: 'laminas', races: ['louva'], tier: 3, desc: 'Uma lua minguante de lata, curva como um sorriso.', stats: { atk: 7, crit: 5 }, look: { shape: 'lua', c1: '#c8c8d0', c2: '#f0f0ff' } },
  { id: 'gume_espelho', name: 'Gume de Espelho', slot: 'natural', natural: 'laminas', races: ['louva'], tier: 5, desc: 'Reflete o golpe antes de ele chegar.', stats: { atk: 11, crit: 8 }, look: { shape: 'espelho', c1: '#bcd6e6', c2: '#ffffff', glow: '#e6f6ff' } },
  // Mariposa e Borboleta: ornato das asas
  { id: 'escamas_prata', name: 'Escamas Prateadas', slot: 'natural', natural: 'asas', races: ['mariposa', 'borboleta'], tier: 1, desc: 'Escamas que refletem a lua.', stats: { mag: 2, eva: 2 }, look: { shape: 'prata', c1: '#d8e0e8', c2: '#ffffff' } },
  { id: 'ocelos', name: 'Ocelos Hipnóticos', slot: 'natural', natural: 'asas', races: ['mariposa', 'borboleta'], tier: 2, desc: 'Olhos pintados que encaram de volta.', stats: { mag: 4, eva: 3 }, look: { shape: 'ocelos', c1: '#2a1a10', c2: '#f2c040', c3: '#ffffff' } },
  { id: 'vitral_orvalho', name: 'Vitral de Orvalho', slot: 'natural', natural: 'asas', races: ['mariposa', 'borboleta'], tier: 3, desc: 'Gotas presas nas escamas, como contas de vidro.', stats: { mag: 7, eva: 4 }, look: { shape: 'orvalho', c1: '#9fe0f4', c2: '#ffffff', glow: '#d8f6ff' } },
  { id: 'asas_aurora', name: 'Asas de Aurora', slot: 'natural', natural: 'asas', races: ['mariposa', 'borboleta'], tier: 5, desc: 'Escamas que mudam de cor como o céu ao amanhecer.', stats: { mag: 11, eva: 6 }, look: { shape: 'aurora', c1: '#ff8ac8', c2: '#8af0ff', glow: '#fff0ff' } },
  // Libélula: gume das asas
  { id: 'bordas_afiadas', name: 'Bordas Afiadas', slot: 'natural', natural: 'asaLamina', races: ['libelula'], tier: 1, desc: 'As bordas das asas lixadas na pedra.', stats: { atk: 2, spd: 1 }, look: { shape: 'borda', c1: '#c8d8e0', c2: '#ffffff' } },
  { id: 'gume_mica', name: 'Gume de Mica', slot: 'natural', natural: 'asaLamina', races: ['libelula'], tier: 2, desc: 'Lâminas finíssimas de mica, quase invisíveis.', stats: { atk: 4, spd: 1 }, look: { shape: 'mica', c1: '#d8c8a0', c2: '#fff8e0' } },
  { id: 'asas_navalha', name: 'Asas-Navalha', slot: 'natural', natural: 'asaLamina', races: ['libelula'], tier: 3, desc: 'Lascas de lâmina de barbear dos Gigantes.', stats: { atk: 7, spd: 2 }, look: { shape: 'navalha', c1: '#9aa8b8', c2: '#e8f0ff' } },
  { id: 'asas_relampago', name: 'Asas de Relâmpago', slot: 'natural', natural: 'asaLamina', races: ['libelula'], tier: 5, desc: 'Zunem tão rápido que soltam faíscas.', stats: { atk: 10, spd: 3 }, look: { shape: 'raio', c1: '#ffe060', c2: '#ffffff', glow: '#fff4a0' } },
  // Joaninha: élitro
  { id: 'verniz_resina', name: 'Verniz de Resina', slot: 'natural', natural: 'elitro', races: ['joaninha'], tier: 1, desc: 'Uma camada brilhante que endurece a carapaça.', stats: { def: 2, hp: 6 }, look: { shape: 'verniz', c1: '#f0a040', c2: '#ffe0a0' } },
  { id: 'pintas_brasa', name: 'Pintas de Brasa', slot: 'natural', natural: 'elitro', races: ['joaninha'], tier: 2, desc: 'As pintas brilham como carvão aceso.', stats: { def: 3, mag: 3 }, look: { shape: 'brasa', c1: '#ff7a2a', c2: '#ffd070', glow: '#ffb060' } },
  { id: 'elitro_lata', name: 'Élitro de Lata', slot: 'natural', natural: 'elitro', races: ['joaninha'], tier: 3, desc: 'Placas recortadas de uma lata de sardinha.', stats: { def: 6, hp: 10 }, look: { shape: 'lata', c1: '#a8b0b8', c2: '#5a6470' } },
  { id: 'elitro_trevo', name: 'Élitro do Trevo de Quatro', slot: 'natural', natural: 'elitro', races: ['joaninha'], tier: 5, desc: 'Pintas em forma de trevo. A sorte nunca falha.', stats: { def: 9, hp: 16, crit: 3 }, look: { shape: 'trevo', c1: '#5ac060', c2: '#c8ffb0', glow: '#d8ffc0' } },
  // Grilo: arco da perna
  { id: 'arco_crina', name: 'Arco de Crina', slot: 'natural', natural: 'arcoPerna', races: ['grilo'], tier: 1, desc: 'Um fio de crina de cavalo esticado na perna.', stats: { mag: 2, spd: 1 }, look: { shape: 'crina', c1: '#7a5634', c2: '#e8dcc0' } },
  { id: 'arco_afinado', name: 'Arco de Junco Afinado', slot: 'natural', natural: 'arcoPerna', races: ['grilo'], tier: 2, desc: 'Afinado em Lá. Ou quase.', stats: { mag: 4, spd: 1 }, look: { shape: 'junco', c1: '#a89050', c2: '#f0e8c8' } },
  { id: 'arco_harpa', name: 'Arco de Corda de Harpa', slot: 'natural', natural: 'arcoPerna', races: ['grilo'], tier: 3, desc: 'Cada nota faz as folhas tremerem.', stats: { mag: 7, spd: 2 }, look: { shape: 'harpa', c1: '#c8a040', c2: '#fff0c0' } },
  { id: 'arco_luar', name: 'Arco do Luar', slot: 'natural', natural: 'arcoPerna', races: ['grilo'], tier: 5, desc: 'Toca a canção que a lua cantava antes dos Gigantes.', stats: { mag: 10, spd: 3, hp: 8 }, look: { shape: 'luar', c1: '#8a9ad8', c2: '#e8f0ff', glow: '#cfe0ff' } },
  // Vespa: ferrão
  { id: 'capa_espinho', name: 'Capa de Espinho', slot: 'natural', natural: 'ferrao', races: ['vespa'], tier: 1, desc: 'Um espinho oco encaixado no ferrão.', stats: { atk: 2, crit: 2 }, look: { shape: 'espinho', c1: '#8a3a2a', c2: '#c86a4a' } },
  { id: 'ferrao_urtiga', name: 'Ferrão de Urtiga', slot: 'natural', natural: 'ferrao', races: ['vespa'], tier: 2, desc: 'Arde só de olhar.', stats: { atk: 4, crit: 3 }, look: { shape: 'urtiga', c1: '#4a8a3a', c2: '#a8e070' } },
  { id: 'agulha_veneno', name: 'Agulha Envenenada', slot: 'natural', natural: 'ferrao', races: ['vespa'], tier: 3, desc: 'Uma gota roxa pendurada na ponta.', stats: { atk: 7, crit: 4 }, look: { shape: 'veneno', c1: '#9aa0a8', c2: '#b26fe0', glow: '#d8a8ff' } },
  { id: 'ferrao_cristal', name: 'Ferrão de Cristal', slot: 'natural', natural: 'ferrao', races: ['vespa'], tier: 5, desc: 'Transparente, frio e definitivo.', stats: { atk: 11, crit: 7 }, look: { shape: 'cristal', c1: '#bfe8f8', c2: '#ffffff', glow: '#e6f6ff' } },

  // ---- cabeça
  { id: 'chapeu_bolota', name: 'Chapéu de Bolota', slot: 'cabeca', tier: 1, desc: 'O clássico. Todo errante tem um.', stats: { def: 2, hp: 4 }, look: { shape: 'bolota', c1: '#8a6036', c2: '#b88a52' } },
  { id: 'capuz_petala', name: 'Capuz de Pétala', slot: 'cabeca', tier: 1, desc: 'Uma pétala macia que cheira a manhã.', stats: { mag: 2, eva: 2 }, look: { shape: 'petala', c1: '#e88aa8', c2: '#f6c2d2' } },
  { id: 'chapeu_trevo', name: 'Chapéu de Trevo', slot: 'cabeca', tier: 2, desc: 'Três folhas de trevo costuradas. Quatro seria sorte demais.', stats: { def: 3, hp: 8 }, look: { shape: 'trevo', c1: '#4f8a3a', c2: '#7ab85a' } },
  { id: 'elmo_concha', name: 'Elmo de Concha', slot: 'cabeca', tier: 3, desc: 'Concha de caracol vazia. Bem vazia. Esperamos.', stats: { def: 6, hp: 10 }, look: { shape: 'concha', c1: '#c8a070', c2: '#8a5a3a' } },
  { id: 'elmo_tampinha', name: 'Elmo de Tampinha', slot: 'cabeca', tier: 4, desc: 'Tampinha de refrigerante dos Gigantes, amassada no formato certo.', stats: { def: 8, atk: 3 }, look: { shape: 'tampinha', c1: '#c83a2a', c2: '#e8e0d0' } },
  { id: 'coroa_dente', name: 'Coroa de Dente-de-leão', slot: 'cabeca', tier: 5, desc: 'Coroa de sementes que nunca voam.', stats: { mag: 6, def: 6, hp: 16 }, look: { shape: 'coroa', c1: '#f0e8d0', c2: '#f4c040', glow: '#fff8d8' } },
  // ---- corpo
  { id: 'tunica_folha', name: 'Túnica de Folha', slot: 'corpo', tier: 1, desc: 'Folha fresca amarrada com fibra.', stats: { def: 2, hp: 6 }, look: { shape: 'folha', c1: '#6fa244', c2: '#4a7a2e' } },
  { id: 'couraca_semente', name: 'Couraça de Semente', slot: 'corpo', tier: 2, desc: 'Metades de casca de semente de girassol.', stats: { def: 5, hp: 8 }, look: { shape: 'semente', c1: '#3a3430', c2: '#e8e0d0' } },
  { id: 'escamas_pinha', name: 'Escamas de Pinha', slot: 'corpo', tier: 3, desc: 'Escamas sobrepostas, resistentes e cheirosas.', stats: { def: 8, hp: 12 }, look: { shape: 'pinha', c1: '#8a5a32', c2: '#5a3a1e' } },
  { id: 'cota_lantejoula', name: 'Cota de Lantejoulas', slot: 'corpo', tier: 4, desc: 'Lantejoulas perdidas de uma roupa de festa. Brilha e protege.', stats: { def: 9, eva: 4, mag: 3 }, look: { shape: 'lantejoula', c1: '#6a7ac8', c2: '#c8d8ff', glow: '#e8f0ff' } },
  { id: 'peitoral_botao', name: 'Peitoral de Botão', slot: 'corpo', tier: 5, desc: 'Um botão de casaco inteiro. Quatro furos, zero medo.', stats: { def: 14, hp: 20 }, look: { shape: 'botao', c1: '#b08a5a', c2: '#7a5a3a' } },
  // ---- manto
  { id: 'manto_petala', name: 'Manto de Pétala', slot: 'manto', tier: 1, desc: 'Pétala de rosa caída, macia e vistosa.', stats: { eva: 3, hp: 3 }, look: { shape: 'petala', c1: '#d8485a', c2: '#f08a96' } },
  { id: 'manto_folha_seca', name: 'Manto de Folha Seca', slot: 'manto', tier: 2, desc: 'Estala quando anda. Ótimo para se esconder no outono.', stats: { def: 2, eva: 3 }, look: { shape: 'folhaSeca', c1: '#c27a32', c2: '#8a4a22' } },
  { id: 'capa_asa', name: 'Capa de Asa de Mariposa', slot: 'manto', tier: 3, desc: 'Um pedaço de asa caída, com um olho pintado.', stats: { mag: 4, eva: 5 }, look: { shape: 'asa', c1: '#a8805a', c2: '#3a2a20', c3: '#f0d8a0' } },
  { id: 'capa_teia', name: 'Capa de Teia', slot: 'manto', tier: 4, desc: 'Leve como neblina, resistente como promessa.', stats: { spd: 2, eva: 5 }, look: { shape: 'teia', c1: '#e8f0f4', c2: '#a8c8d8' } },
  { id: 'manto_pena', name: 'Manto de Pena', slot: 'manto', tier: 5, desc: 'Uma pena azul de gaio. Dizem que ensina a voar.', stats: { spd: 3, eva: 7, hp: 10 }, look: { shape: 'pena', c1: '#3a78c8', c2: '#1a2a4a', c3: '#e8f0ff' } },
  // ---- amuleto
  { id: 'gota_orvalho', name: 'Gota de Orvalho', slot: 'amuleto', tier: 1, desc: 'Uma gota presa num fio. Reflete coragem.', stats: { hp: 8 }, look: { shape: 'gota', c1: '#9fe0f4', c2: '#e8fbff' } },
  { id: 'semente_brilho', name: 'Semente Brilhante', slot: 'amuleto', tier: 2, desc: 'Brilha fraquinho no escuro.', stats: { mag: 4, crit: 2 }, look: { shape: 'semente', c1: '#e8c040', c2: '#fff0a0', glow: '#fff3b0' } },
  { id: 'micanga', name: 'Miçanga Azul', slot: 'amuleto', tier: 3, desc: 'Conta de colar dos Gigantes. Pesada, mas linda.', stats: { spd: 2, eva: 3, hp: 6 }, look: { shape: 'micanga', c1: '#3a6ad8', c2: '#9ac0ff' } },
  { id: 'dente_rato', name: 'Dente de Rato', slot: 'amuleto', tier: 4, desc: 'Troféu de quem sobreviveu ao Galpão.', stats: { atk: 6, crit: 4 }, look: { shape: 'dente', c1: '#f0e0b0', c2: '#c8a060' } },
  { id: 'ambar', name: 'Pedaço de Âmbar', slot: 'amuleto', tier: 5, desc: 'Um mosquito antigo dorme lá dentro.', stats: { hp: 15, atk: 4, mag: 4 }, look: { shape: 'ambar', c1: '#e89a20', c2: '#ffd070', glow: '#ffe6a0' } },
];

export const ITEMS: Record<string, ItemBase> = Object.fromEntries(I.map((i) => [i.id, i]));
export const ITEM_LIST = I;

export function itemBase(id: string): ItemBase {
  const b = ITEMS[id];
  if (!b) throw new Error('Item desconhecido: ' + id);
  return b;
}

export const AFFIXES: { id: string; name: string; stat: StatKey; per: number }[] = [
  { id: 'orvalho', name: 'do Orvalho', stat: 'hp', per: 5 },
  { id: 'formiga', name: 'da Formiga', stat: 'atk', per: 1.6 },
  { id: 'besouro', name: 'do Besouro', stat: 'def', per: 1.2 },
  { id: 'vagalume', name: 'do Vaga-lume', stat: 'mag', per: 1.6 },
  { id: 'vento', name: 'do Vento', stat: 'spd', per: 0.7 },
  { id: 'louva', name: 'do Louva-a-deus', stat: 'crit', per: 1.4 },
  { id: 'mariposa', name: 'da Mariposa', stat: 'eva', per: 1.3 },
];

export const CONSUMABLES: ConsumableDef[] = [
  { id: 'nectar', name: 'Gota de Néctar', desc: 'Recupera 45% da vida de um aliado.', price: 14, target: 'ally', healPct: 0.45, look: { shape: 'gota', c1: '#f4b840', c2: '#ffe8a0' } },
  { id: 'mel', name: 'Mel Cristalizado', desc: 'Recupera toda a vida de um aliado.', price: 42, target: 'ally', healPct: 1, look: { shape: 'mel', c1: '#e8a020', c2: '#ffd870' } },
  { id: 'polen_doce', name: 'Pólen Doce', desc: 'Dá +3 de Seiva a um aliado.', price: 18, target: 'ally', seiva: 3, look: { shape: 'polen', c1: '#f4d040', c2: '#fff0a0' } },
  { id: 'hortela', name: 'Folha de Hortelã', desc: 'Remove venenos e males e cura 15%.', price: 12, target: 'ally', cleanse: true, healPct: 0.15, look: { shape: 'hortela', c1: '#5ab870', c2: '#a8e8b0' } },
  { id: 'resina', name: 'Resina Explosiva', desc: 'Atira resina que estoura em todos os inimigos (dano fixo).', price: 30, target: 'allEnemies', damage: 38, look: { shape: 'resina', c1: '#c87a2a', c2: '#ffb050' } },
  { id: 'fenix', name: 'Semente de Fênix', desc: 'Revive um aliado caído com metade da vida.', price: 60, target: 'anyAlly', revive: 0.5, look: { shape: 'fenix', c1: '#e8502a', c2: '#ffd040', glow: '#fff0b0' } },
];

export const CONS: Record<string, ConsumableDef> = Object.fromEntries(CONSUMABLES.map((c) => [c.id, c]));
