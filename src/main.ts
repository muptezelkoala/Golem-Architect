import './style.css';
import { registerPlaceholderAssets } from './assets/placeholders';
import { Game } from './game/Game';
import { installWebFullscreen } from './platform/screen';

registerPlaceholderAssets();
installWebFullscreen();

const game = new Game(document.getElementById('app')!);
game.start();
