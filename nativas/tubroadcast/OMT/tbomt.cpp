// Emisor OMT de TuBroadcast. Ver tbomt.h.
#include "tbomt.h"
#include "vmx/vmxcodec.h"

#include <arpa/inet.h>
#include <errno.h>
#include <fcntl.h>
#include <ifaddrs.h>
#include <net/if.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <poll.h>
#include <sys/socket.h>
#include <unistd.h>

#include <algorithm>
#include <atomic>
#include <chrono>
#include <condition_variable>
#include <cstring>
#include <deque>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

namespace {

constexpr int PUERTO_INI = 6400, PUERTO_FIN = 6600;
constexpr int TIPO_META = 1, TIPO_VIDEO = 2, TIPO_AUDIO = 4;
constexpr int CABEZA = 16, EXT_VIDEO = 32, EXT_AUDIO = 24;
constexpr int BANDERA_PREVIO = 8;
constexpr uint32_t FOURCC_VMX1 = 0x31584D56, FOURCC_FPA1 = 0x31415046;
constexpr size_t MAX_VIDEO = 10485760;    // tope del receptor oficial
constexpr size_t MAX_META = 1048576;
constexpr size_t MAX_COLA_VIDEO = 2, MAX_COLA_AUDIO = 25, MAX_COLA_META = 32;
constexpr size_t MAX_CLIENTES = 16;
constexpr int MAX_CANALES = 32;

const char *const TALLY[4] = {   // [previo + 2*al_aire]. El doble «==» es parte del protocolo.
    "<OMTTally Preview=\"false\" Program==\"false\" />", "<OMTTally Preview=\"true\" Program==\"false\" />",
    "<OMTTally Preview=\"false\" Program==\"true\" />", "<OMTTally Preview=\"true\" Program==\"true\" />"};

using Bytes = std::vector<uint8_t>;

int64_t ahora100ns() {   // el protocolo cuenta 1 segundo = 10.000.000
    return std::chrono::duration_cast<std::chrono::nanoseconds>(std::chrono::steady_clock::now().time_since_epoch()).count() / 100;
}

// Todos los celulares (ARM y x86) son little-endian, igual que el protocolo.
template <typename T> void poner(uint8_t *&p, T v) { memcpy(p, &v, sizeof v); p += sizeof v; }

void cabeza(uint8_t *p, int tipo, int64_t t, int32_t largo) {
    poner<uint8_t>(p, 1); poner<uint8_t>(p, (uint8_t)tipo); poner<int64_t>(p, t); poner<uint16_t>(p, 0); poner<int32_t>(p, largo);
}

// OMT no tiene clave: quien entra por los datos móviles (algunas operadoras dan una IPv6 pública) no debe ver la cámara.
// Pasa todo lo demás: Wi-Fi, punto de acceso, cable, USB, VPN y el mismo celular.
bool esRedMovil(const char *n) {
    for (const char *m : {"rmnet", "r_rmnet", "rev_rmnet", "v4-", "clat", "ccmni", "ccemni", "pdp", "seth", "wwan", "cdma", "ppp"})
        if (!strncmp(n, m, strlen(m))) return true;
    return false;
}

bool vinoPorDatosMoviles(int s) {
    sockaddr_storage d{}; socklen_t largo = sizeof d;
    if (getsockname(s, (sockaddr *)&d, &largo) != 0) return true;
    in6_addr v6{}; in_addr v4{}; bool es4 = d.ss_family == AF_INET;
    if (es4) v4 = ((sockaddr_in *)&d)->sin_addr;
    else {
        v6 = ((sockaddr_in6 *)&d)->sin6_addr;
        if (IN6_IS_ADDR_V4MAPPED(&v6)) { es4 = true; memcpy(&v4, (const uint8_t *)&v6 + 12, 4); }
    }
    ifaddrs *redes = nullptr;
    bool movil = !es4;   // si no se sabe por dónde entró: IPv4 pasa, IPv6 (que puede ser pública) no
    if (getifaddrs(&redes) != 0) return movil;
    for (ifaddrs *r = redes; r; r = r->ifa_next) {
        if (!r->ifa_addr || !r->ifa_name) continue;
        bool igual = es4 ? r->ifa_addr->sa_family == AF_INET && ((sockaddr_in *)r->ifa_addr)->sin_addr.s_addr == v4.s_addr
                         : r->ifa_addr->sa_family == AF_INET6 && !memcmp(&((sockaddr_in6 *)r->ifa_addr)->sin6_addr, &v6, 16);
        if (igual) { movil = esRedMovil(r->ifa_name); break; }
    }
    freeifaddrs(redes);
    return movil;
}

std::string xml(const char *s) {
    std::string r;
    for (; s && *s; ++s) switch (*s) {
        case '&': r += "&amp;"; break; case '<': r += "&lt;"; break; case '>': r += "&gt;"; break; case '"': r += "&quot;"; break;
        default: r += *s;
    }
    return r;
}

std::shared_ptr<Bytes> meta(const std::string &x) {
    auto b = std::make_shared<Bytes>(CABEZA + x.size() + 1);
    cabeza(b->data(), TIPO_META, 0, (int32_t)x.size() + 1);
    memcpy(b->data() + CABEZA, x.c_str(), x.size() + 1);
    return b;
}

/// Un paquete listo. Si el receptor pidió vista chica, se mandan solo los primeros [previo] bytes con otra cabecera.
struct Paquete { std::shared_ptr<Bytes> datos; size_t previo = 0; int tipo = TIPO_META; };

struct Cliente {
    int fd = -1;
    std::thread lee, escribe;
    std::mutex m;
    std::condition_variable cv;
    std::deque<Paquete> cola;
    size_t nVideo = 0, nAudio = 0, nMeta = 0;
    std::atomic<bool> vivo{true};
    std::atomic<int> pide{0};
    std::atomic<bool> vistaChica{false};
    std::atomic<int> calidad{0};
    std::atomic<int> tally{0};
};

}  // namespace

