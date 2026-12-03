// Eventos de texto nos mapas de região. Cada escolha chama a API do jogo e devolve o texto do resultado.
export interface EventAPI {
  tier: number;
  chance(p: number): boolean;
  healParty(pct: number): void;
  hurtParty(pct: number): void;
  seeds(n: number): boolean; // false se não tem sementes suficientes (n < 0)
  giveItem(rarityBoost: number): string;
  giveConsumable(id: string, n: number): string;
  giveXp(n: number): void;
  fight(): void;
}

export interface EventChoice { label: string; run: (api: EventAPI) => string }
export interface GameEvent { id: string; title: string; text: string; art: 'gota' | 'formiga' | 'teia' | 'cogumelo' | 'altar' | 'besouro'; choices: EventChoice[] }

export const EVENTS: GameEvent[] = [
  {
    id: 'gota', title: 'A Gota Gigante', art: 'gota',
    text: 'Equilibrada numa folha, uma gota de orvalho do tamanho de uma casa reflete o grupo inteiro — de cabeça para baixo.',
    choices: [
      { label: 'Beber da gota', run: (a) => { a.healParty(0.4); return 'Água fresca e doce. Todos recuperam 40% da vida.'; } },
      {
        label: 'Encarar o reflexo',
        run: (a) => {
          if (a.chance(0.55)) { a.giveXp(30 * a.tier); return 'No reflexo, vocês se veem mais velhos e sábios. O grupo ganha experiência.'; }
          return 'Só um reflexo. Bonito, mas só um reflexo.';
        },
      },
      { label: 'Seguir em frente', run: () => 'A gota fica para trás, brilhando.' },
    ],
  },
  {
    id: 'formiga', title: 'A Formiga Perdida', art: 'formiga',
    text: 'Uma formiguinha tenta carregar uma migalha dez vezes maior que ela. Ela olha para vocês com olhos enormes.',
    choices: [
      {
        label: 'Ajudar a carregar',
        run: (a) => {
          a.hurtParty(0.08);
          a.seeds(18 * a.tier);
          const c = a.giveConsumable('nectar', 2);
          return `Pesado! Mas a colônia agradece: ${18 * a.tier} sementes e ${c}.`;
        },
      },
      { label: 'Cobrar pela ajuda', run: (a) => { a.seeds(10 * a.tier); return `Ela paga ${10 * a.tier} sementes, meio emburrada.`; } },
      { label: 'Ignorar', run: () => 'Ela continua tentando. Talvez um dia consiga.' },
    ],
  },
  {
    id: 'teia', title: 'Teia Abandonada', art: 'teia',
    text: 'Uma teia rasgada balança ao vento. Presos nela, embrulhinhos de seda… e alguma coisa brilhando.',
    choices: [
      {
        label: 'Revirar os embrulhos',
        run: (a) => {
          if (a.chance(0.6)) return `Entre restos de seda, vocês acham: ${a.giveItem(1)}.`;
          a.fight();
          return 'A teia não estava tão abandonada assim…';
        },
      },
      { label: 'Cortar um fio e seguir', run: (a) => { a.giveConsumable('hortela', 1); return 'Presa no fio havia uma Folha de Hortelã. Melhor que nada.'; } },
    ],
  },
  {
    id: 'cogumelo', title: 'Cogumelo Suspeito', art: 'cogumelo',
    text: 'Um cogumelo pintadinho, cheiroso e muito, muito convidativo. Ele parece sorrir.',
    choices: [
      {
        label: 'Dar uma mordida',
        run: (a) => {
          if (a.chance(0.5)) { a.healParty(0.6); a.giveXp(20 * a.tier); return 'Delicioso! Todos se sentem renovados e mais espertos.'; }
          a.hurtParty(0.18);
          return 'Ai. O cogumelo sorria por um motivo. Todos perdem um pouco de vida.';
        },
      },
      { label: 'Coletar esporos', run: (a) => { const c = a.giveConsumable('polen_doce', 1); return `Com cuidado, vocês guardam ${c}.`; } },
      { label: 'Nem pensar', run: () => 'Sábia decisão. Provavelmente.' },
    ],
  },
  {
    id: 'altar', title: 'Altar de Pétalas', art: 'altar',
    text: 'Pedrinhas arrumadas em círculo, pétalas frescas e sementes deixadas como oferenda. Alguém cuida deste lugar.',
    choices: [
      {
        label: 'Oferecer 25 sementes',
        run: (a) => {
          if (!a.seeds(-25)) return 'Vocês não têm sementes suficientes. O altar parece decepcionado.';
          return `As pétalas se abrem e revelam um presente: ${a.giveItem(2)}.`;
        },
      },
      { label: 'Rezar em silêncio', run: (a) => { a.healParty(0.25); return 'Uma brisa morna passa. Todos recuperam 25% da vida.'; } },
      { label: 'Pegar as oferendas', run: (a) => { a.seeds(12 * a.tier); a.hurtParty(0.12); return `${12 * a.tier} sementes a mais… e uma sensação ruim. Um espinho cai sobre o grupo.`; } },
    ],
  },
  {
    id: 'besouro', title: 'O Mascate Dorminhoco', art: 'besouro',
    text: 'Um besouro velho ronca encostado numa mochila de casca de noz. Coisas interessantes aparecem pela fresta.',
    choices: [
      {
        label: 'Pegar um item de fininho',
        run: (a) => {
          if (a.chance(0.5)) return `Ninguém viu. Vocês levam: ${a.giveItem(0)}.`;
          a.fight();
          return 'O ronco para. Ele acordou — e trouxe amigos.';
        },
      },
      { label: 'Deixar uma semente de presente', run: (a) => { a.seeds(-1); a.giveXp(15 * a.tier); return 'Gentileza nunca é desperdício. O grupo se sente mais experiente.'; } },
    ],
  },
];
