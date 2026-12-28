// OmgWorldgen: baut eine Welt aus Startwert und Einstellungen.
//
// Ablauf: Küstenform, Gebirge und Vulkan, Abtragung durch Regen, Fluss mit Quellsee, Dorfplätze,
// Wege samt Brücke, Bodenarten, Pflanzen. Am Ende steht eine Prüfung; ist der Start nicht
// bewohnbar oder ein Dorf unerreichbar, beginnt es mit dem nächsten abgeleiteten Startwert.
//
// Gleiche Angaben müssen auf jedem Rechner dieselbe Welt ergeben, denn im Netz und im Spielstand
// reisen nur Startwert und Einstellungen. Deshalb eigene Winkel- und Exponentialfunktionen und
// nur Grundrechenarten, deren Ergebnis die Norm festlegt.
#include "gd.h"
#include <algorithm>
#include <cmath>
#include <functional>
#include <queue>
#include <thread>

namespace {
// Jede Änderung, die eine Landschaft anders ausfallen lässt, bekommt eine neue Nummer. Welten aus
// Spielständen nennen ihre Nummer und werden damit genau wie damals gebaut.
// 1: erste Fassung. 2: Ein Weg führt an beiden Enden gerade auf die Brücke, Furten nur noch im Notfall.
// 3: Wege bilden ein verzweigtes Netz statt eines Sterns, schlängeln sich, und nichts wächst darauf.
const int GEN_VERSION = 3;
enum Set { POINTS, SHAPE, LAND, RELIEF, VOLCANO, RIVER, CLIMATE, FOREST, RICH, TOWNS, APART, SETTINGS };
enum Shape { ISLAND, CRESCENT, ISLES, BROAD };
enum Climate { MILD, WARM, COOL, DRY };
enum Spot { VILLAGE, TEMPLE, QUARRY, HARBOUR, FIELDS, CLEARING, RUIN, NEST, CRATER, HAMLET, OUTPOST, HIDEOUT, SPOTS };
enum Kind { OAK, BIRCH, PINE, GOLD, BLOSSOM, DEAD, SNOWPINE, PALM, BUSH, BERRY, FERN, HERB, FLAX, REED, MUSHROOM, LOG, STUMP, ROCK_S, ROCK_M, ROCK_L, KINDS };
const float CELL = 1.5f; const double PI = 3.14159265358979323846;
typedef std::vector<float> Map;

inline float cl(float v, float a = 0, float b = 1) { return v < a ? a : v > b ? b : v; }
inline float st(float a, float b, float x) { float t = cl((x - a) / (b - a)); return t * t * (3 - 2 * t); }
inline float mix(float a, float b, float t) { return a + (b - a) * t; }
double sn(double x) { double k = std::floor(x / PI + .5); x -= k * PI; double q = x * x, r = x * (1 - q / 6 * (1 - q / 20 * (1 - q / 42 * (1 - q / 72 * (1 - q / 110))))); return ((i64)k & 1) ? -r : r; }
double cs(double x) { return sn(x + PI / 2); }
float ex(double x) { if (x < -40) return 0; double k = std::floor(x / 0.69314718055994531 + .5), r = x - k * 0.69314718055994531, e = 1 + r * (1 + r / 2 * (1 + r / 3 * (1 + r / 4 * (1 + r / 5 * (1 + r / 6 * (1 + r / 7)))))); return (float)std::ldexp(e, (int)k); }
double at2(double y, double x) { double a = std::fabs(x), b = std::fabs(y), z = std::min(a, b) / (std::max(a, b) + 1e-12), q = z * z, r = z * (.99997726 + q * (-.33262347 + q * (.19354346 + q * (-.11643287 + q * (.05265332 - q * .01172120))))); if (b > a) r = PI / 2 - r; if (x < 0) r = PI - r; return y < 0 ? -r : r; }

struct Rng { u64 s = 1; explicit Rng(u64 v) { s = (v ^ 0x9E3779B97F4A7C15ull) * 6364136223846793005ull + 1442695040888963407ull; for (int i = 0; i < 4; i++) u(); }
	u32 u() { u64 o = s; s = o * 6364136223846793005ull + 1442695040888963407ull; u32 x = (u32)(((o >> 18) ^ o) >> 27), r = (u32)(o >> 59); return (x >> r) | (x << ((32 - r) & 31)); }
	float f() { return (float)(u() >> 8) * (1.0f / 16777216.0f); } float in(float a, float b) { return a + (b - a) * f(); } int n(int k) { return k > 0 ? (int)(((u64)u() * k) >> 32) : 0; } };

// Verteilt unabhängige Zeilen auf mehrere Kerne; das Ergebnis hängt nicht von deren Zahl ab.
void par(int n, const std::function<void(int, int)> &f) {
	int t = std::max(1, std::min(8, (int)std::thread::hardware_concurrency())); std::vector<std::thread> w; for (int i = 1; i < t; i++) w.emplace_back(f, n * i / t, n * (i + 1) / t); f(0, n / t); for (auto &x : w) x.join();
}

struct Point { float x, z, y, w; };
struct Ring { float x, z, r; };
struct Place { int kind; float x, z, r; };

struct World {
	int N = 1025; float H = 768; u64 seed = 1; float set[SETTINGS] = {1025, 0, .5f, .5f, 1, 1, 0, .5f, .5f, 3, .5f}; u32 salt = 0;
	Map h, inland, rd; std::vector<i32> ri; std::vector<Point> river; std::vector<Place> spots; std::vector<std::vector<Point>> paths; std::vector<Point> bridge; float lake[5] = {0, 0, 0, 0, 0}; bool has_lake = false;
	Ring volcano = {0, 0, 0}; Ring peak = {0, 0, 0}; Map road, forest, sand, ash, grass, dry; std::vector<float> plants; std::vector<float> report; float snow = 122; float gx[16], gz[16];
	int tries = 0; int version = GEN_VERSION;

	World() { for (int i = 0; i < 16; i++) { gx[i] = (float)cs(i * PI / 8 + .1); gz[i] = (float)sn(i * PI / 8 + .1); } }
	float X(int i) const { return i * CELL - H; }
	// ------------------------------------------------------------------ Rauschen
	float g(int i, int j, u32 s, float u, float v) const { u32 q = (u32)i * 374761393u + (u32)j * 668265263u + (s + salt) * 2246822519u; q = (q ^ (q >> 13)) * 1274126177u; q ^= q >> 16; return gx[q & 15] * u + gz[q & 15] * v; }
	float noise(float x, float z, u32 s) const { float a = std::floor(x), b = std::floor(z), u = x - a, v = z - b, p = u * u * u * (u * (u * 6 - 15) + 10), q = v * v * v * (v * (v * 6 - 15) + 10); int i = (int)a, j = (int)b;
		return mix(mix(g(i, j, s, u, v), g(i + 1, j, s, u - 1, v), p), mix(g(i, j + 1, s, u, v - 1), g(i + 1, j + 1, s, u - 1, v - 1), p), q) * 1.6f; }
	float val(float x, float z, float f, u32 s) const { return noise(x * f + 80.3f, z * f + 41.7f, s); }
	float fbm(float x, float z, float f, int o, u32 s, float gain = .5f) const { float r = 0, a = 1; for (int i = 0; i < o; i++) { r += val(x, z, f, s + i) * a; f *= 2; a *= gain; } return r; }
	float ridge(float x, float z, float f, int o, u32 s) const { float r = 0, a = 1; for (int i = 0; i < o; i++) { r += (1 - 2 * std::fabs(val(x, z, f, s + i))) * a; f *= 2; a *= .5f; } return r; }
	static float hill(float x, float z, float cx, float cz, float rx, float rz, float c = 1, float s = 0) { float u = ((x - cx) * c + (z - cz) * s) / rx, v = (-(x - cx) * s + (z - cz) * c) / rz; return ex(-(double)(u * u + v * v)); }
	float get(const Map &m, float x, float z) const { float u = cl((x + H) / CELL, 0, N - 1.001f), v = cl((z + H) / CELL, 0, N - 1.001f); int i = (int)u, j = (int)v; u -= i; v -= j; const float *q = &m[(size_t)j * N + i]; return (q[0] * (1 - u) + q[1] * u) * (1 - v) + (q[N] * (1 - u) + q[N + 1] * u) * v; }
	int cell(float x, float z) const { return std::min(std::max((int)((z + H) / CELL + .5f), 0), N - 1) * N + std::min(std::max((int)((x + H) / CELL + .5f), 0), N - 1); }
	void blur(Map &m, float sig) const {
		int r = (int)(sig * 3 + .5f); std::vector<float> k(r + 1); float sum = 0; for (int i = 0; i <= r; i++) { k[i] = ex(-.5 * i * i / (sig * sig)); sum += i ? 2 * k[i] : k[i]; } for (auto &v : k) v /= sum; Map t(m.size()); int n = N;
		par(n, [&](int a, int b) { for (int j = a; j < b; j++) for (int i = 0; i < n; i++) { float v = m[(size_t)j * n + i] * k[0]; for (int o = 1; o <= r; o++) v += (m[(size_t)j * n + std::max(i - o, 0)] + m[(size_t)j * n + std::min(i + o, n - 1)]) * k[o]; t[(size_t)j * n + i] = v; } });
		par(n, [&](int a, int b) { for (int j = a; j < b; j++) for (int i = 0; i < n; i++) { float v = t[(size_t)j * n + i] * k[0]; for (int o = 1; o <= r; o++) v += (t[(size_t)std::max(j - o, 0) * n + i] + t[(size_t)std::min(j + o, n - 1) * n + i]) * k[o]; m[(size_t)j * n + i] = v; } });
	}
	// Abstand zum Linienzug und nächster Punkt, nur bis R
	void near(const std::vector<Point> &p, float R, Map &d, std::vector<i32> &ix) const {
		d.assign((size_t)N * N, 1e9f); ix.assign((size_t)N * N, 0); int e = (int)(R / CELL) + 1;
		par(N, [&](int a, int b) { for (int k = 0; k < (int)p.size(); k++) { int ci = (int)((p[k].x + H) / CELL), cj = (int)((p[k].z + H) / CELL); for (int j = std::max(a, cj - e); j < std::min(b, cj + e + 1); j++) { float dz = X(j) - p[k].z; for (int i = std::max(0, ci - e); i < std::min(N, ci + e + 1); i++) { float dx = X(i) - p[k].x, q = dx * dx + dz * dz; size_t m = (size_t)j * N + i; if (q < d[m]) { d[m] = q; ix[m] = k; } } } }
			for (size_t m = (size_t)a * N; m < (size_t)b * N; m++) d[m] = d[m] < R * R ? std::sqrt(d[m]) : 1e9f; });
	}
	static std::vector<Point> spline(std::vector<Point> p, float gap = 2) {
		std::vector<Point> f, o; if (p.size() < 2) return p; Point a = {2 * p[0].x - p[1].x, 2 * p[0].z - p[1].z, p[0].y, p[0].w}, b = p.back(), c = p[p.size() - 2]; p.insert(p.begin(), a); p.push_back({2 * b.x - c.x, 2 * b.z - c.z, b.y, b.w});
		for (size_t i = 1; i + 2 < p.size(); i++) for (int s = 0; s < 40; s++) { float t = s / 40.0f; auto m = [&](float q, float r, float u, float v) { return .5f * (2 * r + (u - q) * t + (2 * q - 5 * r + 4 * u - v) * t * t + (3 * r - q - 3 * u + v) * t * t * t); }; f.push_back({m(p[i - 1].x, p[i].x, p[i + 1].x, p[i + 2].x), m(p[i - 1].z, p[i].z, p[i + 1].z, p[i + 2].z), mix(p[i].y, p[i + 1].y, t), mix(p[i].w, p[i + 1].w, t)}); }
		f.push_back(p[p.size() - 2]); float run = 0, next = 0; for (size_t i = 0; i + 1 < f.size(); i++) { float dx = f[i + 1].x - f[i].x, dz = f[i + 1].z - f[i].z, l = std::sqrt(dx * dx + dz * dz); while (next < run + l && l > 0) { float t = (next - run) / l; o.push_back({mix(f[i].x, f[i + 1].x, t), mix(f[i].z, f[i + 1].z, t), mix(f[i].y, f[i + 1].y, t), mix(f[i].w, f[i + 1].w, t)}); next += gap; } run += l; }
		o.push_back(f.back()); return o;
	}

