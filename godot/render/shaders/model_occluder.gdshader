shader_type spatial;
// Aşama 29: model shader + foreground dither around the golem (art_occluded), only on tall occluders (trees, houses;
// ArtAssets.override). A discard in every model / PBR material cost ~2.4 ms GPU and the 1% low (early-z lost).
#define ART_OCCLUDE
#include "res://render/shaders/model_body.gdshaderinc"