struct tb_omt {
    int fd = -1, puerto = 0, calidad = 0;
    int despertar[2] = {-1, -1};
    std::string info;
    std::atomic<bool> vivo{true};
    std::thread acepta;
    std::mutex mc;                                  // lista de clientes
    std::vector<std::shared_ptr<Cliente>> clientes;
    std::atomic<int64_t> cuadros{0}, perdidos{0}, bytes{0};

    std::mutex mv;                                  // compresor
    VMX_INSTANCE *vmx = nullptr;
    int va = 0, vh = 0, vcal = -1;
    Bytes tmp, rgb;

    std::mutex ma;                                  // reloj del audio
    int64_t audioT = 0; int audioHz = 0; int64_t audioN = 0;
    std::vector<float> planos;

    // ---------------------------------------------------------------- red

    std::vector<std::shared_ptr<Cliente>> lista() { std::lock_guard<std::mutex> l(mc); return clientes; }

    bool encolar(Cliente &c, const Paquete &p) {
        std::lock_guard<std::mutex> l(c.m);
        if (!c.vivo) return false;
        size_t &n = p.tipo == TIPO_VIDEO ? c.nVideo : p.tipo == TIPO_AUDIO ? c.nAudio : c.nMeta;
        size_t max = p.tipo == TIPO_VIDEO ? MAX_COLA_VIDEO : p.tipo == TIPO_AUDIO ? MAX_COLA_AUDIO : MAX_COLA_META;
        if (n >= max) {     // la red no alcanza: se bota lo más VIEJO de ese tipo para no acumular retraso
            for (auto it = c.cola.begin(); it != c.cola.end(); ++it) if (it->tipo == p.tipo) { c.cola.erase(it); --n; break; }
            if (p.tipo == TIPO_VIDEO) ++perdidos;
        }
        c.cola.push_back(p); ++n;
        c.cv.notify_one();
        return true;
    }

    void cortar(Cliente &c) {
        { std::lock_guard<std::mutex> l(c.m); c.vivo = false; }
        c.cv.notify_all();
        shutdown(c.fd, SHUT_RDWR);
    }