	// ------------------------------------------------------------------ Grundform
	void form() {
		Rng r(seed * 31 + salt); float land = set[LAND], relief = set[RELIEF], k = H / 768; int shape = (int)set[SHAPE]; std::vector<Ring> blobs, bays, isles; float turn = r.in(0, 6.2832f);
		if (shape == ISLES) { blobs.push_back({r.in(-.12f, .12f) * H, r.in(-.12f, .12f) * H, H * (.42f + .16f * land)}); int n = 4 + r.n(3); for (int i = 0; i < n; i++) { float a = turn + i * 6.2832f / n + r.in(-.3f, .3f), q = r.in(.12f, .20f) * H * (.8f + .5f * land), d = blobs[0].r + q + r.in(-.02f, .10f) * H; d = std::min(d, H * .93f - q); blobs.push_back({(float)cs(a) * d, (float)sn(a) * d, q}); } }
		else blobs.push_back({0, 0, H * (shape == BROAD ? .78f + .08f * land : shape == CRESCENT ? .70f + .14f * land : .60f + .20f * land)});
		if (shape == CRESCENT) bays.push_back({(float)cs(turn) * blobs[0].r * .72f, (float)sn(turn) * blobs[0].r * .72f, blobs[0].r * .50f});
		int nb = shape == ISLES ? 1 : 2 + r.n(3); std::vector<Ring> dents; for (int i = 0; i < nb; i++) { float a = turn + 2.2f + i * 1.5f + r.in(-.4f, .4f); dents.push_back({(float)cs(a) * blobs[0].r * .95f, (float)sn(a) * blobs[0].r * .95f, r.in(80, 125) * k}); }
		for (int i = 0; i < 6; i++) { float a = r.in(0, 6.2832f), d = blobs[0].r + r.in(50, 110) * k; if (d < H * .88f) isles.push_back({(float)cs(a) * d, (float)sn(a) * d, r.in(14, 36)}); }
		float p1 = r.in(0, 6.28f), p2 = r.in(0, 6.28f), p3 = r.in(0, 6.28f), bx = blobs[0].x, bz = blobs[0].z, R0 = blobs[0].r;
		// Gebirge auf der einen Seite, Vulkan und Hügel auf den anderen; das Dorf sucht sich später die flache Mitte.
		float ma = turn + (shape == CRESCENT ? 3.1416f : r.in(-.5f, .5f)), md = R0 * .55f, mx = bx + (float)cs(ma) * md, mz = bz + (float)sn(ma) * md, mc = (float)cs(ma + PI / 2), ms = (float)sn(ma + PI / 2), len = R0 * .46f, wide = R0 * .25f; struct Peak { float x, z, r, h; }; std::vector<Peak> tops;
		for (int i = 0; i < 3; i++) { float q = (i - 1) * len * .55f + r.in(-30, 30); tops.push_back({mx + mc * q + r.in(-20, 20), mz + ms * q + r.in(-20, 20), r.in(70, 98) * k, r.in(.55f, 1.0f)}); }
		float va = ma + (r.f() < .5f ? 1 : -1) * r.in(1.5f, 2.0f), vd = R0 * .56f; volcano = {bx + (float)cs(va) * vd, bz + (float)sn(va) * vd, set[VOLCANO] > 0 ? (150 + 70 * relief) * k : 0};
		struct Rise { float x, z, a, b, c, s, h; }; std::vector<Rise> rises; for (int i = 0; i < 4; i++) { float a = ma + 2.2f + i * .8f + r.in(-.3f, .3f), d = R0 * r.in(.45f, .75f), t = r.in(0, 3.14f); rises.push_back({bx + (float)cs(a) * d, bz + (float)sn(a) * d, r.in(90, 160) * k, r.in(70, 120) * k, (float)cs(t), (float)sn(t), r.in(10, 28)}); }
		float up = 14 + 100 * relief, tall = 24 + 160 * relief; h.assign((size_t)N * N, 0); inland = h;
		par(N, [&](int a, int b) { for (int j = a; j < b; j++) for (int i = 0; i < N; i++) {
			float x = X(i), z = X(j), wx = x + fbm(x, z, .0046f, 4, 11) * 74 * k, wz = z + fbm(x, z, .0046f, 4, 21) * 74 * k, d = -1e9f;
			for (auto &q : blobs) { float u = wx - q.x, v = wz - q.z, l = shape == BROAD ? std::sqrt(std::sqrt(u * u * u * u + v * v * v * v)) : std::sqrt(u * u + v * v); d = std::max(d, q.r - l); }
			for (auto &q : bays) { float u = wx - q.x, v = wz - q.z; d = std::min(d, std::sqrt(u * u + v * v) - q.r); }
			double an = at2(wz - bz, wx - bx); d += (float)(46 * sn(an * 2 + p1) + 32 * sn(an * 3 + p2) + 22 * sn(an * 5 + p3)) * k * (shape == ISLES ? .5f : 1); for (auto &q : dents) d -= 130 * k * hill(x, z, q.x, q.z, q.r, q.r);
			float ln = st(-60, 120, d), cf = st(-.1f, .7f, val(x, z, .0062f, 25) + .35f * val(x, z, .015f, 26)), is = 0; for (auto &q : isles) is += hill(x, z, q.x, q.z, q.r, q.r * .8f) * 42;
			float y = -34 + 34 * st(-190, 0, d) + is * st(40, -60, d) + (3.5f + 13 * cf) * st(0, 96 - 74 * cf, d) + 7 * (1 - cf) * st(60, 330, d);
			y += (fbm(x, z, .006f, 5, 31, .46f) * 6.5f * (.45f + 1.1f * relief) + fbm(x, z, .0021f, 2, 41) * 4) * ln;
			float mxx = x + fbm(x, z, .007f, 3, 51) * 34, mzz = z + fbm(x, z, .007f, 3, 61) * 34, rg = ridge(mxx, mzz, .0052f, 5, 71), nf = hill(x, z, mx, mz, len, wide, mc, ms) * st(-40, 90, d), pk = 0; for (auto &q : tops) pk += hill(x, z, q.x, q.z, q.r, q.r * .85f) * q.h;
			y += nf * (up * .65f + up * .35f * rg) + pk * st(-20, 80, d) * tall * (.70f + .30f * rg); for (auto &q : rises) y += hill(x, z, q.x, q.z, q.a, q.b, q.c, q.s) * q.h * (.4f + 1.2f * relief) * (.75f + .3f * rg) * st(0, 70, d);
			if (volcano.r > 0) { float u = x - volcano.x, v = z - volcano.z, l = std::sqrt(u * u + v * v) + fbm(x, z, .012f, 3, 81) * 12, c = cl(1 - l / volcano.r), hv = (60 + 130 * relief) * k; y += hv * c * std::sqrt(c) * (1 + .10f * ridge(x, z, .02f, 3, 91)); if (l < 40 * k) y = std::min(y, hv * .58f + (l / (40 * k)) * (l / (40 * k)) * hv * .26f); }
			h[(size_t)j * N + i] = y; inland[(size_t)j * N + i] = d; } });
	}
	// Regentropfen tragen Boden ab und lagern ihn in Senken wieder ab.
	void erode() {
		Rng r(seed * 17 + salt + 5); int all = (int)(150000.0 * N * N / (1025.0 * 1025.0)); struct Drop { float z, x, vz, vx, load, w; }; std::vector<Drop> p(all / 5); Map q, dh((size_t)N * N);
		for (int round = 0; round < 5; round++) {
			for (auto &d : p) d = {r.f() * (N - 4) + 2, r.f() * (N - 4) + 2, 0, 0, 0, 1}; q = h; blur(q, .8f); std::fill(dh.begin(), dh.end(), 0.0f);
			for (int s = 0; s < 46; s++) for (auto &d : p) {
				int j = (int)d.z, i = (int)d.x; size_t k = (size_t)j * N + i; if (q[k] < -1) continue; float gz = (q[k + N] - q[k - N]) / (2 * CELL), gx_ = (q[k + 1] - q[k - 1]) / (2 * CELL); d.vz = d.vz * .72f - gz * .9f; d.vx = d.vx * .72f - gx_ * .9f; float l = std::sqrt(d.vz * d.vz + d.vx * d.vx) + 1e-6f, m = std::min(l, 1.4f), g_ = std::max(m, .35f) / l;
				d.z = cl(d.z + d.vz * g_, 2, N - 3.0f); d.x = cl(d.x + d.vx * g_, 2, N - 3.0f); size_t k2 = (size_t)(int)d.z * N + (int)d.x; float drop = q[k] - q[k2], cap = std::max(drop, .01f) * l * d.w * 2.6f, c = d.load > cap ? (d.load - cap) * .22f : -std::min((cap - d.load) * .16f, std::max(drop, 0.0f) * .5f); d.load -= c; dh[k] += c; d.w *= .976f; }
			blur(dh, .8f); for (size_t k = 0; k < h.size(); k++) h[k] += dh[k] * .6f;
		}
	}

