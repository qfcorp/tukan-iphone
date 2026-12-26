// Puente de C entre Swift y el SDK de NDI. NDI® is a registered trademark of Vizrt NDI AB. https://ndi.video
// Este archivo NO usa cabeceras del SDK: la app compila igual sin él (tb_ndi_hay devuelve 0 y nada se puede crear).
// Todas las funciones de un mismo emisor se llaman desde una sola cola.
#pragma once
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct tb_ndi tb_ndi;

/// 1 si esta compilación trae NDI y el equipo lo puede usar.
int tb_ndi_hay(void);
/// Crea la fuente (NDI la anuncia solo por mDNS). NULL si no se pudo.
tb_ndi *tb_ndi_crear(const char *nombre);
void tb_ndi_cerrar(tb_ndi *e);
int tb_ndi_receptores(tb_ndi *e);
void tb_ndi_tally(tb_ndi *e, int *al_aire, int *en_previo);
/// Cuadro NV12 progresivo. Al volver, la memoria ya se puede reutilizar. 1 = enviado.
int tb_ndi_video_nv12(tb_ndi *e, const uint8_t *y, int paso_y, const uint8_t *uv, int paso_uv, int ancho, int alto, int fps);
/// Audio flotante, un puntero por canal (±1,0 = máximo). 1 = enviado.
int tb_ndi_audio_f32(tb_ndi *e, const float *const *canales, int muestras, int num_canales, int hz);

#ifdef __cplusplus
}
#endif
