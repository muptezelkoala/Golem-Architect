import './style.css';
import { registerPlaceholderAssets } from './assets/placeholders';
import { Game } from './game/Game';

registerPlaceholderAssets();

const game = new Game(document.getElementById('app')!);
game.start();
