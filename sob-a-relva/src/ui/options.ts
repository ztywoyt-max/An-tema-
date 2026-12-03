// Opções: volumes, ajuda de reflexo (QTE), velocidade de batalha, tela cheia e apagar progresso.
import { setVolumes, sfx } from '../core/audio.ts';
import { clear, h } from '../core/dom.ts';
import { deleteSave, saveSettings, settings } from '../game/state.ts';
import { toTitle } from '../scenes/title.ts';
import { button, confirmBox, modal } from './kit.ts';

export function openOptions(): void {
  const body = h('div', { class: 'col', style: 'gap:12px' });
  const slider = (label: string, get: () => number, set: (v: number) => void) => {
    const inp = h('input', { type: 'range', min: '0', max: '1', step: '0.05', value: String(get()) }) as HTMLInputElement;
    inp.addEventListener('input', () => {
      set(Number(inp.value));
      setVolumes(settings.sfx, settings.music);
      saveSettings();
    });
    inp.addEventListener('change', () => sfx('hit'));
    return h('div', null, h('div', { class: 'label' }, label), inp);
  };
  const chips = <T extends string | number>(label: string, opts: [T, string][], get: () => T, set: (v: T) => void, note?: () => string) => {
    const wrap = h('div');
    const draw = () => {
      clear(wrap);
      const row = h('div', { class: 'chips' });
      for (const [v, lb] of opts) {
        row.append(h('button', { class: 'chip' + (get() === v ? ' on' : ''), onclick: () => { sfx('ui'); set(v); saveSettings(); draw(); } }, lb));
      }
      wrap.append(h('div', { class: 'label' }, label), row);
      if (note) wrap.append(h('div', { class: 'small muted', style: 'margin-top:4px' }, note()));
    };
    draw();
    return wrap;
  };
  body.append(
    slider('Efeitos sonoros', () => settings.sfx, (v) => (settings.sfx = v)),
    slider('Música', () => settings.music, (v) => (settings.music = v)),
    chips('Reflexos (QTE)', [['facil', 'Fácil'], ['normal', 'Normal'], ['auto', 'Automático']], () => settings.qte, (v) => (settings.qte = v), () =>
      settings.qte === 'auto' ? 'Golpes sempre "bons", sem esquiva nem aparar.' : settings.qte === 'facil' ? 'Janelas de tempo bem mais largas.' : 'Toque quando o losango fechar; Esquivar/Aparar na hora do impacto.'),
    chips('Velocidade das batalhas', [[1, '1×'], [2, '2×']], () => settings.speed, (v) => (settings.speed = v)),
    h('div', { class: 'row wrap' },
      button('Tela cheia', () => {
        const d = document.documentElement;
        if (document.fullscreenElement) void document.exitFullscreen?.();
        else void d.requestFullscreen?.().catch(() => undefined);
      }, 'ghost'),
      button('Apagar progresso', () => confirmBox('Apagar a jornada salva? Não dá para desfazer.', 'Apagar', () => {
        deleteSave();
        m.close();
        toTitle();
      }, true), 'red'),
    ),
    h('div', { class: 'small muted' }, 'Teclado: Espaço/Z = tocar e esquivar · X = aparar · setas = escolher alvo · Esc = voltar.'),
  );
  const m = modal([h('h2', null, 'Opções'), body, button('Fechar', () => m.close(), 'gold')]);
}