	// ------------------------------------------------------------------ Grobraster für Wasserlauf und Wege
	int M = 0; float cg = 6; Map low; float GX(int i) const { return i * cg - H; }
	void coarse() { M = (N - 1) / 4 + 1; low.assign((size_t)M * M, 0); for (int j = 0; j < M; j++) for (int i = 0; i < M; i++) low[(size_t)j * M + i] = h[(size_t)j * 4 * N + i * 4]; }
	int gc(float x, float z) const { return std::min(std::max((int)((z + H) / cg + .5f), 0), M - 1) * M + std::min(std::max((int)((x + H) / cg + .5f), 0), M - 1); }
	void flow() {
		river.clear(); has_lake = false; rd.assign((size_t)N * N, 1e9f); ri.assign((size_t)N * N, 0); if (set[RIVER] <= 0) return;
		coarse(); Map s = low; { std::vector<float> t = s; for (int j = 1; j < M - 1; j++) for (int i = 1; i < M - 1; i++) { size_t k = (size_t)j * M + i; s[k] = (t[k] * 4 + t[k - 1] + t[k + 1] + t[k - M] + t[k + M]) / 8; } }
		// Vom Meer aus aufwärts: Jede Zelle merkt sich, wohin ihr Wasser abläuft.
		typedef std::pair<float, int> Q; std::priority_queue<Q, std::vector<Q>, std::greater<Q>> q; std::vector<i32> to((size_t)M * M, -2); Map full((size_t)M * M, 0), way((size_t)M * M, 0);
		for (int k = 0; k < M * M; k++) if (s[k] <= 0) { bool edge = false; int x = k % M, z = k / M; if (x == 0 || z == 0 || x == M - 1 || z == M - 1) edge = true; if (edge) { to[k] = -1; full[k] = 0; q.push({0, k}); } }
		while (!q.empty()) { Q e = q.top(); q.pop(); int x = e.second % M, z = e.second / M; for (int d = 0; d < 8; d++) { static const int DX[8] = {1, 0, -1, 0, 1, 1, -1, -1}, DZ[8] = {0, 1, 0, -1, 1, -1, 1, -1}; int X_ = x + DX[d], Z_ = z + DZ[d]; if (X_ < 0 || Z_ < 0 || X_ >= M || Z_ >= M) continue; int m = Z_ * M + X_; if (to[m] != -2) continue; to[m] = e.second; full[m] = std::max(std::max(s[m], 0.0f), e.first); way[m] = s[m] <= 0 ? 0 : way[e.second] + (d < 4 ? 1.0f : 1.4142f) * cg; q.push({full[m] + (s[m] > 0 ? .01f * (d < 4 ? 1 : 1.4f) : 0), m}); } }
		Rng r(seed * 13 + salt + 9); int src = -1; float best = -1e9f; for (int j = 8; j < M - 8; j += 2) for (int i = 8; i < M - 8; i += 2) { int k = j * M + i; if (s[k] < 14 || to[k] < 0) continue; float sl = std::fabs(s[k + 3] - s[k - 3]) + std::fabs(s[k + 3 * M] - s[k - 3 * M]), x = GX(i), z = GX(j), v = std::sqrt((x - volcano.x) * (x - volcano.x) + (z - volcano.z) * (z - volcano.z)); float sc = std::min(way[k], 760.0f) + std::min(s[k], 90.0f) * 2.2f - sl * 5 - std::max(0.0f, volcano.r * 1.05f - v) * 4 + r.f() * 60; if (sc > best) { best = sc; src = k; } }
		if (src < 0 || way[src] < 180) return;
		std::vector<Point> p; int k = src, last = src; for (int step = 0; k >= 0; step++) { if (step % 7 == 0 || s[k] <= 0) p.push_back({GX(k % M), GX(k / M), full[k], 0}); last = k; if (s[k] <= 0) break; k = to[k]; } (void)last;
		if (p.size() < 4) return; Point a = p[p.size() - 2], b = p.back(); float dx = b.x - a.x, dz = b.z - a.z, l = std::sqrt(dx * dx + dz * dz) + 1e-3f; for (int i = 1; i < 4; i++) p.push_back({b.x + dx / l * 22 * i, b.z + dz / l * 22 * i, 0, 0}); for (size_t i = 1; i + 4 < p.size(); i++) { p[i].x += val(p[i].x, p[i].z, .02f, 131) * 9; p[i].z += val(p[i].x, p[i].z, .02f, 132) * 9; }
		river = spline(p); int n = (int)river.size(); std::vector<float> y(n); for (int i = 0; i < n; i++) { float v = 0, w = 0; for (int o = -12; o <= 12; o++) { int m = std::min(std::max(i + o, 0), n - 1); v += std::max(river[m].y, 0.0f); w++; } y[i] = v / w; }
		int sea = n - 1; while (sea > 0 && get(h, river[sea].x, river[sea].z) < .5f) sea--; for (int i = 0; i < n; i++) y[i] = i >= sea ? 0 : std::max(0.0f, std::min(y[i] - .6f, (sea - i) * .6f)); for (int i = 1; i < n; i++) y[i] = std::min(y[i], y[i - 1]);
		// Die steilste Strecke wird zum Wasserfall: oben eben, dann in einem Zug hinab.
		int f = -1; float most = 7; for (int i = 40; i + 30 < sea; i++) { float d = y[i - 28] - y[i]; if (d > most) { most = d; f = i; } } if (f > 0) { for (int i = f - 28; i < f; i++) y[i] = y[f - 28] - (i - f + 28) * .01f; }
		for (int i = 0; i < n; i++) { float t = (float)i / n, w = 4.6f + 3.2f * t + val(river[i].x, river[i].z, .03f, 141) * 1.1f; w = mix(w, 11, st(70, 25, (float)(sea - i))); if (i > sea) w = mix(11, 23, cl((i - sea) / 34.0f)); river[i].y = y[i]; river[i].w = std::max(w, 3.8f); }
		has_lake = true; float lx = r.in(28, 42), lz = r.in(20, 30); lake[0] = river[0].x; lake[1] = river[0].y; lake[2] = river[0].z; lake[3] = lx; lake[4] = lz; for (int i = 0; i < n && i < 40; i++) { float u = (river[i].x - lake[0]) / lx, v = (river[i].z - lake[2]) / lz; if (u * u + v * v < 1) river[i].y = river[0].y; }
		near(river, 200, rd, ri); std::vector<float> steep(n, 0); for (int i = 1; i + 1 < n; i++) steep[i] = std::max({std::fabs(river[i].y - river[i - 1].y) > 2.5f ? 1.0f : 0.0f, std::fabs(river[i + 1].y - river[i].y) > 2.5f ? 1.0f : 0.0f});
		par(N, [&](int a_, int b_) { for (int j = a_; j < b_; j++) for (int i = 0; i < N; i++) { size_t m = (size_t)j * N + i; float x = X(i), z = X(j), D = rd[m], y0 = h[m], d = inland[m]; if (D < 1e8f) { const Point &q_ = river[ri[m]]; float o = D - q_.w, sr = D / q_.w, bank = q_.y + .55f + cl(o, 0, 40) * .10f, far_ = 34 + 10 * val(x, z, .02f, 121), kk = st(far_, 0, o) * st(-30, 20, d); float h2 = y0 * (1 - kk) + cl(y0, bank, bank + cl(o, 0, 99) * .75f) * kk;
				if (sr < 1.28f) { float bed = q_.y - cl(1 - sr * sr) * cl(q_.w * .22f, 1.2f, 3.4f) - .15f - steep[ri[m]] * 5, bl = st(1.28f, .92f, sr) * st(-60, 0, d); h2 = h2 * (1 - bl) + std::min(bed, h2) * bl; } y0 = h2; }
			float u = (x - lake[0]) / lake[3], v = (z - lake[2]) / lake[4], L = std::sqrt(u * u + v * v) + val(x, z, .03f, 131) * .12f; if (L < 1.45f && !(D < 1e8f && L > 1.02f && D / river[ri[m]].w < 1.3f)) { float t = st(1, 1.45f, L); y0 = y0 * t + (lake[1] - 6 * cl(1 - L * L) + .9f * st(.9f, 1.15f, L)) * (1 - t); } h[m] = y0; } });
	}

