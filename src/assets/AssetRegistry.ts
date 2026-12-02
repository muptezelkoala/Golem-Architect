import * as THREE from 'three';

export type AssetFactory = () => THREE.Object3D;

/**
 * Central place that turns an asset id ("golem.base", "enemy.slime", ...) into a
 * scene object. Today the factories build placeholder geometry; later they can
 * return clones of loaded GLTF models without touching game code.
 */
export class AssetRegistry {
  private factories = new Map<string, AssetFactory>();

  register(id: string, factory: AssetFactory): void {
    this.factories.set(id, factory);
  }

  has(id: string): boolean {
    return this.factories.has(id);
  }

  create(id: string): THREE.Object3D {
    const f = this.factories.get(id);
    if (!f) {
      console.warn(`[assets] missing asset "${id}", using fallback`);
      return missingAsset();
    }
    const obj = f();
    obj.userData.assetId = id;
    return obj;
  }
}

let missingGeo: THREE.BoxGeometry | undefined;
let missingMat: THREE.MeshBasicMaterial | undefined;
function missingAsset(): THREE.Object3D {
  missingGeo ??= new THREE.BoxGeometry(1, 1, 1);
  missingMat ??= new THREE.MeshBasicMaterial({ color: 0xff00ff });
  return new THREE.Mesh(missingGeo, missingMat);
}

export const assets = new AssetRegistry();