    bool mandar(Cliente &c, const uint8_t *p, size_t n) {
        while (n > 0) {
#ifdef MSG_NOSIGNAL
            ssize_t r = send(c.fd, p, n, MSG_NOSIGNAL);
#else
            ssize_t r = send(c.fd, p, n, 0);
#endif
            if (r < 0 && errno == EINTR) continue;
            if (r <= 0) return false;
            p += r; n -= (size_t)r; bytes += r;
        }
        return true;
    }

    void escribir(std::shared_ptr<Cliente> c) {
        while (true) {
            Paquete p;
            {
                std::unique_lock<std::mutex> l(c->m);
                c->cv.wait(l, [&] { return !c->vivo || !c->cola.empty(); });
                if (!c->vivo) break;
                p = std::move(c->cola.front()); c->cola.pop_front();
                (p.tipo == TIPO_VIDEO ? c->nVideo : p.tipo == TIPO_AUDIO ? c->nAudio : c->nMeta)--;
            }
            bool ok;
            if (p.tipo == TIPO_VIDEO && c->vistaChica && p.previo > 0) {
                uint8_t h[CABEZA + EXT_VIDEO];
                memcpy(h, p.datos->data(), sizeof h);
                int32_t largo = EXT_VIDEO + (int32_t)p.previo, band;
                memcpy(h + 12, &largo, 4);
                memcpy(&band, h + CABEZA + 24, 4); band |= BANDERA_PREVIO; memcpy(h + CABEZA + 24, &band, 4);
                ok = mandar(*c, h, sizeof h) && mandar(*c, p.datos->data() + sizeof h, p.previo);
            } else ok = mandar(*c, p.datos->data(), p.datos->size());
            if (!ok) break;
            if (p.tipo == TIPO_VIDEO) ++cuadros;
        }
        cortar(*c);
    }

    bool recibir(int f, uint8_t *p, size_t n) {
        while (n > 0) {
            ssize_t r = recv(f, p, n, 0);
            if (r < 0 && errno == EINTR) continue;
            if (r <= 0) return false;
            p += r; n -= (size_t)r;
        }
        return true;
    }

    int tallyTotal() { int t = 0; for (auto &c : lista()) if (c->vivo) t |= c->tally; return t; }

    void avisarTally() {
        Paquete p{meta(TALLY[tallyTotal()])};
        for (auto &c : lista()) if (c->pide & TIPO_META) encolar(*c, p);
    }

    void orden(Cliente &c, const std::string &x) {
        if (x == "<OMTSubscribe Video=\"true\" />") c.pide |= TIPO_VIDEO;
        else if (x == "<OMTSubscribe Audio=\"true\" />") c.pide |= TIPO_AUDIO;
        else if (x == "<OMTSubscribe Metadata=\"true\" />") { c.pide |= TIPO_META; encolar(c, {meta(TALLY[tallyTotal()])}); }
        else if (x == "<OMTSettings Preview=\"true\" />") c.vistaChica = true;
        else if (x == "<OMTSettings Preview=\"false\" />") c.vistaChica = false;
        else if (x.rfind("<OMTSettings Quality=", 0) == 0) {
            c.calidad = x.find("\"High\"") != std::string::npos ? TB_OMT_ALTA
                      : x.find("\"Medium\"") != std::string::npos ? TB_OMT_MEDIA
                      : x.find("\"Low\"") != std::string::npos ? TB_OMT_BAJA : TB_OMT_AUTO;
        } else for (int i = 0; i < 4; i++) if (x == TALLY[i]) { if (c.tally.exchange(i) != i) avisarTally(); break; }
    }

    void leer(std::shared_ptr<Cliente> c) {
        uint8_t h[CABEZA];
        Bytes d;
        while (c->vivo && recibir(c->fd, h, CABEZA)) {
            int32_t largo; memcpy(&largo, h + 12, 4);
            if (h[0] != 1 || largo < 0 || (size_t)largo > MAX_META) break;   // no es OMT o está dañado
            d.resize((size_t)largo);
            if (largo && !recibir(c->fd, d.data(), d.size())) break;
            if (h[1] != TIPO_META) continue;
            size_t n = 0; while (n < d.size() && d[n]) n++;
            orden(*c, std::string((const char *)d.data(), n));
        }
        cortar(*c);
    }

