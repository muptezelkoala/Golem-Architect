import '@fontsource/cinzel/latin-600.css';
import '@fontsource/cinzel/latin-800.css';
import '@fontsource/cinzel/latin-ext-600.css';
import '@fontsource/cinzel/latin-ext-800.css';
import './style.css';
import { Game } from './game/Game';
import { installViewport } from './platform/viewport';

installViewport();

const game = new Game(document.getElementById('app')!);
game.init().catch((e) => {
  console.error(e);
  document.body.insertAdjacentHTML('beforeend', `<pre style="color:#f88;padding:16px">${String(e)}</pre>`);
});