	// ------------------------------------------------------------------ Orte
	void span(float x, float z, float r, float &lo, float &hi) const { lo = hi = get(h, x, z); for (int e = 1; e <= 3; e++) for (int i = 0; i < 8; i++) { double a = i * PI / 4 + e * .4; float v = get(h, x + (float)cs(a) * r * e / 3, z + (float)sn(a) * r * e / 3); lo = std::min(lo, v); hi = std::max(hi, v); } }
	float wet(float x, float z) const { int k = cell(x, z); float d = rd[k] < 1e8f ? rd[k] - river[ri[k]].w : 200; if (has_lake) { float u = (x - lake[0]) / lake[3], v = (z - lake[2]) / lake[4]; d = std::min(d, (std::sqrt(u * u + v * v) - 1) * lake[4]); } return d; }
	std::vector<u8> reach; void flood(float x, float z) {
		coarse(); reach.assign((size_t)M * M, 0); std::vector<int> q; int s = gc(x, z); reach[s] = 1; q.push_back(s); for (size_t e = 0; e < q.size(); e++) { int k = q[e], i = k % M, j = k / M; for (int d = 0; d < 4; d++) { int I = i + (d == 0) - (d == 1), J = j + (d == 2) - (d == 3); if (I < 1 || J < 1 || I >= M - 1 || J >= M - 1) continue; int m = J * M + I; if (reach[m] || low[m] < .3f) continue; float sl = std::max(std::fabs(low[m + 1] - low[m - 1]), std::fabs(low[m + M] - low[m - M])) / (2 * cg); if (sl > .85f || std::fabs(low[m] - low[k]) / cg > .95f) continue; reach[m] = 1; q.push_back(m); } }
	}
	bool clear_of(float x, float z, float r) const { for (auto &q : spots) { float dx = x - q.x, dz = z - q.z, m = q.r + r + 6; if (q.kind != CRATER && dx * dx + dz * dz < m * m) return false; } return true; }
	bool put_spot(int kind, float r, Rng &g_, float x0, float z0, float r0, float r1, const std::function<float(float, float, float, float)> &score) {
		float best = 1e8f, bx = 0, bz = 0; for (int i = 0; i < 900; i++) { double a = g_.f() * 2 * PI; float d = g_.in(r0, r1), x = x0 + (float)cs(a) * d, z = z0 + (float)sn(a) * d; if (std::fabs(x) > H - 90 || std::fabs(z) > H - 90 || !clear_of(x, z, r) || !reach[gc(x, z)]) continue; float lo, hi; span(x, z, r, lo, hi); if (lo < 1.4f && kind != HARBOUR) continue; float s = score(x, z, lo, hi); if (s < best) { best = s; bx = x; bz = z; } }
		if (best > 1e7f) return false; spots.push_back({kind, bx, bz, r}); return true;
	}
	void level(const Place &p) {
		std::vector<float> v; int e = (int)(p.r * 1.8f / CELL) + 1, ci = (int)((p.x + H) / CELL), cj = (int)((p.z + H) / CELL); for (int j = std::max(cj - e, 0); j <= std::min(cj + e, N - 1); j++) for (int i = std::max(ci - e, 0); i <= std::min(ci + e, N - 1); i++) { float dx = X(i) - p.x, dz = X(j) - p.z; if (dx * dx + dz * dz < p.r * p.r && wet(X(i), X(j)) > 8) v.push_back(h[(size_t)j * N + i]); } if (v.empty()) return; std::nth_element(v.begin(), v.begin() + v.size() / 2, v.end()); float y = std::max(v[v.size() / 2], 2.2f), full = p.kind == VILLAGE || p.kind == FIELDS || p.kind >= CLEARING ? .88f : .96f;
		// Sanfte Restwellen behalten, damit der Platz nicht wie gebügelt wirkt.
		for (int j = std::max(cj - e, 0); j <= std::min(cj + e, N - 1); j++) for (int i = std::max(ci - e, 0); i <= std::min(ci + e, N - 1); i++) { size_t m = (size_t)j * N + i; float x = X(i), z = X(j), dx = x - p.x, dz = z - p.z, l = std::sqrt(dx * dx + dz * dz), w = wet(x, z), k = st(p.r * 1.75f, p.r * .62f, l) * st(1, 12, w) * full; if (k <= 0) continue; h[m] = mix(h[m], y + cl(h[m] - y, -14, 14) * .10f + fbm(x, z, .012f, 2, 151) * .8f, k); }
	}
	bool settle() {
		spots.clear(); Rng r(seed * 7 + salt + 21); float best = 1e8f, vx = 0, vz = 0; coarse();
		for (float z = -H + 150; z < H - 150; z += 12) for (float x = -H + 150; x < H - 150; x += 12) { float d = inland[cell(x, z)]; if (d < 95) continue; float lo, hi; span(x, z, 74, lo, hi); if (lo < 2.2f) continue; float w = wet(x, z), v = std::sqrt((x - volcano.x) * (x - volcano.x) + (z - volcano.z) * (z - volcano.z)), y = get(h, x, z); if (w < 60) continue; float s = (hi - lo) + std::fabs(y - 15) * .12f + (w < 88 ? (88 - w) * .4f : w > 140 && !river.empty() ? (w - 140) * .05f : 0) + std::sqrt(x * x + z * z) / H * 7 + std::max(0.0f, volcano.r + 90 - v) * .15f + r.f() * 3; if (s < best) { best = s; vx = x; vz = z; } }
		if (best > 45) return false; spots.push_back({VILLAGE, vx, vz, 74}); level(spots[0]); flood(vx, vz); float vy = get(h, vx, vz); auto W = [&](float x, float z, float m) { return std::max(0.0f, m - wet(x, z)) * 1.5f; };
		if (!put_spot(FIELDS, 48, r, vx, vz, 122, 170, [&](float x, float z, float lo, float hi) { return (hi - lo) + W(x, z, 54) + std::fabs(get(h, x, z) - vy) * .3f; })) return false;
		if (!put_spot(TEMPLE, 24, r, vx, vz, 106, 165, [&](float x, float z, float lo, float hi) { return (hi - lo) * .8f - cl(get(h, x, z) - vy, -10, 24) * .7f + W(x, z, 34); })) return false;
		int want = std::min(std::max((int)set[TOWNS], 1), 6); float apart = (190 + 190 * set[APART]) * std::min(1.15f, H / 768); int named[5] = {CLEARING, RUIN, HAMLET, OUTPOST, HIDEOUT};
		for (int i = 0; i < 5; i++) { if (i >= 2 && i + 1 >= want) break; float need = i + 1 < want ? 48.0f : 34.0f; for (int go = 0; go < 4; go++) if (put_spot(named[i], need - go * 3, r, vx, vz, apart * (1 - go * .13f), apart * (1.5f + i * .2f + go * .2f), [&](float x, float z, float lo, float hi) { float c = 1e9f; for (auto &q : spots) if (q.kind == CLEARING || q.kind == RUIN || q.kind >= HAMLET) { float dx = q.x - x, dz = q.z - z; c = std::min(c, std::sqrt(dx * dx + dz * dz)); } return (hi - lo) + W(x, z, 46) + std::max(0.0f, 210 - go * 25.0f - c) * .2f + r.f() * 3; })) break; }
		put_spot(NEST, 24, r, vx, vz, 150, 260, [&](float x, float z, float lo, float hi) { return (hi - lo) + W(x, z, 32) + r.f() * 6; });
		put_spot(QUARRY, 20, r, vx, vz, 110, 210, [&](float x, float z, float lo, float hi) { return std::fabs((hi - lo) - 11) + W(x, z, 30); });
		put_spot(HARBOUR, 20, r, vx, vz, 110, 520, [&](float x, float z, float lo, float hi) { float dx = x - vx, dz = z - vz; (void)lo; (void)hi; return std::fabs(get(h, x, z) - 2.0f) * 14 + std::sqrt(dx * dx + dz * dz) * .1f + (lo > .8f ? 60 : 0) + W(x, z, 26); });
		for (int k : {NEST, QUARRY, HARBOUR, CLEARING, RUIN}) { bool got = false; for (auto &q : spots) got |= q.kind == k; if (!got) { double a = k * 1.3; spots.push_back({k, vx + (float)cs(a) * 95, vz + (float)sn(a) * 95, 0}); } }
		int top = 0; for (int k = 0; k < N * N; k++) if (h[k] > h[top]) top = k; if (volcano.r > 0) spots.push_back({CRATER, volcano.x, volcano.z, 40 * H / 768}); else spots.push_back({CRATER, X(top % N), X(top / N), 20});
		for (auto &q : spots) if (q.kind != VILLAGE && q.kind != CRATER && q.kind != QUARRY && q.r > 0) level(q); return true;
	}

