/**
 * 5h diagnosis overlay (`?debugloot=1`): the last lines of the loot trail —
 * every kill, every loot table roll, every stack on the ground, picked up or
 * not and why — on screen (top centre, no input) and in the console.
 */
export class LootLog {
  private readonly el: HTMLDivElement;
  private readonly lines: string[] = [];

  constructor(parent: HTMLElement, private readonly max = 14) {
    this.el = document.createElement('div');
    this.el.id = 'loot-log';
    parent.appendChild(this.el);
  }

  add(line: string): void {
    console.info('[loot]', line);
    this.lines.push(line);
    if (this.lines.length > this.max) this.lines.shift();
    this.el.textContent = this.lines.join('\n');
  }
}
