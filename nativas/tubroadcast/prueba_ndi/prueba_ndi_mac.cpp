// Prueba en la Mac (sin iPhone) del MISMO puente que usa la app, NDI/tbndi.cpp, con el NDI de verdad y un receptor NDI.
// Comprueba: la fuente aparece en la red, llega 1280x720 con el color y el orden de planos correctos, llega el audio con
// su nivel, y vuelven la cuenta de receptores y el tally. NDI® is a registered trademark of Vizrt NDI AB. https://ndi.video
#include "../NDI/tbndi.h"
#include <Processing.NDI.Lib.h>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <string>
#include <vector>
#include <unistd.h>

static int fallas = 0;
static void revisar(bool ok, const char *que) { printf("%s: %s\n", ok ? "OK" : "FALLA", que); if (!ok) fallas++; }

int main() {
    if (!tb_ndi_hay()) { puts("FALLA: NDI no arranca"); return 1; }
    const std::string nombre = "Prueba" + std::to_string(getpid());
    tb_ndi *e = tb_ndi_crear(nombre.c_str());
    if (!e) { puts("FALLA: no se creo la fuente"); return 1; }
    revisar(tb_ndi_receptores(e) == 0, "sin receptores al empezar");

    // Planos separados y con paso distinto, como un CVPixelBuffer: rojo BT.709 de rango de video.
    const int w = 1280, h = 720, py = 1344, puv = 1408;
    std::vector<uint8_t> y((size_t)py * h, 63), uv((size_t)puv * h / 2);
    for (size_t i = 0; i + 1 < uv.size(); i += 2) { uv[i] = 102; uv[i + 1] = 240; }
    std::vector<float> izq(1600, 0.5f), der(1600, -0.25f);
    const float *canales[2] = {izq.data(), der.data()};

    NDIlib_find_create_t fd;
    fd.show_local_sources = true;
    NDIlib_find_instance_t busca = NDIlib_find_create_v2(&fd);
    NDIlib_recv_instance_t r = nullptr;
    for (int i = 0; i < 60 && !r; i++) {
        NDIlib_find_wait_for_sources(busca, 500);
        uint32_t n = 0;
        const NDIlib_source_t *s = NDIlib_find_get_current_sources(busca, &n);
        for (uint32_t k = 0; k < n && !r; k++) {
            if (!s[k].p_ndi_name || !strstr(s[k].p_ndi_name, ("(" + nombre + ")").c_str())) continue;
            NDIlib_recv_create_v3_t rc;
            rc.source_to_connect_to = s[k];
            rc.color_format = NDIlib_recv_color_format_RGBX_RGBA;
            r = NDIlib_recv_create_v3(&rc);
        }
    }
    revisar(r != nullptr, "la fuente aparece en la red");
    if (!r) return 1;

    NDIlib_tally_t t;
    t.on_program = true;
    t.on_preview = false;
    NDIlib_recv_set_tally(r, &t);
    bool video = false, audio = false, conectado = false, tally = false;
    for (int i = 0; i < 600 && !(video && audio && conectado && tally); i++) {
        tb_ndi_video_nv12(e, y.data(), py, uv.data(), puv, w, h, 30);
        tb_ndi_audio_f32(e, canales, 1600, 2, 48000);
        conectado |= tb_ndi_receptores(e) == 1;
        int aire = 0, previo = 0;
        tb_ndi_tally(e, &aire, &previo);
        tally |= aire == 1 && previo == 0;
        NDIlib_video_frame_v2_t v;
        NDIlib_audio_frame_v3_t a;
        for (int k = 0; k < 4; k++) {
            NDIlib_frame_type_e tipo = NDIlib_recv_capture_v3(r, &v, &a, nullptr, 10);
            if (tipo == NDIlib_frame_type_video) {
                const uint8_t *p = v.p_data + (size_t)(v.yres / 2) * v.line_stride_in_bytes + (size_t)(v.xres / 2) * 4;
                if (!video) printf("video %dx%d %d/%d centro RGB %d %d %d\n", v.xres, v.yres, v.frame_rate_N, v.frame_rate_D, p[0], p[1], p[2]);
                video = v.xres == w && v.yres == h && p[0] > 230 && p[1] < 25 && p[2] < 25;
                NDIlib_recv_free_video_v2(r, &v);
            } else if (tipo == NDIlib_frame_type_audio) {
                const float *c0 = (const float *)a.p_data, *c1 = (const float *)(a.p_data + a.channel_stride_in_bytes);
                int m = a.no_samples / 2;
                if (!audio && a.no_channels == 2) printf("audio %d Hz, %d canales, niveles %.3f %.3f\n", a.sample_rate, a.no_channels, c0[m], c1[m]);
                audio = a.sample_rate == 48000 && a.no_channels == 2 && std::fabs(c0[m] - 0.5f) < 0.02f && std::fabs(c1[m] + 0.25f) < 0.02f;
                NDIlib_recv_free_audio_v3(r, &a);
            }
        }
        usleep(10000);
    }
    revisar(video, "video 1280x720 con el color correcto");
    revisar(audio, "audio de 2 canales con su nivel");
    revisar(conectado, "cuenta 1 receptor");
    revisar(tally, "tally AL AIRE");
    NDIlib_recv_destroy(r);
    bool solo = false;
    for (int i = 0; i < 100 && !solo; i++) { usleep(100000); solo = tb_ndi_receptores(e) == 0; }
    revisar(solo, "se entera cuando el receptor se va");
    tb_ndi_cerrar(e);
    e = tb_ndi_crear(nombre.c_str());
    revisar(e != nullptr, "se puede volver a abrir con el mismo nombre");
    tb_ndi_cerrar(e);
    NDIlib_find_destroy(busca);
    puts(fallas ? "PUENTE NDI: CON FALLAS" : "PUENTE NDI: BIEN");
    return fallas ? 1 : 0;
}