	// ------------------------------------------------------------------ Wege
	const Place *spot(int kind) const { for (auto &q : spots) if (q.kind == kind) return &q; return nullptr; }
	void bridges() {
		bridge.clear(); if (river.empty()) return; const Place &v = spots[0]; float best = 1e8f; int at = -1; for (int i = 20; i + 20 < (int)river.size(); i++) { const Point &q = river[i]; if (q.y < .5f || q.w > 8.4f || std::fabs(river[i - 8].y - river[i + 8].y) > 1.6f) continue; float dx = q.x - v.x, dz = q.z - v.z, d = std::sqrt(dx * dx + dz * dz); if (d < 74 || d > 330) continue; bool ok = true; for (auto &s : spots) if (s.kind != VILLAGE && s.r > 0) { float ex_ = q.x - s.x, ez = q.z - s.z; if (ex_ * ex_ + ez * ez < (s.r + 20) * (s.r + 20)) ok = false; } if (has_lake) { float ex_ = q.x - lake[0], ez = q.z - lake[2]; if (ex_ * ex_ + ez * ez < 70 * 70) ok = false; } if (!ok) continue; float tx = river[i + 5].x - river[i - 5].x, tz = river[i + 5].z - river[i - 5].z, l = std::sqrt(tx * tx + tz * tz) + 1e-4f, nx = -tz / l, nz = tx / l, ya = get(h, q.x + nx * 12, q.z + nz * 12), yb = get(h, q.x - nx * 12, q.z - nz * 12); float s = d * .1f + std::fabs(ya - yb) * 6 + q.w; if (s < best) { best = s; at = i; } }
		if (at < 0) return; const Point &q = river[at]; float tx = river[at + 5].x - river[at - 5].x, tz = river[at + 5].z - river[at - 5].z, l = std::sqrt(tx * tx + tz * tz) + 1e-4f, nx = -tz / l, nz = tx / l; if ((v.x - q.x) * nx + (v.z - q.z) * nz > 0) { nx = -nx; nz = -nz; } bridge.push_back({q.x - nx * 12, q.z - nz * 12, 0, 0}); bridge.push_back({q.x + nx * 12, q.z + nz * 12, 0, 0});
	}
	std::vector<Point> route(float x0, float z0, float x1, float z1, const std::vector<float> &cost, double climb = 60) const {
		int s = gc(x0, z0), t = gc(x1, z1); typedef std::pair<double, int> Q; std::priority_queue<Q, std::vector<Q>, std::greater<Q>> q; std::vector<double> d((size_t)M * M, 1e18); std::vector<i32> from((size_t)M * M, -1); d[s] = 0; q.push({0, s}); int tx = t % M, tz = t / M;
		while (!q.empty()) { Q e = q.top(); q.pop(); int k = e.second; if (k == t) break; int x = k % M, z = k / M; double here = d[k]; if (e.first - 1e-9 > here + .35 * std::sqrt((double)((x - tx) * (x - tx) + (z - tz) * (z - tz)))) continue; for (int c = 0; c < 8; c++) { static const int DX[8] = {1, 0, -1, 0, 1, 1, -1, -1}, DZ[8] = {0, 1, 0, -1, 1, -1, 1, -1}; int X_ = x + DX[c], Z_ = z + DZ[c]; if (X_ < 1 || Z_ < 1 || X_ >= M - 1 || Z_ >= M - 1) continue; int m = Z_ * M + X_; if (cost[m] <= 0) continue; double l = c < 4 ? 1 : 1.4142135623730951, sl = std::fabs(low[m] - low[k]) / (l * cg), nd = here + l * (cost[m] + sl * sl * climb); if (nd < d[m] - 1e-12) { d[m] = nd; from[m] = k; q.push({nd + .35 * std::sqrt((double)((X_ - tx) * (X_ - tx) + (Z_ - tz) * (Z_ - tz))), m}); } } }
		std::vector<Point> p; if (from[t] < 0 && s != t) return p; for (int k = t; k >= 0; k = from[k]) p.push_back({GX(k % M), GX(k / M), 0, 0}); std::reverse(p.begin(), p.end()); std::vector<Point> o; o.push_back({x0, z0, 0, 0}); for (size_t i = 5; i + 4 < p.size(); i += 5) o.push_back(p[i]); o.push_back({x1, z1, 0, 0}); return o;
	}
	// Lage zur Brücke: `al` längs ab der Mitte, drüben positiv, `ac` quer dazu.
	void at_bridge(float x, float z, float &al, float &ac) const { float ux = (bridge[1].x - bridge[0].x) / 24, uz = (bridge[1].z - bridge[0].z) / 24, dx = x - (bridge[0].x + bridge[1].x) / 2, dz = z - (bridge[0].z + bridge[1].z) / 2; al = dx * ux + dz * uz; ac = dz * ux - dx * uz; }
	// Zwischen den Brückenköpfen zählt für den Wegverlauf die Höhe der Planken, nicht die des Flussbetts;
	// sonst sänke das Ufer zum Wasser hin ab.
	void deck(const std::vector<Point> &p, std::vector<float> &y) const {
		float ux = (bridge[1].x - bridge[0].x) / 24, uz = (bridge[1].z - bridge[0].z) / 24, low_ = river[ri[cell((bridge[0].x + bridge[1].x) / 2, (bridge[0].z + bridge[1].z) / 2)]].y + 1.1f;
		float a = std::max(get(h, bridge[0].x - ux * 2, bridge[0].z - uz * 2), low_), b = std::max(get(h, bridge[1].x + ux * 2, bridge[1].z + uz * 2), low_);
		for (size_t i = 0; i < p.size(); i++) { float al, ac; at_bridge(p[i].x, p[i].z, al, ac); if (std::fabs(ac) < 5 && std::fabs(al) < 15) y[i] = std::max(al < -12 || al > 12 ? y[i] : 0.0f, mix(a, b, cl((al + 12) / 24))); }
	}
	// Führt ein Weg über die Brücke, läuft er an beiden Ufern ein Stück gerade auf die Planken zu.
	// Vom Brückenkopf `e` geht es in Richtung (ux, uz) hinaus und dann in einem Bogen auf den Weg `q` ein statt um eine Ecke.
	std::vector<Point> swing(const Point &e, float ux, float uz, const std::vector<Point> &q) const {
		size_t k = 0; while (k + 1 < q.size() && gap2(q[k], e) < 40 * 40) k++; const Point t = q[k]; const float R = 14; float side = (t.x - e.x) * -uz + (t.z - e.z) * ux > 0 ? 1.0f : -1.0f, cx = e.x - uz * side * R, cz = e.z + ux * side * R; std::vector<Point> o; o.push_back(e);
		if (gap2({cx, cz, 0, 0}, t) > R * R * 1.1f) for (int i = 1; i < 24; i++) { double a = i * .28 * side; float c = (float)cs(a), s = (float)sn(a), hx = ux * c - uz * s, hz = uz * c + ux * s, x = cx + hz * side * R, z = cz - hx * side * R; if (((t.x - o.back().x) * -hz + (t.z - o.back().z) * hx) * side <= 0 && (t.x - x) * hx + (t.z - z) * hz > 0) break; if (wet(x, z) < 4) break; o.push_back({x, z, 0, 0}); }
		for (size_t i = k; i < q.size(); i++) o.push_back(q[i]); return o;
	}
	bool over(std::vector<Point> &p, const std::vector<float> &cost) const {
		int first = -1; bool there = false; for (size_t i = 0; i + 1 < p.size() && first < 0; i++) for (int k = 0; k < 8; k++) { float al, ac, bl, bc, t = k / 8.0f; at_bridge(mix(p[i].x, p[i + 1].x, t), mix(p[i].z, p[i + 1].z, t), al, ac); at_bridge(p[i + 1].x, p[i + 1].z, bl, bc); if (std::fabs(al) < 7 && std::fabs(ac) < 9) { first = (int)i; at_bridge(p[0].x, p[0].z, bl, bc); there = bl < 0; break; } }
		if (first < 0) return false;
		const Point &a = bridge[there ? 0 : 1], &b = bridge[there ? 1 : 0]; float ux = (b.x - a.x) / 24, uz = (b.z - a.z) / 24; std::vector<Point> in = route(p[0].x, p[0].z, a.x - ux * 13, a.z - uz * 13, cost), out = route(b.x + ux * 13, b.z + uz * 13, p.back().x, p.back().z, cost); if (in.size() < 2 || out.size() < 2) return false;
		if (version > 2) { std::reverse(in.begin(), in.end()); in = swing({a.x - ux * 11, a.z - uz * 11, 0, 0}, -ux, -uz, in); out = swing({b.x + ux * 11, b.z + uz * 11, 0, 0}, ux, uz, out); std::reverse(in.begin(), in.end()); p = in; for (float t : {-5.0f, 0.0f, 8.0f, 16.0f, 24.0f, 29.0f}) p.push_back({a.x + ux * t, a.z + uz * t, 0, 0}); p.insert(p.end(), out.begin(), out.end()); return true; }
		// Punkte dicht an der Einmündung weglassen, sonst schlägt der Bogen einen Haken.
		auto thin = [&](std::vector<Point> &q, bool end) { const Point m = end ? q.back() : q.front(); std::vector<Point> o; for (size_t i = 0; i < q.size(); i++) { float dx = q[i].x - m.x, dz = q[i].z - m.z; if (i == (end ? q.size() - 1 : 0) || i == (end ? 0 : q.size() - 1) || dx * dx + dz * dz > 14 * 14) o.push_back(q[i]); } q = o; }; thin(in, true); thin(out, false);
		p = in; for (float t : {-6.0f, 0.0f, 8.0f, 16.0f, 24.0f, 30.0f}) p.push_back({a.x + ux * t, a.z + uz * t, 0, 0}); p.insert(p.end(), out.begin(), out.end()); return true;
	}
	// Braucht kein Ziel die Brücke, führt sie zum nächsten Ort drüben oder zu einem ebenen Fleck am anderen Ufer.
	std::vector<Point> beyond(const std::vector<float> &cost) const {
		const Point &a = bridge[0], &b = bridge[1]; float ux = (b.x - a.x) / 24, uz = (b.z - a.z) / 24, sx = b.x + ux * 13, sz = b.z + uz * 13, best = 1e8f, gx_ = 0, gz_ = 0;
		for (auto &q : spots) { if (q.r <= 0 || q.kind == CRATER || q.kind == VILLAGE) continue; float al, ac, d = std::sqrt((q.x - sx) * (q.x - sx) + (q.z - sz) * (q.z - sz)); at_bridge(q.x, q.z, al, ac); if (al < 30 || d > 300 || d > best) continue; std::vector<Point> p = route(sx, sz, q.x, q.z, cost); bool dry_ = p.size() > 1; for (auto &e : p) dry_ &= wet(e.x, e.z) > 2; if (dry_) { best = d; gx_ = q.x; gz_ = q.z; } }
		if (best > 1e7f) for (int i = -3; i <= 3; i++) for (float d : {34.0f, 46.0f, 58.0f}) { double t = i * .35; float x = sx + (ux * (float)cs(t) - uz * (float)sn(t)) * d, z = sz + (uz * (float)cs(t) + ux * (float)sn(t)) * d, lo, hi; if (std::fabs(x) > H - 90 || std::fabs(z) > H - 90) continue; span(x, z, 9, lo, hi); float s = (hi - lo) + std::fabs(get(h, x, z) - get(h, sx, sz)) * .2f + std::abs(i) * .3f; if (lo < 1.5f || wet(x, z) < 14 || s > best) continue; best = s; gx_ = x; gz_ = z; }
		std::vector<Point> p; if (best > 1e7f) return p; p = route(spots[0].x, spots[0].z, a.x, a.z, cost); std::vector<Point> q = route(b.x, b.z, gx_, gz_, cost); if (p.size() < 2 || q.size() < 2) return {}; p.insert(p.end(), q.begin(), q.end()); return p;
	}
	// ------------------------------------------------------------------ Wegenetz ab Fassung 3
	std::vector<Point> net, knots; Map aside;   // alle Wegpunkte, alle Einmündungen, Abstand jeder Stelle zum nächsten Weg
	static float gap2(const Point &a, const Point &b) { return (a.x - b.x) * (a.x - b.x) + (a.z - b.z) * (a.z - b.z); }
	int closest(const Point &q, float clear, float *d) const {
		int at = -1; float best = 1e18f; for (size_t i = 0; i < net.size(); i++) { float e = gap2(net[i], q); if (e >= best) continue; bool ok = true; if (clear > 0) for (auto &k : knots) if (gap2(k, net[i]) < clear * clear) { ok = false; break; } if (ok) { best = e; at = (int)i; } } if (d) *d = std::sqrt(best); return at;
	}
	// Rundet Ecken zu Bögen. Die Brücke samt Auffahrt und beide Enden bleiben, wo sie sind, und kein Punkt rutscht ans Wasser.
	std::vector<Point> round(std::vector<Point> p, int times) const {
		int n = (int)p.size(); std::vector<char> fix(n, 0); for (int i = 0; i < n; i++) { fix[i] = i < 1 || i > n - 2; if (bridge.size() == 2) { float al, ac; at_bridge(p[i].x, p[i].z, al, ac); if (std::fabs(al) < 23 && std::fabs(ac) < 3) fix[i] = 1; } }
		for (int go = 0; go < times; go++) { std::vector<Point> o = p; for (int i = 1; i + 1 < n; i++) if (!fix[i]) { float x = p[i].x * .5f + (p[i - 1].x + p[i + 1].x) * .25f, z = p[i].z * .5f + (p[i - 1].z + p[i + 1].z) * .25f; if (wet(x, z) > std::min(5.0f, wet(p[i].x, p[i].z) - .01f)) { o[i].x = x; o[i].z = z; } } p = o; } return p;
	}
	// Macht aus groben Stützpunkten einen Weg, der sich windet. Vor der Brücke und an den Enden bleibt er gerade.
	std::vector<Point> meander(std::vector<Point> p) const {
		for (int go = 0; go < 2; go++) { std::vector<Point> o; o.push_back(p[0]); for (size_t i = 0; i + 1 < p.size(); i++) { const Point &a = p[i], &b = p[i + 1]; o.push_back({mix(a.x, b.x, .25f), mix(a.z, b.z, .25f), 0, 0}); o.push_back({mix(a.x, b.x, .75f), mix(a.z, b.z, .75f), 0, 0}); } o.push_back(p.back()); p = o; }
		p = round(spline(p), 70); int n = (int)p.size(); std::vector<Point> o = p; for (int i = 1; i + 1 < n; i++) {
			float x = p[i].x, z = p[i].z, k = st(0, 14, (float)std::min(i, n - 1 - i)); if (bridge.size() == 2) { float al, ac; at_bridge(x, z, al, ac); k *= st(22, 46, std::sqrt(al * al + ac * ac)); } int a = std::max(i - 3, 0), b = std::min(i + 3, n - 1); float tx = p[b].x - p[a].x, tz = p[b].z - p[a].z, l = std::sqrt(tx * tx + tz * tz) + 1e-4f, off = (val(x, z, .021f, 173) * 9 + val(x, z, .05f, 174) * 3) * k;
			for (int go = 0; go < 3; go++, off *= .4f) { float X_ = x - tz / l * off, Z_ = z + tx / l * off; if (wet(X_, Z_) > 6 && std::fabs(get(h, X_, Z_) - get(h, x, z)) < 1.3f + std::fabs(off) * .12f) { o[i].x = X_; o[i].z = Z_; break; } } }
		return round(spline(o), 6);
	}
	// Schneidet einen Weg dort ab, wo er auf das Netz trifft, und führt ihn quer in eine freie Stelle. So trifft nie mehr als ein Weg auf denselben Punkt.
	void join(std::vector<Point> &p) {
		if (net.empty()) return; int c = -1; for (size_t i = 0; i < p.size() && c < 0; i++) { float d; closest(p[i], 0, &d); if (d < 10) c = (int)i; } if (c < 0) return; if (c < 4) { p.clear(); return; }
		int s = std::max(c - 11, 1); float d; int t = closest(p[std::min(s + 5, c)], 24, &d); if (t < 0 || d > 60) t = closest(p[c], 0, &d); Point b = net[t]; const Point a = p[s]; for (auto &w : paths) if (gap2(w[0], b) < 16 * 16) { b = w[0]; break; }   // kein Stummel gleich neben einem Wegende
		float ax = a.x - p[s - 1].x, az = a.z - p[s - 1].z, al = std::sqrt(ax * ax + az * az) + 1e-4f, L = std::sqrt(gap2(a, b)), bx = (b.x - a.x) / (L + 1e-4f), bz = (b.z - a.z) / (L + 1e-4f); ax *= L / al; az *= L / al; bx *= L; bz *= L; p.resize(s); int n = std::max((int)(L / 2), 1);
		for (int i = 0; i <= n; i++) { float u = (float)i / n, u2 = u * u, u3 = u2 * u, h0 = 2 * u3 - 3 * u2 + 1, h1 = u3 - 2 * u2 + u, h2 = 3 * u2 - 2 * u3, h3 = u3 - u2; p.push_back({a.x * h0 + ax * h1 + b.x * h2 + bx * h3, a.z * h0 + az * h1 + b.z * h2 + bz * h3, 0, 0}); } knots.push_back(b);
	}
	void lay(const std::vector<Point> &p, float wide, std::vector<float> &cost) {
		Map D; std::vector<i32> ix; int n = (int)p.size(); if (n < 6) return; std::vector<float> y(n), s(n); for (int i = 0; i < n; i++) y[i] = get(h, p[i].x, p[i].z); if (bridge.size() == 2) deck(p, y); for (int i = 0; i < n; i++) { float a = 0, w = 0; for (int o = -12; o <= 12; o++) { int m = std::min(std::max(i + o, 0), n - 1); float g_ = ex(-o * o / 72.0); a += y[m] * g_; w += g_; } s[i] = a / w; }
		near(p, 13, D, ix); par(N, [&](int a, int b) { for (int j = a; j < b; j++) for (int i = 0; i < N; i++) { size_t m = (size_t)j * N + i; if (D[m] > 1e8f) continue; aside[m] = std::min(aside[m], D[m]); float x = X(i), z = X(j), wt = wet(x, z), dryk = st(.5f, 3, wt), k = st(wide + 2.4f, wide - .8f, D[m]) * dryk * .85f; h[m] = mix(h[m], std::max(s[ix[m]], .8f), k); road[m] = std::max(road[m], st(wide + .5f, wide - 1.3f, D[m] + val(x, z, .12f, 143) * .6f) * dryk); } });
		for (auto &q : p) { int c = gc(q.x, q.z); if (cost[c] > 0 && cost[c] < 100) cost[c] = .4f; net.push_back(q); } paths.push_back(p);
	}
	void network(std::vector<float> &cost) {
		net.clear(); knots.clear(); aside.assign((size_t)N * N, 1e9f); const Place &v = spots[0]; Rng r(seed * 11 + salt + 55); auto away = [&](const Point &q) { return std::sqrt((q.x - v.x) * (q.x - v.x) + (q.z - v.z) * (q.z - v.z)); };
		// Launen des Bodens: Um zähe Stellen führt ein Weg herum, deshalb läuft er nicht schnurgerade.
		for (int j = 0; j < M; j++) for (int i = 0; i < M; i++) { size_t k = (size_t)j * M + i; if (cost[k] <= 0 || cost[k] >= 100) continue; float x = GX(i), z = GX(j); cost[k] *= 1 + 1.7f * st(-.1f, .4f, val(x, z, .017f, 171)) + .7f * st(0, .5f, val(x, z, .043f, 172)); for (auto &q : spots) if (q.r > 0 && (q.kind == FIELDS || q.kind == TEMPLE || q.kind == QUARRY || q.kind == NEST)) { float dx = x - q.x, dz = z - q.z; if (dx * dx + dz * dz < q.r * q.r * .8f) cost[k] *= 3; } }
		// Direkt vor der Brücke mündet nichts ein.
		if (bridge.size() == 2) for (int k = 0; k < 2; k++) { const Point &a = bridge[k], &b = bridge[1 - k]; knots.push_back({a.x + (a.x - b.x) * .5f, a.z + (a.z - b.z) * .5f, 0, 0}); }
		std::vector<Place> goals; for (auto &q : spots) if (q.r > 0 && q.kind != VILLAGE && q.kind != CRATER) goals.push_back(q); std::stable_sort(goals.begin(), goals.end(), [&](const Place &a, const Place &b) { return away({a.x, a.z, 0, 0}) < away({b.x, b.z, 0, 0}); });
		bool crossed = false; int gates = 0; auto tie = [&](std::vector<Point> p, float wide) {
			p = meander(p); join(p); if (p.size() < 6) return false; bool in = false; for (auto &q : p) in |= away(q) < 80; lay(p, wide, cost);
			// Drei Straßen dürfen ins Dorf, alle weiteren münden draußen ein.
			if (in && ++gates == 3) for (int j = 0; j < M; j++) for (int i = 0; i < M; i++) { size_t k = (size_t)j * M + i; if (cost[k] > .5f && cost[k] < 100 && away({GX(i), GX(j), 0, 0}) < 104) cost[k] *= 5; }
			return true; };
		for (auto &g_ : goals) {
			std::vector<Point> p = route(g_.x, g_.z, v.x, v.z, cost); if (p.size() < 2) continue; if (bridge.size() == 2) crossed |= over(p, cost);
			// Vor Tempel, Nest, Steinbruch und Feldern endet der Weg, statt unter ihnen hindurchzulaufen.
			float stop = g_.kind == TEMPLE ? 14 : g_.kind == FIELDS ? g_.r * .8f : g_.kind == QUARRY || g_.kind == NEST ? g_.r * .6f : 0; if (stop > 0) { std::vector<Point> q = spline(p); size_t i = 0; while (i + 8 < q.size() && gap2(q[i], {g_.x, g_.z, 0, 0}) < stop * stop) i++; std::vector<Point> o; for (size_t k = i; k < q.size(); k += 3) o.push_back(q[k]); if (gap2(o.back(), q.back()) > 1) o.push_back(q.back()); p = o; }
			tie(p, 2.4f);
		}
		if (bridge.size() == 2 && !crossed) { std::vector<Point> p = beyond(cost); if (p.size() > 1) { over(p, cost); std::reverse(p.begin(), p.end()); tie(p, 2.4f); } }
		// Der Bergpfad steigt geradewegs zu einem Aussichtspunkt hinauf. Wo es steil wird, legt das Spiel Treppen an.
		{ Point from = {0, 0, 0, 0}, to = from; float best = -1e9f; for (int go = 0; go < 700; go++) { const Point a = net[r.n((int)net.size())]; double t = r.f() * 2 * PI; float d = r.in(45, 120), x = a.x + (float)cs(t) * d, z = a.z + (float)sn(t) * d; if (away(a) < 100 || std::fabs(x) > H - 100 || std::fabs(z) > H - 100) continue; float up = get(h, x, z) - get(h, a.x, a.z); if (up < 11 || up > 46 || wet(x, z) < 9 || !clear_of(x, z, 10)) continue; bool ok = true; for (auto &k : knots) ok &= gap2(k, a) > 34 * 34; for (auto &q : bridge) ok &= gap2(q, a) > 50 * 50; for (auto &q : spots) if (q.r > 0) ok &= gap2(a, {q.x, q.z, 0, 0}) > (q.r + 12) * (q.r + 12); if (!ok) continue; float lo, hi, near_; span(x, z, 6, lo, hi); closest({x, z, 0, 0}, 0, &near_); if (near_ < 34) continue; float s = std::min(up, 30.0f) - (hi - lo) * 1.6f - std::fabs(up / d - .38f) * 40; if (s > best) { best = s; from = a; to = {x, z, 0, 0}; } }
			if (best > -1e8f) { std::vector<Point> p = route(to.x, to.z, from.x, from.z, cost, 9); bool dry_ = p.size() > 1; for (auto &q : p) dry_ &= wet(q.x, q.z) > 4; if (dry_) tie(p, 1.9f); } }
		// Nebenwege: zweigen unterwegs ab, führen zu einer Kuppe oder ans Wasser und verbinden manchmal zwei Straßen.
		int want = 4 + r.n(4), links = 2; for (int go = 0; go < 90 && want > 0; go++) {
			const Point a = net[r.n((int)net.size())]; if (away(a) < 130) continue; bool ok = true; for (auto &k : knots) ok &= gap2(k, a) > 40 * 40; for (auto &q : bridge) ok &= gap2(q, a) > 50 * 50; for (auto &q : spots) if (q.r > 0) ok &= gap2(a, {q.x, q.z, 0, 0}) > (q.r + 12) * (q.r + 12); if (!ok) continue;
			Point to = {0, 0, 0, 0}; float best = -1e9f; for (int i = 0; i < 14; i++) { double t = r.f() * 2 * PI; float d = r.in(50, 125), x = a.x + (float)cs(t) * d, z = a.z + (float)sn(t) * d; if (std::fabs(x) > H - 100 || std::fabs(z) > H - 100 || wet(x, z) < 9 || !clear_of(x, z, 8)) continue; float y = get(h, x, z), lo, hi; span(x, z, 6, lo, hi); if (lo < 1.6f || hi - lo > 5) continue; float near_; closest({x, z, 0, 0}, 0, &near_); if (near_ < 38) continue; float s = cl((y - get(h, a.x, a.z)) * .5f, -4, 12) + (inland[cell(x, z)] < 45 ? 6 : 0) + near_ * .06f; if (s > best) { best = s; to = {x, z, 0, 0}; } }
			if (best < -1e8f) continue; std::vector<Point> p = route(to.x, to.z, a.x, a.z, cost); if (p.size() < 2) continue; bool dry_ = true; for (auto &q : p) dry_ &= wet(q.x, q.z) > 4; if (!dry_ || !tie(p, 1.9f)) continue; want--;
			if (links > 0 && r.f() < .6f) { const Point e = {to.x, to.z, 0, 0}; int at = -1; float low_ = 1e9f; for (size_t i = 0; i < net.size(); i += 6) { float d = std::sqrt(gap2(net[i], e)), back = std::sqrt(gap2(net[i], a)); if (d < 60 || d > 190 || back < 90 || away(net[i]) < 120 || d > low_) continue; bool free_ = true; for (auto &k : knots) free_ &= gap2(k, net[i]) > 30 * 30; if (free_) { low_ = d; at = (int)i; } } if (at >= 0) { const Point b = net[at]; std::vector<Point> q = route(e.x, e.z, b.x, b.z, cost); dry_ = q.size() > 1; for (auto &o : q) dry_ &= wet(o.x, o.z) > 4; if (dry_) { q = meander(q); size_t skip = 0; while (skip + 8 < q.size() && gap2(q[skip], e) < 12 * 12) skip++; std::vector<Point> tail(q.begin() + skip, q.end()); size_t had = tail.size(); join(tail); if (tail.size() >= 6 && had) { tail.insert(tail.begin(), q.begin(), q.begin() + skip); lay(tail, 1.9f, cost); links--; } } } }
		}
	}
	void ways() {
		paths.clear(); road.assign((size_t)N * N, 0); bridges(); coarse(); std::vector<float> cost((size_t)M * M, 1); for (int j = 0; j < M; j++) for (int i = 0; i < M; i++) { size_t k = (size_t)j * M + i; float x = GX(i), z = GX(j), w = wet(x, z); cost[k] = low[k] < .5f ? 0.0f : w < 3 ? (version > 1 ? 400.0f : 45.0f) : w < 9 ? 3.0f : 1.0f; }
		if (bridge.size() == 2) for (int i = 0; i <= 20; i++) { float t = (i / 20.0f) * 1.3f - .15f; int c = gc(mix(bridge[0].x, bridge[1].x, t), mix(bridge[0].z, bridge[1].z, t)); for (int o : {0, 1, M}) if (cost[c + o] > 1) cost[c + o] = 1; }
		if (version > 2) { network(cost); shore(); return; }
		const Place *v = &spots[0]; std::vector<std::pair<const Place *, const Place *>> legs; auto leg = [&](int a, int b) { const Place *p = spot(a), *q = spot(b); if (p && q && q->r > 0) legs.push_back({p, q}); }; leg(VILLAGE, FIELDS); leg(FIELDS, HARBOUR); leg(VILLAGE, TEMPLE); leg(VILLAGE, QUARRY); leg(VILLAGE, CLEARING); leg(VILLAGE, NEST); leg(VILLAGE, RUIN); leg(VILLAGE, HAMLET); leg(VILLAGE, OUTPOST); leg(VILLAGE, HIDEOUT); (void)v; Map D; std::vector<i32> ix;
		bool heads = version > 1 && bridge.size() == 2, crossed = false; Place far_ = {-1, 0, 0, 0}; if (heads) legs.push_back({&spots[0], &far_});
		for (auto &e : legs) {
			std::vector<Point> p; if (e.second == &far_) { if (crossed) continue; p = beyond(cost); } else p = route(e.first->x, e.first->z, e.second->x, e.second->z, cost); if (p.size() < 2) continue;
			if (heads) crossed |= over(p, cost);
			p = spline(p);
			for (size_t i = 1; i + 1 < p.size(); i++) { float x = p[i].x, z = p[i].z, k = 4; if (heads) { float al, ac; at_bridge(x, z, al, ac); k *= st(22, 40, std::sqrt(al * al + ac * ac)); } p[i].x += val(x, z, .03f, 161) * k; p[i].z += val(x, z, .03f, 162) * k; }
			if (bridge.size() == 2 && !heads) { float mx = (bridge[0].x + bridge[1].x) / 2, mz = (bridge[0].z + bridge[1].z) / 2, ux = (bridge[1].x - bridge[0].x) / 24, uz = (bridge[1].z - bridge[0].z) / 24; for (auto &q : p) { float dx = q.x - mx, dz = q.z - mz, l = std::sqrt(dx * dx + dz * dz), al = dx * ux + dz * uz, k = st(26, 13, l); q.x = mix(q.x, mx + ux * al, k); q.z = mix(q.z, mz + uz * al, k); } }
			int n = (int)p.size(); std::vector<float> y(n), s(n); for (int i = 0; i < n; i++) y[i] = get(h, p[i].x, p[i].z); if (heads) deck(p, y); for (int i = 0; i < n; i++) { float a = 0, w = 0; for (int o = -14; o <= 14; o++) { int m = std::min(std::max(i + o, 0), n - 1); float g_ = ex(-o * o / 98.0); a += y[m] * g_; w += g_; } s[i] = a / w; }
			near(p, 13, D, ix); par(N, [&](int a, int b) { for (int j = a; j < b; j++) for (int i = 0; i < N; i++) { size_t m = (size_t)j * N + i; if (D[m] > 1e8f) continue; float x = X(i), z = X(j), wt = wet(x, z), dryk = st(.5f, 3, wt), k = st(5.2f, 1.6f, D[m]) * dryk * .8f; h[m] = mix(h[m], std::max(s[ix[m]], .8f), k); road[m] = std::max(road[m], st(3.2f, 1.1f, D[m] + val(x, z, .12f, 143) * .8f) * dryk); } });
			for (auto &q : p) { int c = gc(q.x, q.z); if (cost[c] == 1) cost[c] = .55f; } paths.push_back(p);
		}
		shore();
	}
	// Kartenrand immer im Meer
	void shore() {
		par(N, [&](int a, int b) { for (int j = a; j < b; j++) for (int i = 0; i < N; i++) { size_t m = (size_t)j * N + i; float x = X(i), z = X(j), e = std::max(std::fabs(x), std::fabs(z)) + fbm(x, z, .012f, 3, 191) * 14, y = h[m]; if (inland[m] < -190) y = std::min(y, -30.0f); float t = st(H - 78, H - 33, e); y = y * (1 - t) - 32 * t; h[m] = std::floor(y * 1024 + .5f) / 1024; } });
	}