    void soltar(const std::shared_ptr<Cliente> &c) {
        cortar(*c);
        if (c->lee.joinable()) c->lee.join();
        if (c->escribe.joinable()) c->escribe.join();
        close(c->fd);
    }

    /// Quita a los que ya se fueron (lo hace el hilo que acepta).
    void limpiar() {
        std::vector<std::shared_ptr<Cliente>> idos;
        {
            std::lock_guard<std::mutex> l(mc);
            for (size_t i = 0; i < clientes.size();) if (!clientes[i]->vivo) { idos.push_back(clientes[i]); clientes.erase(clientes.begin() + (long)i); } else i++;
        }
        bool avisar = false;
        for (auto &c : idos) { avisar |= c->tally != 0; soltar(c); }
        if (avisar) avisarTally();
    }

    void aceptar() {
        while (vivo) {
            pollfd f[2] = {{fd, POLLIN, 0}, {despertar[0], POLLIN, 0}};
            poll(f, 2, 500);
            if (!vivo) break;
            limpiar();
            if (!(f[0].revents & POLLIN)) {
                if (f[0].revents) std::this_thread::sleep_for(std::chrono::milliseconds(200));
                continue;
            }
            int s = accept(fd, nullptr, nullptr);
            if (s < 0) { if (errno == EMFILE || errno == ENFILE) std::this_thread::sleep_for(std::chrono::milliseconds(200)); continue; }
            if (vinoPorDatosMoviles(s) || lista().size() >= MAX_CLIENTES) { close(s); continue; }
            int si = 1, buf = 262144;
            fcntl(s, F_SETFL, fcntl(s, F_GETFL, 0) & ~O_NONBLOCK);
            fcntl(s, F_SETFD, FD_CLOEXEC);
            setsockopt(s, IPPROTO_TCP, TCP_NODELAY, &si, sizeof si);
            // Si la PC se apaga o se desconecta el cable, se nota en unos 11 s y no en 2 horas
            int quieto = 5, cada = 2, veces = 3;
            setsockopt(s, SOL_SOCKET, SO_KEEPALIVE, &si, sizeof si);
#ifdef TCP_KEEPIDLE
            setsockopt(s, IPPROTO_TCP, TCP_KEEPIDLE, &quieto, sizeof quieto);
#else
            setsockopt(s, IPPROTO_TCP, TCP_KEEPALIVE, &quieto, sizeof quieto);
#endif
            setsockopt(s, IPPROTO_TCP, TCP_KEEPINTVL, &cada, sizeof cada);
            setsockopt(s, IPPROTO_TCP, TCP_KEEPCNT, &veces, sizeof veces);
            setsockopt(s, SOL_SOCKET, SO_SNDBUF, &buf, sizeof buf);   // chico: que el retraso no se acumule en el sistema
#ifdef SO_NOSIGPIPE
            setsockopt(s, SOL_SOCKET, SO_NOSIGPIPE, &si, sizeof si);
#endif
            timeval espera{5, 0};   // un receptor trabado 5 s se corta (vuelve a conectarse solo)
            setsockopt(s, SOL_SOCKET, SO_SNDTIMEO, &espera, sizeof espera);
            auto c = std::make_shared<Cliente>();
            c->fd = s;
            encolar(*c, {meta(info)});
            encolar(*c, {meta(TALLY[tallyTotal()])});
            { std::lock_guard<std::mutex> l(mc); clientes.push_back(c); }
            c->escribe = std::thread([this, c] { escribir(c); });
            c->lee = std::thread([this, c] { leer(c); });
        }
    }

