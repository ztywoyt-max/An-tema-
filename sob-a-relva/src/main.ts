// Ponto de entrada: fontes, estilos, laço principal e tela de título.
import '@fontsource/bebas-neue/latin-400.css';
import '@fontsource/barlow/latin-400.css';
import '@fontsource/barlow/latin-400-italic.css';
import '@fontsource/barlow/latin-500.css';
import '@fontsource/barlow/latin-600.css';
import '@fontsource/barlow-condensed/latin-500.css';
import '@fontsource/barlow-condensed/latin-600.css';
import './styles.css';
import { app, boot } from './app.ts';
import { setVolumes, unlockAudio } from './core/audio.ts';
import { $ } from './core/dom.ts';
import { settings } from './game/state.ts';
import { toTitle } from './scenes/title.ts';
import { tickLive } from './ui/kit.ts';

boot($('#stage') as HTMLCanvasElement, $('#ui'));
app.hooks.push(tickLive);
setVolumes(settings.sfx, settings.music);

// áudio só pode começar depois de um toque (regra dos navegadores)
const unlock = () => {
  unlockAudio();
  setVolumes(settings.sfx, settings.music);
};
addEventListener('pointerdown', unlock, { capture: true });
addEventListener('keydown', unlock, { capture: true });

// impede o menu de contexto e o zoom por toque duplo atrapalharem no celular
addEventListener('contextmenu', (e) => e.preventDefault());

// as fontes precisam estar prontas antes de desenhar textos no canvas
void document.fonts.ready.then(() => toTitle());

// funciona offline depois da primeira visita (só quando a página é o próprio jogo, não incorporada)
if ('serviceWorker' in navigator && location.protocol === 'https:' && window.top === window && import.meta.env.PROD) {
  navigator.serviceWorker.register('./sw.js').catch(() => undefined);
}