	// ------------------------------------------------------------------ Boden und Pflanzen
	void soil() {
		int c = (int)set[CLIMATE]; float wood = (set[FOREST] - .5f) * 1.5f + (c == DRY ? -.22f : c == COOL ? .08f : 0), arid = c == DRY ? .5f : c == WARM ? .18f : c == COOL ? -.12f : 0; snow = c == COOL ? 74 : c == WARM ? 150 : c == DRY ? 140 : 122; Map *all[] = {&forest, &sand, &ash, &grass, &dry}; for (Map *m : all) m->assign((size_t)N * N, 0); size_t T = (size_t)N * N; std::vector<float> P[KINDS]; for (auto &p : P) p.assign(T, 0); const Place &v = spots[0], &tp = *spot(TEMPLE); float tree = c == COOL ? 70 : 112;
		par(N, [&](int a, int b) { for (int j = a; j < b; j++) for (int i = 0; i < N; i++) {
			size_t m = (size_t)j * N + i; float x = X(i), z = X(j), y = h[m]; int il = std::max(i - 1, 0), ir = std::min(i + 1, N - 1), ju = std::max(j - 1, 0), jd = std::min(j + 1, N - 1); float gx_ = (h[(size_t)j * N + ir] - h[(size_t)j * N + il]) / ((ir - il) * CELL), gz_ = (h[(size_t)jd * N + i] - h[(size_t)ju * N + i]) / ((jd - ju) * CELL), slope = 1 - 1 / std::sqrt(1 + gx_ * gx_ + gz_ * gz_), w = wet(x, z), moist = ex(-cl(w, 0, 400) / 55), n1 = fbm(x, z, .008f, 4, 151), n2 = fbm(x, z, .02f, 3, 161), clr = road[m], sr = rd[m] < 1e8f ? rd[m] / river[ri[m]].w : 99;
			for (auto &q : spots) if (q.r > 0 && q.kind != CRATER) { float dx = x - q.x, dz = z - q.z, l = std::sqrt(dx * dx + dz * dz); if (l < q.r * 1.6f) clr = std::max(clr, st(q.r * 1.32f, q.r * .86f, l + n2 * 8)); } if (w < 0) sr = std::min(sr, .9f);
			float lee = st(-.18f, .32f, n1 + wood + .16f + .2f * moist - .34f * hill(x, z, v.x, v.z, 170, 170)), f = lee * st(1.5f, 4, y) * st(tree, tree - 20, y) * st(.30f, .20f, slope) * (1 - clr) * st(1.25f, 1.8f, sr), sd = st(3.0f + (c == DRY ? 3 : c == WARM ? 1.2f : 0), 1.2f, y + n2 * .9f) * st(.20f, .10f, slope), as = 0, vl = 1e9f; if (volcano.r > 0) { float dx = x - volcano.x, dz = z - volcano.z; vl = std::sqrt(dx * dx + dz * dz); as = st(volcano.r * .94f, volcano.r * .56f, vl + n2 * 18); }
			float gr = cl(1 - f * .55f) * st(1.2f, 2.6f, y + n2 * .4f) * st(.30f, .19f, slope) * st(snow - 14, snow - 36, y) * (1 - road[m]) * st(1.1f, 1.6f, sr) * (1 - as * .92f), dr = cl(st(.1f, .8f, n2 * .6f + fbm(x, z, .004f, 2, 171) + arid) * (.5f + std::max(arid, 0.0f)) + as * .5f - moist * .4f);
			forest[m] = f; sand[m] = sd; ash[m] = as; grass[m] = gr; dry[m] = dr; if (y < -2.5f) continue;
			float dl = st(-.1f, .5f, val(x, z, .006f, 181) + arid), hi = st(44, 70, y + n2 * 10 + (c == COOL ? 34 : c == WARM ? -30 : 0)), lw = 1 - hi, op = gr * (1 - f), sp = st(.12f, .3f, slope) * (y > 1) * (sr > 1.5f) * (1 - clr), cool = c == COOL ? 1.0f : 0.0f, warm = c == WARM || c == DRY ? 1.0f : 0.0f;
			P[ROCK_L][m] = sp * (y > 6) + .02f * (y > -2) * (y < 4) * (sr > 2) * (1 - clr); P[ROCK_M][m] = sp + .08f * f + .05f * (y > -1.5f) * (y < 3) * (1 - clr); P[LOG][m] = f; P[STUMP][m] = f + clr * .03f * (y > 3); P[PINE][m] = f * (hi + lw * (.10f + .45f * cool)) * (y < 98); P[SNOWPINE][m] = st(snow - 38, snow - 22, y) * st(.34f, .2f, slope) * (y < snow + 28) * (1 - clr);
			P[OAK][m] = f * lw * (1 - dl * .7f) * (1 - .5f * cool) + op * .012f; P[BIRCH][m] = f * lw * (.25f + dl) * .8f * (1 - .6f * warm) + op * .008f; P[GOLD][m] = f * lw * st(.45f, .8f, dr) + f * lw * .03f; { float dx = x - tp.x, dz = z - tp.z; P[BLOSSOM][m] = op * st(30, 5, std::fabs(std::sqrt(dx * dx + dz * dz) - 34)) + op * .004f; } P[DEAD][m] = as * (vl > 60) * st(.34f, .2f, slope) + (c == DRY ? op * .01f : 0); P[PALM][m] = c == COOL ? 0 : (st(1, 1.8f, y) * st(3.4f + 6 * warm, 2.4f, y) * (slope < .1f) * (sr > 1.4f) * (1 - clr) + warm * f * lw * .02f);
			P[BUSH][m] = f * .8f + op * .06f; P[BERRY][m] = f * st(.3f, 0, f - .7f) * .5f + op * .03f; P[FERN][m] = f * (.4f + moist) * (1 - .6f * warm); P[HERB][m] = op * (.2f + moist); P[FLAX][m] = op * moist + op * .01f; P[REED][m] = sr < 98 ? st(2.0f, 1.3f, sr) * st(.82f, 1, sr) * (std::fabs(river.empty() ? 99 : river[ri[m]].y - y) < 1.4f) * (y > .2f) : 0; P[MUSHROOM][m] = f * moist + f * .1f; P[ROCK_S][m] = f * .3f + sp + op * .1f + .3f * (sr > 1.1f) * (sr < 1.8f); } });
		size_t land = 0; for (float y : h) land += y > 0; float area = (float)land / (1025 * 1025 * .47f), many = area * (.35f + 1.3f * set[FOREST]), rich = area * (.5f + set[RICH]); Rng r(seed * 3 + salt + 33); struct Put { int k; float n, gap, a, b; }; float cl_ = c == COOL ? 1.6f : c == WARM ? .5f : 1;
		const Put list[] = {{ROCK_L, 210 * rich, 15, .6f, 1.5f}, {ROCK_M, 700 * rich, 6, .6f, 1.4f}, {LOG, 110 * many, 7, .7f, 1.2f}, {STUMP, 150 * many, 6, .7f, 1.2f}, {PINE, 2300 * many * cl_, 3.4f, .75f, 1.45f}, {SNOWPINE, 420 * area, 4, .7f, 1.2f}, {OAK, 2500 * many * (c == COOL ? .5f : 1), 4.6f, .7f, 1.35f}, {BIRCH, 1500 * many, 3.6f, .75f, 1.25f}, {GOLD, 260 * many * (c == DRY ? 3.0f : 1), 4.6f, .7f, 1.2f}, {BLOSSOM, 60 * area, 6, .7f, 1.1f}, {DEAD, (volcano.r > 0 ? 160.0f : 0.0f) + (c == DRY ? 120 : 0), 7, .7f, 1.2f}, {PALM, 90 * area * (c == WARM ? 3.5f : c == DRY ? 2.0f : c == COOL ? 0 : 1), 6, .8f, 1.25f},
			{BUSH, 2300 * many, 2.2f, .7f, 1.5f}, {BERRY, 420 * rich, 3, .8f, 1.2f}, {FERN, 5200 * many, .9f, .7f, 1.7f}, {HERB, 2600 * area, .8f, .7f, 1.4f}, {FLAX, 700 * rich, .8f, .8f, 1.3f}, {REED, 1500 * area, .7f, .8f, 1.5f}, {MUSHROOM, 420 * many, 1.5f, .8f, 1.6f}, {ROCK_S, 1700 * rich, 1.8f, .5f, 1.6f}};
		struct Plant { float x, z, s, yaw; int k; }; std::vector<Plant> all_; int G = (int)(2 * H / 4) + 2; std::vector<i32> head((size_t)G * G, -1), next; std::vector<Ring> used; std::vector<double> sum(T);
		for (const Put &p : list) { double s = 0; const std::vector<float> &q = P[p.k]; for (size_t m = 0; m < T; m++) { s += q[m] > 0 ? q[m] : 0; sum[m] = s; } int n = (int)p.n; if (s <= 0 || n <= 0) continue; float gap = std::max(p.gap, .6f); int done = 0; const float off = version < 3 ? 0 : p.k == ROCK_L ? 6.5f : p.k == ROCK_M || p.k <= PALM ? 4 : p.k == BUSH || p.k == BERRY || p.k == LOG || p.k == STUMP ? 3.4f : 2.5f;   // so weit bleibt der Weg frei
			for (int t = 0; t < n * 3 && done < n; t++) { double u = ((double)r.u() + r.u() / 4294967296.0) / 4294967296.0 * s; size_t m = std::upper_bound(sum.begin(), sum.end(), u) - sum.begin(); if (m >= T) m = T - 1; if (off > 0 && aside[m] < off) continue; float x = X((int)(m % N)) + r.in(-.7f, .7f), z = X((int)(m / N)) + r.in(-.7f, .7f), big = r.in(p.a, p.b), yaw = r.in(0, 6.283f); int kx = (int)((x + H) / 4), kz = (int)((z + H) / 4), e = (int)(gap / 4) + 1; bool ok = true;
				for (int J = std::max(kz - e, 0); J <= std::min(kz + e, G - 1) && ok; J++) for (int I = std::max(kx - e, 0); I <= std::min(kx + e, G - 1) && ok; I++) for (int o = head[(size_t)J * G + I]; o >= 0; o = next[o]) { float dx = x - used[o].x, dz = z - used[o].z, g_ = std::max(gap, used[o].r); if (dx * dx + dz * dz < g_ * g_) { ok = false; break; } }
				if (!ok) continue; next.push_back(head[(size_t)kz * G + kx]); head[(size_t)kz * G + kx] = (i32)used.size(); used.push_back({x, z, p.gap * .6f}); all_.push_back({x, z, big, yaw, p.k}); done++; } }
		std::stable_sort(all_.begin(), all_.end(), [](const Plant &a, const Plant &b) { int az = (int)std::floor(a.z / 48), bz = (int)std::floor(b.z / 48); if (az != bz) return az < bz; int ax = (int)std::floor(a.x / 48), bx = (int)std::floor(b.x / 48); return ax != bx ? ax < bx : a.k < b.k; }); plants.clear(); for (auto &p : all_) { plants.push_back((float)p.k); plants.push_back(p.x); plants.push_back(p.z); plants.push_back(p.s); plants.push_back(p.yaw); }
	}