    bool abrir() {
        for (int v6 = 1; v6 >= 0; v6--) for (int p = PUERTO_INI; p <= PUERTO_FIN; p++) {
            int s = socket(v6 ? AF_INET6 : AF_INET, SOCK_STREAM, 0);
            if (s < 0) break;
            fcntl(s, F_SETFD, FD_CLOEXEC);
            int no = 0, r, si = 1;
            setsockopt(s, SOL_SOCKET, SO_REUSEADDR, &si, sizeof si);   // al apagar y prender, usar el mismo puerto
            if (v6) {
                setsockopt(s, IPPROTO_IPV6, IPV6_V6ONLY, &no, sizeof no);
                sockaddr_in6 a{}; a.sin6_family = AF_INET6; a.sin6_addr = in6addr_any; a.sin6_port = htons((uint16_t)p);
                r = bind(s, (sockaddr *)&a, sizeof a);
            } else {
                sockaddr_in a{}; a.sin_family = AF_INET; a.sin_addr.s_addr = htonl(INADDR_ANY); a.sin_port = htons((uint16_t)p);
                r = bind(s, (sockaddr *)&a, sizeof a);
            }
            if (r == 0 && listen(s, 5) == 0) {
                fcntl(s, F_SETFL, fcntl(s, F_GETFL, 0) | O_NONBLOCK);
                fd = s; puerto = p; return true;
            }
            close(s);
        }
        return false;
    }

    // ---------------------------------------------------------------- video

    int calidadPedida(const std::vector<std::shared_ptr<Cliente>> &cs) {
        if (calidad != TB_OMT_AUTO) return calidad;
        int q = 0;
        for (auto &c : cs) if (c->vivo && (c->pide & TIPO_VIDEO)) q = std::max(q, c->calidad.load());
        return q ? q : TB_OMT_BAJA;
    }

    bool prepararVmx(int w, int h, int q) {
        if (vmx && w == va && h == vh && q == vcal) return true;
        int antes = vmx ? VMX_GetQuality(vmx) : -1;
        if (vmx) VMX_Destroy(vmx);
        VMX_SIZE t; t.width = w; t.height = h;
        vmx = VMX_Create(t, q >= TB_OMT_ALTA ? VMX_PROFILE_OMT_HQ : q >= TB_OMT_MEDIA ? VMX_PROFILE_OMT_SQ : VMX_PROFILE_OMT_LQ, VMX_COLORSPACE_BT709);
        if (!vmx) return false;
        va = w; vh = h; vcal = q;
        if (h > w) {
            // libvmx elige el peso según el ALTO: un video vertical de 720x1280 saldría con el peso de 1080p.
            // Se pone el del mismo video acostado.
            VMX_SIZE a; a.width = h; a.height = w;
            if (VMX_INSTANCE *ac = VMX_Create(a, vmx->Profile, VMX_COLORSPACE_BT709)) {
                int mi, ma_, mq, dc; VMX_GetEncodingParameters(ac, &mi, &ma_, &mq, &dc);
                VMX_SetEncodingParameters(vmx, mi, ma_, mq, dc);
                VMX_Destroy(ac);
            }
        }
        if (antes >= 0) VMX_SetQuality(vmx, antes);
        return true;
    }

