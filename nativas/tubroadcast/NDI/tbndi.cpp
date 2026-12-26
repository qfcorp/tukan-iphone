// NDI® is a registered trademark of Vizrt NDI AB. https://ndi.video
// El SDK no está en este repositorio (terceros/ndi, lo baja bajar_ndi.sh). TB_CON_NDI lo define preparar.sh cuando está.
#include "tbndi.h"

#if defined(TB_CON_NDI) && TB_CON_NDI

#include <Processing.NDI.Lib.h>
#include <cstring>
#include <vector>

struct tb_ndi {
    NDIlib_send_instance_t envio = nullptr;
    std::vector<uint8_t> cuadro;
    std::vector<float> sonido;
};

static bool iniciado() {
    static const bool listo = NDIlib_initialize();
    return listo;
}

int tb_ndi_hay(void) { return iniciado() ? 1 : 0; }

tb_ndi *tb_ndi_crear(const char *nombre) {
    if (!nombre || !iniciado()) return nullptr;
    NDIlib_send_create_t datos;
    datos.p_ndi_name = nombre;
    datos.p_groups = nullptr;
    datos.clock_video = false;   // el ritmo lo pone la cámara
    datos.clock_audio = false;
    NDIlib_send_instance_t envio = NDIlib_send_create(&datos);
    if (!envio) return nullptr;
    tb_ndi *e = new tb_ndi;
    e->envio = envio;
    return e;
}

void tb_ndi_cerrar(tb_ndi *e) {
    if (!e) return;
    NDIlib_send_destroy(e->envio);
    delete e;
}

int tb_ndi_receptores(tb_ndi *e) { return e ? NDIlib_send_get_no_connections(e->envio, 0) : 0; }

void tb_ndi_tally(tb_ndi *e, int *al_aire, int *en_previo) {
    NDIlib_tally_t t;
    t.on_program = false;
    t.on_preview = false;
    if (e) NDIlib_send_get_tally(e->envio, &t, 0);
    *al_aire = t.on_program ? 1 : 0;
    *en_previo = t.on_preview ? 1 : 0;
}

int tb_ndi_video_nv12(tb_ndi *e, const uint8_t *y, int paso_y, const uint8_t *uv, int paso_uv, int ancho, int alto, int fps) {
    if (!e || !y || !uv || ancho < 2 || alto < 2 || (ancho & 1) || (alto & 1) || paso_y < ancho || paso_uv < ancho || fps < 1) return 0;
    // NDI espera los dos planos seguidos y con el mismo paso; si vienen separados (CVPixelBuffer), se juntan.
    const uint8_t *datos = y;
    int paso = paso_y;
    if (paso_uv != paso_y || uv != y + (size_t)paso_y * alto) {
        e->cuadro.resize((size_t)ancho * alto * 3 / 2);
        uint8_t *d = e->cuadro.data();
        for (int i = 0; i < alto; i++, d += ancho) memcpy(d, y + (size_t)i * paso_y, ancho);
        for (int i = 0; i < alto / 2; i++, d += ancho) memcpy(d, uv + (size_t)i * paso_uv, ancho);
        datos = e->cuadro.data();
        paso = ancho;
    }
    NDIlib_video_frame_v2_t f;
    f.xres = ancho;
    f.yres = alto;
    f.FourCC = NDIlib_FourCC_video_type_NV12;
    f.frame_rate_N = fps * 1000;
    f.frame_rate_D = 1000;
    f.picture_aspect_ratio = 0;   // píxeles cuadrados
    f.frame_format_type = NDIlib_frame_format_type_progressive;
    f.timecode = NDIlib_send_timecode_synthesize;
    f.p_data = const_cast<uint8_t *>(datos);
    f.line_stride_in_bytes = paso;
    f.p_metadata = nullptr;
    NDIlib_send_send_video_v2(e->envio, &f);   // síncrono: al volver ya no usa la memoria
    return 1;
}

int tb_ndi_audio_f32(tb_ndi *e, const float *const *canales, int muestras, int num_canales, int hz) {
    if (!e || !canales || muestras < 1 || num_canales < 1 || hz < 1) return 0;
    e->sonido.resize((size_t)muestras * num_canales);
    for (int c = 0; c < num_canales; c++) {
        if (!canales[c]) return 0;
        memcpy(e->sonido.data() + (size_t)c * muestras, canales[c], (size_t)muestras * sizeof(float));
    }
    NDIlib_audio_frame_v3_t f;
    f.sample_rate = hz;
    f.no_channels = num_canales;
    f.no_samples = muestras;
    f.timecode = NDIlib_send_timecode_synthesize;
    f.FourCC = NDIlib_FourCC_audio_type_FLTP;
    f.p_data = reinterpret_cast<uint8_t *>(e->sonido.data());
    f.channel_stride_in_bytes = muestras * (int)sizeof(float);
    f.p_metadata = nullptr;
    NDIlib_send_send_audio_v3(e->envio, &f);
    return 1;
}

#else   // Sin el SDK

int tb_ndi_hay(void) { return 0; }
tb_ndi *tb_ndi_crear(const char *) { return nullptr; }
void tb_ndi_cerrar(tb_ndi *) {}
int tb_ndi_receptores(tb_ndi *) { return 0; }
void tb_ndi_tally(tb_ndi *, int *al_aire, int *en_previo) { *al_aire = 0; *en_previo = 0; }
int tb_ndi_video_nv12(tb_ndi *, const uint8_t *, int, const uint8_t *, int, int, int, int) { return 0; }
int tb_ndi_audio_f32(tb_ndi *, const float *const *, int, int, int) { return 0; }

#endif