	// ------------------------------------------------------------------ Prüfung
	// Bericht: Versuche, gültig, Holz, Stein, Nahrung am Start, erreichbare Dörfer, gewünschte Dörfer, Landfläche in ha, höchster Punkt, Fluss, Brücke
	bool check() {
		const Place &v = spots[0]; int wood = 0, stone = 0, food = 0; for (size_t i = 0; i < plants.size(); i += 5) { float dx = plants[i + 1] - v.x, dz = plants[i + 2] - v.z, d = dx * dx + dz * dz; int k = (int)plants[i]; if (d < 175 * 175) { wood += k <= GOLD; food += k == BUSH || k == BERRY || k == MUSHROOM; } if (d < 240 * 240) stone += k >= ROCK_M; }
		flood(v.x, v.z); int want = std::min(std::max((int)set[TOWNS], 1), 6), got = 1; for (auto &q : spots) if ((q.kind == CLEARING || q.kind == RUIN || q.kind >= HAMLET) && q.r >= 38 && reach[gc(q.x, q.z)]) got++; got = std::min(got, want); size_t land = 0; float top = 0; for (float y : h) { land += y > 0; top = std::max(top, y); }
		float lo, hi; span(v.x, v.z, 60, lo, hi); bool ok = wood >= 40 && stone >= 6 && food >= 8 && got == want && hi - lo < 16 && lo > 1; report = {(float)tries, ok ? 1.0f : 0.0f, (float)wood, (float)stone, (float)food, (float)got, (float)want, land * CELL * CELL / 10000, top, river.empty() ? 0.0f : river.size() * 2.0f, bridge.empty() ? 0.0f : 1.0f}; return ok;
	}
	int build() {
		N = std::min(std::max(((int)set[POINTS] - 1) / 64 * 64 + 1, 513), 1537); H = (N - 1) * CELL / 2; std::vector<float> none; for (tries = 1; tries <= 8; tries++) { salt = (u32)(tries - 1) * 7919u + (u32)(seed >> 32) * 31u + (u32)seed * 2654435761u; form(); erode(); flow(); if (!settle()) continue; ways(); soil(); if (check()) return tries; } return 0;
	}
	void picture(std::vector<u8> &o, int S) const {
		o.assign((size_t)S * S * 3, 0); for (int j = 0; j < S; j++) for (int i = 0; i < S; i++) { float x = (i + .5f) / S * 2 * H - H, z = (j + .5f) / S * 2 * H - H, e = std::max(H / S, 2.0f); size_t m = cell(x, z); float y = get(h, x, z), gx_ = (get(h, x + e, z) - get(h, x - e, z)) / (2 * e), gz_ = (get(h, x, z + e) - get(h, x, z - e)) / (2 * e), sl = 1 - 1 / std::sqrt(1 + gx_ * gx_ + gz_ * gz_), c[3] = {.40f, .56f, .24f}; auto on = [&](float a, float r_, float g_, float b_) { a = cl(a); c[0] = mix(c[0], r_, a); c[1] = mix(c[1], g_, a); c[2] = mix(c[2], b_, a); };
			on(dry[m] * .5f, .66f, .60f, .30f); on(forest[m], .18f, .36f, .15f); on(sand[m], .84f, .77f, .56f); on(ash[m] * .8f, .23f, .19f, .19f); on(st(.2f, .32f, sl), .50f, .47f, .44f); on(st(snow - 10, snow + 6, y), .95f, .96f, 1); on(road[m], .60f, .45f, .29f); float lit = cl(.68f + (gx_ * .7f + gz_ * .5f) * .9f, .3f, 1.35f); if (y < 0 || wet(x, z) < 0) { float d = y < 0 ? cl(1 + y / 40, .4f, 1) : 1; c[0] = .16f * d; c[1] = .44f * d; c[2] = .58f * d; lit = 1; } for (int k = 0; k < 3; k++) o[((size_t)j * S + i) * 3 + k] = (u8)(std::sqrt(cl(c[k] * lit)) * cl(c[k] * lit * .15f + .95f) * 255 * .98f); }
	}
};
#define P (*(World *)self)
#define FN [](void *self, const void *const *a, void *r)
using namespace gd;
const Method METHODS[] = {
	{"version", INT, 0, {}, FN { RET_I(GEN_VERSION); }},
	// Startwert, Einstellungen in der Reihenfolge von Set; liefert die Zahl der Versuche, 0 = keine brauchbare Welt
	// Eine ältere Fassung baut die Welt genau so, wie sie damals entstand.
	{"set_version", NIL, 1, {INT}, FN { P.version = std::min(std::max(ARG_I(0), 1), GEN_VERSION); }},
	{"build", INT, 2, {INT, PFA}, FN { P.seed = (u64)ARG_L(0); i64 n = std::min<i64>(size(a[1], PFA), SETTINGS); const float *f = n ? floats((void *)a[1]) : nullptr; for (i64 i = 0; i < n; i++) P.set[i] = f[i]; RET_I(P.build()); }},
	{"points", INT, 0, {}, FN { RET_I(P.N); }},
	{"snow", FLT, 0, {}, FN { RET_F(P.snow); }},
	{"heights", PFA, 0, {}, FN { put_floats(r, P.h); }},
	{"splat", PBA, 0, {}, FN { World &w = P; size_t T = w.forest.size(); resize(r, (i64)T * 4, PBA); if (!T) return; u8 *o = bytes(r); auto q = [](float v) { return (u8)(cl(v) * 255 + .5f); }; for (size_t i = 0; i < T; i++) { o[i * 4] = q(w.forest[i]); o[i * 4 + 1] = q(w.road[i]); o[i * 4 + 2] = q(w.sand[i]); o[i * 4 + 3] = q(w.ash[i]); } }},
	{"cover", PBA, 0, {}, FN { World &w = P; size_t T = w.grass.size(); resize(r, (i64)T * 4, PBA); if (!T) return; u8 *o = bytes(r); auto q = [](float v) { return (u8)(cl(v) * 255 + .5f); }; for (size_t i = 0; i < T; i++) { o[i * 4] = q(w.grass[i]); o[i * 4 + 1] = q(w.dry[i]); o[i * 4 + 2] = 0; o[i * 4 + 3] = 0; } }},
	{"plants", PFA, 0, {}, FN { put_floats(r, P.plants); }},
	{"river", PFA, 0, {}, FN { std::vector<float> o; for (auto &q : P.river) { o.push_back(q.x); o.push_back(q.z); o.push_back(q.y); o.push_back(q.w); } put_floats(r, o); }},
	{"lake", PFA, 0, {}, FN { std::vector<float> o; if (P.has_lake) o.assign(P.lake, P.lake + 5); put_floats(r, o); }},
	// Je Ort: Art, x, Höhe, z, Halbmesser
	{"places", PFA, 0, {}, FN { std::vector<float> o; for (auto &q : P.spots) { o.push_back((float)q.kind); o.push_back(q.x); o.push_back(P.get(P.h, q.x, q.z)); o.push_back(q.z); o.push_back(q.r); } put_floats(r, o); }},
	{"bridge", PFA, 0, {}, FN { std::vector<float> o; for (auto &q : P.bridge) { o.push_back(q.x); o.push_back(q.z); } put_floats(r, o); }},
	{"path_count", INT, 0, {}, FN { RET_I(P.paths.size()); }},
	{"path", PFA, 1, {INT}, FN { std::vector<float> o; int k = ARG_I(0); if (k >= 0 && k < (int)P.paths.size()) for (auto &q : P.paths[k]) { o.push_back(q.x); o.push_back(q.z); } put_floats(r, o); }},
	{"report", PFA, 0, {}, FN { put_floats(r, P.report); }},
	{"picture", PBA, 1, {INT}, FN { std::vector<u8> o; int s = std::min(std::max(ARG_I(0), 16), 1024); if (!P.h.empty() && !P.forest.empty()) P.picture(o, s); resize(r, (i64)o.size(), PBA); if (!o.empty()) memcpy(bytes(r), o.data(), o.size()); }},
};
}
extern const gd::ClassDef WORLDGEN_CLASS;
const gd::ClassDef WORLDGEN_CLASS = {"OmgWorldgen", []() -> void * { return new World(); }, [](void *p) { delete (World *)p; }, METHODS, (int)(sizeof METHODS / sizeof METHODS[0])};
