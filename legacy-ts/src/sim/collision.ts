// Static collision for the simulation (no DOM / three.js). Circles and oriented
// boxes in a uniform grid; bodies are circles that get pushed out along the
// contact normal, which makes them slide along walls.
import type { StaticColliders } from '../world/colliders';

const CELL = 8;
/** Largest body radius supported by the single-cell lookup (cells are padded by this). */
const MAX_BODY = 1.5;
const key = (cx: number, cz: number) => (cx + 1024) * 4096 + (cz + 1024);

export class StaticGrid {
  private readonly cells = new Map<number, number[]>();
  readonly circles: number[];
  readonly boxes: number[];
  /** Out: result of push(). */
  px = 0;
  pz = 0;

  constructor(data: StaticColliders) {
    this.circles = data.circles;
    this.boxes = data.boxes;
    const c = data.circles;
    for (let i = 0; i < c.length; i += 3) this.insert((i / 3) * 2, c[i] - c[i + 2], c[i + 1] - c[i + 2], c[i] + c[i + 2], c[i + 1] + c[i + 2]);
    const b = data.boxes;
    for (let i = 0; i < b.length; i += 6) {
      const ex = Math.abs(b[i + 4]) * b[i + 2] + Math.abs(b[i + 5]) * b[i + 3];
      const ez = Math.abs(b[i + 5]) * b[i + 2] + Math.abs(b[i + 4]) * b[i + 3];
      this.insert((i / 6) * 2 + 1, b[i] - ex, b[i + 1] - ez, b[i] + ex, b[i + 1] + ez);
    }
  }

  get count(): number {
    return this.circles.length / 3 + this.boxes.length / 6;
  }

  private insert(id: number, x0: number, z0: number, x1: number, z1: number): void {
    for (let cx = Math.floor((x0 - MAX_BODY) / CELL); cx <= Math.floor((x1 + MAX_BODY) / CELL); cx++)
      for (let cz = Math.floor((z0 - MAX_BODY) / CELL); cz <= Math.floor((z1 + MAX_BODY) / CELL); cz++) {
        const k = key(cx, cz);
        const l = this.cells.get(k);
        if (l) l.push(id);
        else this.cells.set(k, [id]);
      }
  }

  /** True when a body (x, z, r) overlaps any collider. */
  hits(x: number, z: number, r: number): boolean {
    const list = this.cells.get(key(Math.floor(x / CELL), Math.floor(z / CELL)));
    if (!list) return false;
    for (const id of list) if (this.depth(id, x, z, r) > 0) return true;
    return false;
  }

  /** Overlap depth of body vs collider; sets (nx, nz) to the push direction. */
  private nx = 0;
  private nz = 0;
  private depth(id: number, x: number, z: number, r: number): number {
    if ((id & 1) === 0) {
      const i = (id >> 1) * 3;
      const c = this.circles;
      const dx = x - c[i], dz = z - c[i + 1];
      const m = r + c[i + 2];
      const d2 = dx * dx + dz * dz;
      if (d2 >= m * m) return 0;
      const d = Math.sqrt(d2);
      if (d > 1e-6) {
        this.nx = dx / d;
        this.nz = dz / d;
      } else {
        this.nx = 1;
        this.nz = 0;
      }
      return m - d;
    }
    const i = (id >> 1) * 6;
    const b = this.boxes;
    const cs = b[i + 4], sn = b[i + 5];
    const dx = x - b[i], dz = z - b[i + 1];
    const lx = dx * cs + dz * sn;
    const lz = -dx * sn + dz * cs;
    const hw = b[i + 2], hd = b[i + 3];
    const qx = lx < -hw ? -hw : lx > hw ? hw : lx;
    const qz = lz < -hd ? -hd : lz > hd ? hd : lz;
    const ex = lx - qx, ez = lz - qz;
    const d2 = ex * ex + ez * ez;
    if (d2 >= r * r) return 0;
    let ux: number, uz: number, depth: number;
    if (d2 > 1e-10) {
      const d = Math.sqrt(d2);
      ux = ex / d;
      uz = ez / d;
      depth = r - d;
    } else {
      // centre inside the box: leave through the nearest face
      const ox = hw - Math.abs(lx), oz = hd - Math.abs(lz);
      if (ox < oz) {
        ux = lx < 0 ? -1 : 1;
        uz = 0;
        depth = ox + r;
      } else {
        ux = 0;
        uz = lz < 0 ? -1 : 1;
        depth = oz + r;
      }
    }
    this.nx = ux * cs - uz * sn;
    this.nz = ux * sn + uz * cs;
    return depth;
  }

  /** Out of contact(): normal of the deepest overlap, its collider's centre, whether it is a circle, and for boxes the side (+1/-1) of the tangent (-nz, nx) toward the touched face's nearer end. */
  cnx = 0;
  cnz = 0;
  ccx = 0;
  ccz = 0;
  cCircle = false;
  side = 1;
  /** Way around the touched collider: circles -> its radius, boxes -> distance along the touched face to its nearer end. */
  edge = 0;

  /** Deepest collider a body (x, z, r) overlaps (see the out fields above). Returns false when nothing overlaps. */
  contact(x: number, z: number, r: number): boolean {
    const list = this.cells.get(key(Math.floor(x / CELL), Math.floor(z / CELL)));
    if (!list) return false;
    let best = 0, bestId = -1;
    for (const id of list) {
      const d = this.depth(id, x, z, r);
      if (d > best) {
        best = d;
        bestId = id;
        this.cnx = this.nx;
        this.cnz = this.nz;
      }
    }
    if (bestId < 0) return false;
    this.cCircle = (bestId & 1) === 0;
    const src = this.cCircle ? this.circles : this.boxes;
    const i = (bestId >> 1) * (this.cCircle ? 3 : 6);
    this.ccx = src[i];
    this.ccz = src[i + 1];
    const along = -this.cnz * (x - this.ccx) + this.cnx * (z - this.ccz);
    this.side = along < -1e-3 ? -1 : 1;
    if (this.cCircle) this.edge = src[i + 2];
    else {
      // local coords: which face is touched, and how far along it to its nearer end
      const cs = src[i + 4], sn = src[i + 5];
      const dx = x - this.ccx, dz = z - this.ccz;
      const lx = dx * cs + dz * sn, lz = -dx * sn + dz * cs;
      const ux = this.cnx * cs + this.cnz * sn, uz = -this.cnx * sn + this.cnz * cs;
      this.edge = Math.abs(ux) >= Math.abs(uz) ? Math.max(0, src[i + 3] - Math.abs(lz)) : Math.max(0, src[i + 2] - Math.abs(lx));
    }
    return true;
  }

  /** Push the body out of everything it overlaps (a few relaxation passes). Result in (px, pz). Returns true if moved. */
  push(x: number, z: number, r: number): boolean {
    this.px = x;
    this.pz = z;
    const list = this.cells.get(key(Math.floor(x / CELL), Math.floor(z / CELL)));
    if (!list) return false;
    let moved = false;
    for (let pass = 0; pass < 3; pass++) {
      let any = false;
      for (const id of list) {
        const d = this.depth(id, this.px, this.pz, r);
        if (d > 0) {
          this.px += this.nx * d;
          this.pz += this.nz * d;
          any = moved = true;
        }
      }
      if (!any) break;
    }
    return moved;
  }
}