    int video(int formato, const uint8_t *p0, int s0, const uint8_t *p1, int s1, int w, int h, int fps) {
        auto cs = lista();
        cs.erase(std::remove_if(cs.begin(), cs.end(), [](const std::shared_ptr<Cliente> &c) { return !c->vivo || !(c->pide & TIPO_VIDEO); }), cs.end());
        if (cs.empty()) return 0;
        if (!p0 || w < 16 || h < 16 || w > 4096 || h > 4096 || (w & 1) || (h & 1) || fps < 1) return -1;
        if (s0 < (formato == TB_OMT_NV12 ? w : w * 4) || (formato == TB_OMT_NV12 && (!p1 || s1 < w))) return -1;
        std::lock_guard<std::mutex> l(mv);
        if (!prepararVmx(w, h, calidadPedida(cs))) return -1;
        int64_t t = ahora100ns();
        VMX_ERR r;
        if (formato == TB_OMT_NV12) r = VMX_EncodeNV12(vmx, (BYTE *)p0, s0, (BYTE *)p1, s1, 0);
        else {
            const uint8_t *src = p0; int paso = s0;
            if (formato == TB_OMT_RGBX) {    // libvmx quiere B,G,R: se cambian de lugar rojo y azul
                paso = w * 4; rgb.resize((size_t)paso * (size_t)h);
                for (int y = 0; y < h; y++) {
                    const uint8_t *a = p0 + (size_t)y * (size_t)s0; uint8_t *b = rgb.data() + (size_t)y * (size_t)paso;
                    for (int x = 0; x < w; x++) {
                        uint32_t v; memcpy(&v, a + x * 4, 4);
                        v = (v & 0xFF00FF00u) | ((v & 0xFFu) << 16) | ((v >> 16) & 0xFFu);
                        memcpy(b + x * 4, &v, 4);
                    }
                }
                src = rgb.data();
            }
            r = VMX_EncodeBGRX(vmx, (BYTE *)src, paso, 0);
        }
        if (r != VMX_ERR_OK) return -1;
        tmp.resize((size_t)w * (size_t)h * 4 + 65536);
        int n = VMX_SaveTo(vmx, tmp.data(), (int)tmp.size());
        if (n <= 0 || (size_t)n + CABEZA + EXT_VIDEO > MAX_VIDEO) return -1;
        auto b = std::make_shared<Bytes>((size_t)(CABEZA + EXT_VIDEO + n));
        cabeza(b->data(), TIPO_VIDEO, t, EXT_VIDEO + n);
        uint8_t *p = b->data() + CABEZA;
        poner<uint32_t>(p, FOURCC_VMX1); poner<int32_t>(p, w); poner<int32_t>(p, h); poner<int32_t>(p, fps * 1000); poner<int32_t>(p, 1000);
        poner<float>(p, (float)w / (float)h); poner<int32_t>(p, 0); poner<int32_t>(p, 709);
        memcpy(p, tmp.data(), (size_t)n);
        int previo = VMX_GetEncodedPreviewLength(vmx);
        Paquete paq{b, previo > 0 && previo <= n ? (size_t)previo : 0, TIPO_VIDEO};
        int k = 0;
        for (auto &c : cs) k += encolar(*c, paq);
        return k;
    }

    // ---------------------------------------------------------------- audio

    /// [planos] ya tiene los canales uno tras otro. Se llama con «ma» tomado.
    int audio(const std::vector<std::shared_ptr<Cliente>> &cs, int muestras, int canales, int hz) {
        // El micrófono entrega a saltos: la hora se cuenta por muestras y solo se corrige si se separa más de 100 ms del reloj.
        int64_t real = ahora100ns() - (int64_t)muestras * 10000000 / hz;
        int64_t t = audioT + audioN * 10000000 / hz;
        if (hz != audioHz || t - real > 1000000 || real - t > 1000000) { audioHz = hz; audioT = t = real; audioN = 0; }
        audioN += muestras;
        uint32_t activos = 0; int na = 0;
        size_t lc = (size_t)muestras * 4;
        auto b = std::make_shared<Bytes>((size_t)(CABEZA + EXT_AUDIO) + lc * (size_t)canales);
        uint8_t *d = b->data() + CABEZA + EXT_AUDIO;
        for (int c = 0; c < canales; c++) {      // los canales en silencio total no viajan
            const float *f = planos.data() + (size_t)c * (size_t)muestras;
            if (std::all_of(f, f + muestras, [](float x) { return x == 0.f; })) continue;
            memcpy(d + (size_t)na * lc, f, lc); activos |= 1u << c; na++;
        }
        b->resize((size_t)(CABEZA + EXT_AUDIO) + lc * (size_t)na);
        cabeza(b->data(), TIPO_AUDIO, t, (int32_t)(b->size() - CABEZA));
        uint8_t *p = b->data() + CABEZA;
        poner<uint32_t>(p, FOURCC_FPA1); poner<int32_t>(p, hz); poner<int32_t>(p, muestras); poner<int32_t>(p, canales);
        poner<uint32_t>(p, activos); poner<int32_t>(p, 0);
        int k = 0;
        Paquete paq{b, 0, TIPO_AUDIO};
        for (auto &c : cs) k += encolar(*c, paq);
        return k;
    }

