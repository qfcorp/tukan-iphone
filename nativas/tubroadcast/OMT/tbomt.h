// Emisor OMT (Open Media Transport) de TuBroadcast: pieza común de Android y iPhone.
// Código propio, escrito a partir de la guía pública del protocolo (PROTOCOL.md de libomtnet, licencia MIT).
// La compresión de video es libvmx (licencia MIT, carpeta vmx/).
// ESTE ARCHIVO ES IGUAL en qfcorp/tubroadcast (omt/) y qfcorp/tukan-iphone (nativas/tubroadcast/OMT/): cambiarlo en los dos.
#pragma once
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct tb_omt tb_omt;

enum {
    TB_OMT_AUTO = 0,     // la que pida el receptor, con «baja» si no pide nada
    TB_OMT_BAJA = 1,
    TB_OMT_MEDIA = 50,
    TB_OMT_ALTA = 100
};

enum {
    TB_OMT_RGBX = 0,     // 4 bytes: R, G, B, sin uso (ImageReader de Android)
    TB_OMT_BGRX = 1,     // 4 bytes: B, G, R, sin uso (iPhone, 32BGRA)
    TB_OMT_NV12 = 2      // plano Y + plano UV, rango de video, BT.709
};

typedef struct {
    int receptores;       // equipos que están recibiendo el video
    int al_aire;          // 1 = algún receptor lo tiene al aire (Program)
    int en_previo;        // 1 = algún receptor lo tiene en Preview
    int64_t cuadros;      // cuadros de video mandados (sumando receptores)
    int64_t perdidos;     // cuadros botados porque la red no alcanzó
    int64_t bytes;        // bytes escritos en la red
} tb_omt_estado;

/// Abre el puerto (6400 a 6600) y empieza a esperar receptores. NULL si no hay puerto libre.
tb_omt *tb_omt_crear(const char *producto, const char *version, int calidad);

/// Puerto en el que quedó escuchando (para anunciarlo por mDNS como _omt._tcp).
int tb_omt_puerto(tb_omt *o);

/// 1 si algún receptor pidió video (si no, no hace falta copiar ni comprimir la imagen).
int tb_omt_pide_video(tb_omt *o);

/// Comprime y manda un cuadro. Es síncrono: al volver, los datos ya se pueden soltar.
/// plano1/paso1 solo se usan en NV12. Devuelve a cuántos receptores se encoló (0 si nadie pide video), -1 si hay error.
int tb_omt_video(tb_omt *o, int formato, const uint8_t *plano0, int paso0, const uint8_t *plano1, int paso1,
                 int ancho, int alto, int fps);

/// Manda audio PCM de 16 bits intercalado.
int tb_omt_audio16(tb_omt *o, const int16_t *datos, int muestras, int canales, int hz);

/// Manda audio flotante, un puntero por canal.
int tb_omt_audio_f32(tb_omt *o, const float *const *canales_datos, int muestras, int canales, int hz);

void tb_omt_leer_estado(tb_omt *o, tb_omt_estado *e);

/// Corta a todos y libera. No llamar a la vez que tb_omt_video / tb_omt_audio.
void tb_omt_cerrar(tb_omt *o);

#ifdef __cplusplus
}
#endif