    std::vector<std::shared_ptr<Cliente>> oyentes() {
        auto cs = lista();
        cs.erase(std::remove_if(cs.begin(), cs.end(), [](const std::shared_ptr<Cliente> &c) { return !c->vivo || !(c->pide & TIPO_AUDIO); }), cs.end());
        return cs;
    }
};

static bool audioValido(const void *d, int muestras, int canales, int hz) {
    return d && muestras > 0 && muestras <= 8192 && canales > 0 && canales <= MAX_CANALES && hz >= 8000 && hz <= 192000;
}

extern "C" {

tb_omt *tb_omt_crear(const char *producto, const char *version, int calidad) {
    auto *o = new tb_omt();
    o->calidad = calidad;
    o->info = "<OMTInfo ProductName=\"" + xml(producto) + "\" Manufacturer=\"QFCORP\" Version=\"" + xml(version) + "\" />";
    if (pipe(o->despertar) != 0 || !o->abrir()) {
        for (int f : o->despertar) if (f >= 0) close(f);
        delete o;
        return nullptr;
    }
    o->acepta = std::thread([o] { o->aceptar(); });
    return o;
}

int tb_omt_puerto(tb_omt *o) { return o ? o->puerto : 0; }

int tb_omt_pide_video(tb_omt *o) {
    if (!o) return 0;
    for (auto &c : o->lista()) if (c->vivo && (c->pide & TIPO_VIDEO)) return 1;
    return 0;
}

int tb_omt_video(tb_omt *o, int formato, const uint8_t *p0, int s0, const uint8_t *p1, int s1, int w, int h, int fps) {
    return o ? o->video(formato, p0, s0, p1, s1, w, h, fps) : -1;
}

int tb_omt_audio16(tb_omt *o, const int16_t *d, int muestras, int canales, int hz) {
    if (!o || !audioValido(d, muestras, canales, hz)) return -1;
    auto cs = o->oyentes();
    if (cs.empty()) return 0;
    std::lock_guard<std::mutex> l(o->ma);
    o->planos.resize((size_t)muestras * (size_t)canales);
    for (int c = 0; c < canales; c++) for (int i = 0; i < muestras; i++)
        o->planos[(size_t)c * (size_t)muestras + (size_t)i] = (float)d[i * canales + c] / 32768.f;
    return o->audio(cs, muestras, canales, hz);
}

int tb_omt_audio_f32(tb_omt *o, const float *const *d, int muestras, int canales, int hz) {
    if (!o || !audioValido(d, muestras, canales, hz)) return -1;
    auto cs = o->oyentes();
    if (cs.empty()) return 0;
    std::lock_guard<std::mutex> l(o->ma);
    o->planos.resize((size_t)muestras * (size_t)canales);
    for (int c = 0; c < canales; c++) memcpy(o->planos.data() + (size_t)c * (size_t)muestras, d[c], (size_t)muestras * 4);
    return o->audio(cs, muestras, canales, hz);
}

void tb_omt_leer_estado(tb_omt *o, tb_omt_estado *e) {
    if (!e) return;
    memset(e, 0, sizeof *e);
    if (!o) return;
    for (auto &c : o->lista()) if (c->vivo) {
        if (c->pide & TIPO_VIDEO) e->receptores++;
        int t = c->tally;
        e->en_previo |= t & 1; e->al_aire |= t >> 1;
    }
    e->cuadros = o->cuadros; e->perdidos = o->perdidos; e->bytes = o->bytes;
}

void tb_omt_cerrar(tb_omt *o) {
    if (!o) return;
    o->vivo = false;
    ssize_t r = write(o->despertar[1], "x", 1); (void)r;
    if (o->acepta.joinable()) o->acepta.join();
    close(o->fd);
    std::vector<std::shared_ptr<Cliente>> cs;
    { std::lock_guard<std::mutex> l(o->mc); cs.swap(o->clientes); }
    for (auto &c : cs) o->soltar(c);
    { std::lock_guard<std::mutex> l(o->mv); if (o->vmx) VMX_Destroy(o->vmx); }
    for (int f : o->despertar) close(f);
    delete o;
}

}  // extern "C"
