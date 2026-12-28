// OmgPopulation: datenorientierte Simulation der Bewohner.
//
// Jeder Bewohner hat Bedürfnisse, Wesenszüge, Beruf, Familie, Beziehungen, Erinnerungen und
// eine Meinung über seinen Gott. Entscheidungen fallen über bewertete Absichten (Utility);
// die letzten Bewertungen bleiben gespeichert, damit jede Handlung erklärbar ist.
// Nahe der Kamera läuft jeder Bewohner in jedem Schritt, in der Ferne nur jeden achten mit
// entsprechend größerem Zeitschritt. Dabei geht niemand verloren.
//
// Wege: je Ziel ein Richtungsfeld über ein grobes Raster, berechnet bei Bedarf und verworfen,
// sobald sich das Gelände oder die Bebauung ändert.
#include "gd.h"
#include <algorithm>
#include <cmath>
#include <cstddef>
#include <cstring>

namespace {
const int STATE_VERSION = 3;
enum Act { IDLE, SLEEP, EAT, WORK, PRAY, SOCIAL, FLEE, PLAY, BUILD, HAUL, WANDER, CHORE, FETCH, FIGHT, ACTS };
enum Job { NONE, FARMER, WOODCUTTER, MASON, BUILDER, PRIEST, CRAFTER, CHILD, SOLDIER, HUNTER, FISHER, JOBS };
enum Site { S_NONE, S_HOME, S_FIELD, S_FOREST, S_QUARRY, S_STORE, S_TEMPLE, S_SQUARE, S_WORKSHOP, S_REPAIR, S_WELL, S_CAMP, S_TARGET, S_BODY, S_LODGE, S_HUNT, S_SHORE, SITES };   // S_SHORE: Angelplatz am Wasser für eine Person, work = wie gut es beißt. S_BODY: nur Hindernis, S_HUNT: Jagdplatz im Wald, work = Ertrag der Fallen oder 0 auf der Pirsch
enum Gift { G_FOOD, G_WOOD, G_STONE, G_CRAFT, G_BUILD, G_PRAY, G_CHEER, G_HEAL, G_CALM, G_LEARN, G_SOCIAL, G_WARM, GIFTS };   // Zuschläge durch Bauwerke
enum Res { FOOD, WOOD, STONE, GOODS, RESOURCES };
const float BURN = .8f;                    // Holz je Kopf und Tag bei strengem Frost
enum Trait { COURAGE, KINDNESS, DILIGENCE, SOCIABLE, PIETY, CURIOSITY, TRAITS };
// Ereignisse nach außen: {Art, a, b, Zusatz}
enum Ev { E_BIRTH = 1, E_DEATH, E_WEDDING, E_FRIENDS, E_QUARREL, E_LEGEND, E_ADULT, E_STARVE, E_REPAIR, E_JOB, E_ASSAULT };
enum Cause { C_AGE = 1, C_HUNGER, C_WOUND };
// Zustände außerhalb des eigenen Willens
static constexpr float BLEND = .42f;   // Dauer eines Übergangs zwischen zwei Bewegungen in Sekunden
enum Mode { FREE, HELD, HIDDEN, LOST };   // LOST: verirrt, sitzt weinend da, bis Hilfe kommt

struct Memory { i16 kind, hops; i32 event; float valence, strength; };
struct Bond { i32 other; float affinity; };
struct Citizen {
	i32 id, partner, mother, father, home, site, talk; i16 first, family; u8 alive, female, job, act, mode, inside, carry_kind, settlement;
	float x, z, yaw, age, span, hunger, energy, social, health, mood, love, fear, belief, timer, carry, speed, look;
	float px, pz, pyaw; i32 stamp, every;   // Lage vor dem letzten Schritt, für weiche Zwischenbilder
	float trait[TRAITS]; Memory mem[6]; Bond bond[6]; float score[ACTS];
	// Darstellung: laufende und vorige Bewegung, Zeit seit dem Wechsel, Schrittphase; spot würfelt den Standplatz je Besuch neu.
	u32 spot; float since, phase, dphase, jam; u8 shown, before, moving, gesture;
	// Kurzes Innehalten bei einem Wunder, ohne die Tätigkeit zu verlieren. react: Restzeit samt Verzögerung, negativ = schon gestaunt;
	// in den letzten `show` Sekunden schaut die Figur nach `face` und zeigt `pose`. Neue Felder nur hier am Ende, siehe load().
	float react = 0, show = 0, face = 0; i32 pose = 0;
};
struct Place { i32 id; u8 type, used, settlement, pad = 0; i16 cap, count; float x, z, r, work, face; i32 field; };
struct Town { float stock[RESOURCES]; float want[JOBS]; float belief; i32 food_alarm, foreign, target; };   // foreign: gehört einem anderen Gott, target: Angriffsziel (Stätte) oder 0

// So sah eine Siedlung aus, als es erst `N` Berufe gab: neun vor den Jägern, zehn vor den Fischern.
template <int N> struct EarlierTown { float stock[RESOURCES]; float want[N]; float belief; i32 food_alarm, foreign, target;
	void put(Town &a) const { memset(&a, 0, sizeof a); memcpy(a.stock, stock, sizeof stock); memcpy(a.want, want, sizeof want); for (int j = N; j < JOBS; j++) a.want[j] = 1; a.belief = belief; a.food_alarm = food_alarm; a.foreign = foreign; a.target = target; } };
// Berufe, die eine Siedlung selbst verteilt
const int WORKERS[] = {FARMER, WOODCUTTER, MASON, BUILDER, PRIEST, CRAFTER, HUNTER, FISHER};

struct Rng { u64 s = 1; u32 u() { u64 o = s; s = o * 6364136223846793005ull + 1442695040888963407ull; u32 x = (u32)(((o >> 18) ^ o) >> 27), r = (u32)(o >> 59); return (x >> r) | (x << ((32 - r) & 31)); }
	float f() { return u() * (1.0f / 4294967296.0f); } float in(float a, float b) { return a + (b - a) * f(); } int n(int k) { return k > 0 ? (int)(((u64)u() * k) >> 32) : 0; } };
inline float cl(float v, float a = 0, float b = 1) { return v < a ? a : v > b ? b : v; }

struct Population {
	float alpha = 1;                        // Anteil des laufenden Simulationsschritts beim Zeichnen
	std::vector<Citizen> c; std::vector<Place> p; std::vector<Town> t; std::vector<i32> events; Rng rng; i32 next_id = 1, next_event = 1; i64 tick = 0;
	float gift[64][GIFTS] = {};             // setzt und sichert das Skript (Modul works)
	float births = 1, appetite = 1;         // Weltregeln: Kindersegen und Hunger
	float harvest = 1, cold = 0, fuel = 0;  // Jahreszeit, vor jedem Schritt vom Skript gesetzt: Ertrag der Felder, Kälte 0..1, Holzvorrat je Kopf fürs Heizen
	float hour = 8, day_len = 480; float fx = 0, fz = 0, fr = 220;
	// Gelände
	int hn = 0; float hs = 1, ho = 0; std::vector<float> h;
	// Wegraster
	int gn = 0; float gs = 6, go = 0; std::vector<u8> cost, block, road; std::vector<std::vector<u8>> fields; std::vector<i32> field_age; std::vector<i32> want; bool dirty = false; int computed = 0;
	std::vector<i32> cell_head, cell_next; std::vector<i32> slot;   // slot: id -> Index
	std::vector<i16> solid; bool solid_old = true; float strides[64] = {0, 1.275f, 2.779f, 0, 0, 0, 0, 0, 0, 0, 0, 1.192f};
	// Ab 16 stehen eigene Bewegungen je Beruf und Last. Solange es sie nicht gibt, springt die allgemeine ein.
	u8 alias[64] = {0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 4, 5, 5, 6, 3, 11, 11, 11, 4, 3, 2, 0, 0, 0, 0, 0, 4, 0, 4}; int seen = 0;

	// ------------------------------------------------------------------ Gelände und Wege
	float height(float x, float z) const {
		if (!hn) return 0; float u = cl((x - ho) / hs, 0, hn - 1.001f), v = cl((z - ho) / hs, 0, hn - 1.001f); int i = (int)u, j = (int)v; u -= i; v -= j; const float *q = &h[(size_t)j * hn + i];
		return (q[0] * (1 - u) + q[1] * u) * (1 - v) + (q[hn] * (1 - u) + q[hn + 1] * u) * v;
	}
	// Begehbare Flächen über dem Boden: gedrehtes Rechteck mit Oberkante. Nur für die Standhöhe, nie für Wege.
	struct Slab { i32 owner; float x, z, c, s, hx, hz, top; };
	struct Slabs {
		float ramp; std::vector<Slab> all; std::vector<i32> head, list; bool old = false;   // ramp: so weit vor der Kante beginnt der Schritt nach oben
		void set(i32 owner, const float *v, i64 n) {
			all.erase(std::remove_if(all.begin(), all.end(), [&](const Slab &q) { return q.owner == owner; }), all.end());
			for (i64 i = 0; i + 5 < n; i += 6) all.push_back({owner, v[i], v[i + 1], std::cos(v[i + 2]), std::sin(v[i + 2]), v[i + 3], v[i + 4], v[i + 5]}); old = true;
		}
		void sort(int gn, float go, float gs) {
			// Jede Fläche steht in allen Zellen, die sie berührt; die Liste ist nach Zellen geordnet.
			old = false; head.assign((size_t)gn * gn + 1, 0); if (all.empty()) return; std::vector<std::pair<i32, i32>> at;
			for (size_t i = 0; i < all.size(); i++) { const Slab &q = all[i]; float r = std::hypot(q.hx, q.hz) + ramp; int a = std::max((int)((q.x - r - go) / gs), 0), b = std::min((int)((q.x + r - go) / gs), gn - 1), c0 = std::max((int)((q.z - r - go) / gs), 0), d = std::min((int)((q.z + r - go) / gs), gn - 1);
				for (int z = c0; z <= d; z++) for (int x = a; x <= b; x++) at.push_back({z * gn + x, (i32)i}); }
			std::sort(at.begin(), at.end()); list.clear(); for (auto &e : at) { head[(size_t)e.first + 1]++; list.push_back(e.second); } for (size_t i = 1; i < head.size(); i++) head[i] += head[i - 1];
		}
		float rise(int k, float x, float z, float y) const {
			float up = y; for (i32 i = head[k]; i < head[(size_t)k + 1]; i++) { const Slab &q = all[list[i]]; if (q.top <= up) continue; float dx = x - q.x, dz = z - q.z, u = std::fabs(dx * q.c - dz * q.s) - q.hx, v = std::fabs(dx * q.s + dz * q.c) - q.hz, d = std::max(std::max(u, v), 0.0f); if (d < ramp) up = std::max(up, y + (q.top - y) * (1 - d / ramp)); } return up;
		}
	};
	Slabs slab{.55f}, tread{.3f};   // Fundamente der Häuser und Treppen auf Wegen. Treppen sind reine Anschauung, deshalb kennt sie nur das Zeichnen.
	float ground(float x, float z) { float y = height(x, z); if (slab.all.empty() || !gn) return y; if (slab.old) slab.sort(gn, go, gs); return slab.rise(cell(x, z), x, z, y); }
	float stand(float x, float z) { float y = ground(x, z); if (tread.all.empty() || !gn) return y; if (tread.old) tread.sort(gn, go, gs); return tread.rise(cell(x, z), x, z, y); }
	// Wasserstand je Geländepunkt. Durchs Wasser kommt man, aber nur, wenn keine Brücke in der Nähe steht.
	std::vector<float> tide;
	float depth(float x, float z) const {
		if (tide.empty()) return 0; int i = std::clamp((int)std::lround((x - ho) / hs), 0, hn - 1), j = std::clamp((int)std::lround((z - ho) / hs), 0, hn - 1); return tide[(size_t)j * hn + i] - height(x, z);
	}
	void set_water(const float *v) { tide.assign(v, v + (size_t)hn * hn); grid_cost(0, 0, gn - 1, gn - 1); }
	// Brücken: von a nach b, halbe Breite. Das Raster ist gröber als die Planken, daher gehen alle auf einer Brücke deren Achse entlang.
	struct Deck { i32 owner; float x, z, ux, uz, len, half; };
	std::vector<Deck> deck; std::vector<u8> deck_of;
	void set_deck(i32 owner, const float *v, i64 n) {
		size_t had = deck.size(); deck.erase(std::remove_if(deck.begin(), deck.end(), [&](const Deck &q) { return q.owner == owner; }), deck.end()); if (had == deck.size() && n < 5) return;
		if (n >= 5) { float l = std::hypot(v[2] - v[0], v[3] - v[1]); if (l > 1 && deck.size() < 255) deck.push_back({owner, v[0], v[1], (v[2] - v[0]) / l, (v[3] - v[1]) / l, l, v[4]}); }
		deck_of.assign((size_t)gn * gn, 0);
		for (size_t i = 0; i < deck.size(); i++) { const Deck &b = deck[i]; float w = gs * .5f * (std::fabs(b.ux) + std::fabs(b.uz)); for (int k = 0; k < gn * gn; k++) { float u, s; along(b, go + (k % gn + .5f) * gs, go + (k / gn + .5f) * gs, u, s); if (u > -gs * .5f && u < b.len + gs * .5f && std::fabs(s) <= w) deck_of[k] = (u8)(i + 1); } }
		grid_cost(0, 0, gn - 1, gn - 1);
	}
	static void along(const Deck &b, float x, float z, float &u, float &s) { x -= b.x; z -= b.z; u = x * b.ux + z * b.uz; s = z * b.ux - x * b.uz; }
	int ahead(const std::vector<u8> &o, int k) const { static const int DX[8] = {1, 1, 0, -1, -1, -1, 0, 1}, DZ[8] = {0, 1, 1, 1, 0, -1, -1, -1}; return o[k] > 7 ? -1 : k + DZ[o[k]] * gn + DX[o[k]]; }
	// Wer an einer Steilstelle in eine gesperrte Zelle geraten ist, steigt zur nächsten zurück, von der ein Weg weiterführt.
	int refuge(const std::vector<u8> &o, float x, float z) const {
		int best = -1, k = cell(x, z), X = k % gn, Z = k / gn; float near_ = 1e9f;
		for (int j = std::max(Z - 3, 0); j <= std::min(Z + 3, gn - 1); j++) for (int i = std::max(X - 3, 0); i <= std::min(X + 3, gn - 1); i++) { if (o[j * gn + i] == 255) continue; float d = std::hypot(go + (i + .5f) * gs - x, go + (j + .5f) * gs - z); if (d < near_) { near_ = d; best = j * gn + i; } }
		return best;
	}
	// Führt der Weg über eine Brücke, zeigt (dx, dz) erst zu ihrem Kopf und dann die Planken entlang. Wer sich begegnet, geht rechts.
	bool cross(const Citizen &q, const std::vector<u8> &o, float off, float &dx, float &dz) const {
		if (deck.empty()) return false; int id = 0, first = -1, last = -1, k = cell(q.x, q.z);
		for (int i = 0; i < 40 && k >= 0; i++, k = ahead(o, k)) { if (!id && deck_of[k]) { id = deck_of[k]; first = i ? k : -1; } if (id && deck_of[k] != id) break; if (id) last = k; else if (i > 1) return false; }
		if (!id) return false; const Deck &b = deck[id - 1]; float u, s, in, out, w; along(b, q.x, q.z, u, s); along(b, go + (last % gn + .5f) * gs, go + (last / gn + .5f) * gs, out, w); in = u; if (first >= 0) along(b, go + (first % gn + .5f) * gs, go + (first / gn + .5f) * gs, in, w);
		const bool up = out > b.len * .5f, on = u > -.5f && u < b.len + .5f && std::fabs(s) < b.half + .4f; float lane = b.half * (.3f + .5f * off) * (up ? 1 : -1), to;
		if (on) { if (up ? u > b.len - .3f : u < .3f) return false; to = u + (up ? 3 : -3); }
		else { if ((in < b.len * .5f) != up) return false; to = std::fabs(s) <= b.half ? 1.5f : -1.2f; if (!up) to = b.len - to; }
		dx = b.x + b.ux * to - b.uz * lane - q.x; dz = b.z + b.uz * to + b.ux * lane - q.z; return true;
	}
	// Tiefste Stelle einer Rasterzelle.
	float pool(float X, float Z) const { float e = gs * .25f, w = depth(X, Z); for (int c = 0; c < 4; c++) w = std::max(w, depth(X + (c & 1 ? e : -e), Z + (c & 2 ? e : -e))); return w; }
	// Spuren im Boden, im Raster des Geländes: `wear` zählt gelaufene Zentimeter, `worn` ist die Stufe, die man sieht
	// (1 niedergetreten, 2 Erdweg, 3 Straße), `trail` die Stufe je Zelle der Wegsuche. Unbenutztes wächst wieder zu.
	static constexpr int LEVEL[4] = {0, 1800, 7500, 30000};
	std::vector<u16> wear; std::vector<u8> worn, trail, faded; bool traced = false;
	int turf(float x, float z) const { int i = (int)std::lround((x - ho) / hs), j = (int)std::lround((z - ho) / hs); return std::clamp(j, 0, hn - 1) * hn + std::clamp(i, 0, hn - 1); }
	void press(float x, float z, float way) { if (wear.empty()) return; u16 &w = wear[turf(x, z)]; w = (u16)std::min(65000, w + (int)(way * 100 + .5f)); traced = true; }
	// Wer unterwegs ist, hält sich an die Spur, die neben ihm deutlicher ist als unter seinen Füßen.
	void follow(const Citizen &q, float &dx, float &dz) const {
		if (!traced) return; float l = std::hypot(dx, dz) + 1e-5f, ux = dx / l, uz = dz / l, x = q.x + ux * 2.4f, z = q.z + uz * 2.4f; int m = wear[turf(x, z)], a = wear[turf(x - uz * 1.6f, z + ux * 1.6f)], b = wear[turf(x + uz * 1.6f, z - ux * 1.6f)]; int best = std::max(a, b); if (best < LEVEL[1] / 2 || best < m + m / 4 + 150) return;
		float s = a > b ? 1.f : -1.f; dx = (ux - uz * s * .55f) * l; dz = (uz + ux * s * .55f) * l;
	}
	int spur(int k) const { int n[4] = {0}, X = k % gn, Z = k / gn, r = (int)(gs / hs); for (int j = 0; j < r; j++) for (int i = 0; i < r; i++) n[worn[(size_t)std::min(hn - 1, Z * r + j) * hn + std::min(hn - 1, X * r + i)]]++; return n[3] > 1 ? 3 : n[2] + n[3] > 1 ? 2 : n[1] + n[2] + n[3] > 1 ? 1 : 0; }
	// Meldet Zellen, deren Stufe sich geändert hat: Nummer, Stufe, ... Alle zwei Minuten verblasst ein wenig.
	void traces(std::vector<i32> &out, bool fade) {
		if (!traced) return; std::vector<int> touched;
		for (size_t k = 0; k < wear.size(); k++) { int w = wear[k]; if (!w && !worn[k]) continue; if (fade) wear[k] = (u16)(w = w * 93 / 100); int s = worn[k]; if (s < 3 && w >= LEVEL[s + 1]) s++; else if (s > 0 && w < LEVEL[s] / 3) s--; if (s == worn[k] || out.size() >= 1200) continue; worn[k] = (u8)s; out.push_back((i32)k); out.push_back(s); touched.push_back(cell(ho + (k % hn) * hs, ho + (k / hn) * hs)); }
		std::sort(touched.begin(), touched.end()); touched.erase(std::unique(touched.begin(), touched.end()), touched.end());
		// Die Richtungsfelder gelten weiter und werden nach und nach erneuert, sonst liefen alle kurz querfeldein.
		const bool was = dirty; bool news = false; for (int k : touched) { int s = spur(k); if (s != trail[k]) { trail[k] = (u8)s; grid_cost(k % gn, k / gn, k % gn, k / gn); news = true; } } dirty = was; if (news) faded.assign(fields.size(), 1);
	}
	void refresh() { for (size_t f = 0; f < faded.size(); f++) if (faded[f]) { faded[f] = 0; if (field_age[f] >= 0) { compute((int)f); return; } } faded.clear(); }
	void keep_traces(std::vector<u8> &o) const { for (size_t k = 0; k < wear.size(); k++) if (wear[k] || worn[k]) { u32 i = (u32)k; for (int b = 0; b < 4; b++) o.push_back((u8)(i >> (8 * b))); o.push_back((u8)wear[k]); o.push_back((u8)(wear[k] >> 8)); o.push_back(worn[k]); } }
	void take_traces(const u8 *d, i64 n) {
		std::vector<u8> now; keep_traces(now); if ((i64)now.size() == n && (!n || !memcmp(now.data(), d, (size_t)n))) return;
		std::fill(wear.begin(), wear.end(), (u16)0); std::fill(worn.begin(), worn.end(), (u8)0); traced = n > 0;
		for (i64 i = 0; i + 7 <= n; i += 7) { size_t k = d[i] | d[i + 1] << 8 | d[i + 2] << 16 | (size_t)d[i + 3] << 24; if (k >= wear.size()) continue; wear[k] = (u16)(d[i + 4] | d[i + 5] << 8); worn[k] = std::min<u8>(d[i + 6], 3); }
		for (int k = 0; k < gn * gn; k++) trail[k] = (u8)spur(k); grid_cost(0, 0, gn - 1, gn - 1);
	}
	void grid_cost(int x0, int z0, int x1, int z1) {
		x0 = std::max(x0, 0); z0 = std::max(z0, 0); x1 = std::min(x1, gn - 1); z1 = std::min(z1, gn - 1);
		for (int z = z0; z <= z1; z++) for (int x = x0; x <= x1; x++) {
			float X = go + (x + .5f) * gs, Z = go + (z + .5f) * gs, e = gs * .5f, m = height(X, Z);
			float s = std::max(std::fabs(height(X + e, Z) - height(X - e, Z)), std::fabs(height(X, Z + e) - height(X, Z - e))) / gs; int k = z * gn + x;
			if (!deck_of.empty() && deck_of[k]) { cost[k] = 4; continue; }
			if (m < .25f || s > 1.05f || x == 0 || z == 0 || x == gn - 1 || z == gn - 1) { cost[k] = 0; continue; }
			float w = pool(X, Z);
			if (w > .15f) { cost[k] = (u8)std::min(250, 60 + (int)(s * s * 60 + w * 70)); continue; }
			int v = 10 + (int)(s * s * 60) + (block[k] ? 60 : 0); if (road[k]) v = v * (trail[k] > 2 ? 4 : 5) / 10; else if (trail[k]) v = v * (trail[k] > 2 ? 4 : trail[k] > 1 ? 5 : 8) / 10; cost[k] = (u8)std::min(250, std::max(3, v));
		}
		dirty = true;
	}
	void set_heights(int n, float cell, float origin, const float *d) {
		hn = n; hs = cell; ho = origin; h.assign(d, d + (size_t)n * n); gn = 256; gs = n * cell / gn; go = origin;
		cost.assign((size_t)gn * gn, 0); block.assign((size_t)gn * gn, 0); road.assign((size_t)gn * gn, 0); trail.assign((size_t)gn * gn, 0); wear.assign((size_t)n * n, 0); worn.assign((size_t)n * n, 0); traced = false; grid_cost(0, 0, gn - 1, gn - 1); solid_old = true; tide.clear(); deck.clear(); deck_of.clear();
	}
	// Welches Gebäude steht in welcher Zelle? Damit niemand durch Wände läuft.
	void find_solids() {
		solid.assign((size_t)gn * gn, 0); solid_old = false;
		for (size_t i = 0; i < p.size(); i++) {
			const Place &q = p[i]; if (!q.used || (q.type != S_HOME && q.type != S_STORE && q.type != S_WORKSHOP && q.type != S_LODGE && q.type != S_TEMPLE && q.type != S_BODY)) continue;
			float r = body(q); int a = (int)((q.x - r - go) / gs), b = (int)((q.x + r - go) / gs), c0 = (int)((q.z - r - go) / gs), d = (int)((q.z + r - go) / gs);
			for (int z = std::max(c0, 0); z <= std::min(d, gn - 1); z++) for (int x = std::max(a, 0); x <= std::min(b, gn - 1); x++) solid[z * gn + x] = (i16)(i + 1);
		}
	}
	static float body(const Place &q) { return q.type == S_TEMPLE ? std::max(2.0f, q.r - 5) : q.r * .82f; }
	void patch_heights(int x0, int z0, int w, int d, const float *v) {
		for (int z = 0; z < d; z++) for (int x = 0; x < w; x++) if (x0 + x >= 0 && x0 + x < hn && z0 + z >= 0 && z0 + z < hn) h[(size_t)(z0 + z) * hn + x0 + x] = v[z * w + x];
		grid_cost((int)(x0 * hs / gs) - 1, (int)(z0 * hs / gs) - 1, (int)((x0 + w) * hs / gs) + 1, (int)((z0 + d) * hs / gs) + 1);
	}
	void mark(std::vector<u8> &g, float x, float z, float r, int v) {
		int a = (int)((x - r - go) / gs), b = (int)((x + r - go) / gs), c0 = (int)((z - r - go) / gs), d = (int)((z + r - go) / gs);
		for (int j = std::max(c0, 0); j <= std::min(d, gn - 1); j++) for (int i = std::max(a, 0); i <= std::min(b, gn - 1); i++) g[j * gn + i] = (u8)v; grid_cost(a, c0, b, d);
	}
	int cell(float x, float z) const { int i = (int)((x - go) / gs), j = (int)((z - go) / gs); return std::clamp(j, 0, gn - 1) * gn + std::clamp(i, 0, gn - 1); }
	std::vector<std::vector<i32>> bucket;
	void compute(int f) {
		Place *q = nullptr; for (auto &s : p) if (s.used && s.field == f) q = &s; if (!q) return;
		flood(fields[f], q->x, q->z); field_age[f] = 0; computed++;
	}
	// Richtungsfeld zum Ziel: Eimer-Dijkstra, Kosten sind kleine Ganzzahlen.
	// Wild meidet Wasser und Brücken; nur wo es keinen anderen Weg gibt, geht es durch die Furt.
	void flood(std::vector<u8> &o, float tx, float tz, bool wild = false) {
		static const int DX[8] = {1, 1, 0, -1, -1, -1, 0, 1}, DZ[8] = {0, 1, 1, 1, 0, -1, -1, -1};
		o.assign((size_t)gn * gn, 255); std::vector<i32> dist((size_t)gn * gn, 1 << 30); const int B = 512; bucket.resize(B); for (auto &b : bucket) b.clear();
		int s0 = cell(tx, tz); dist[s0] = 0; o[s0] = 254; bucket[0].push_back(s0); int left = 1;
		for (int d = 0; left > 0; d++) { auto &b = bucket[d % B]; for (size_t i = 0; i < b.size(); i++) { int k = b[i]; left--; if (dist[k] != d) continue; int x = k % gn, z = k / gn;
			for (int e = 0; e < 8; e++) { int X = x + DX[e], Z = z + DZ[e]; if (X < 0 || Z < 0 || X >= gn || Z >= gn) continue; int m = Z * gn + X; int w = cost[m]; if (!w) continue; if (wild) { if (!deck_of.empty() && deck_of[m]) w = 250; else if (w >= 58) w = pool(go + (X + .5f) * gs, go + (Z + .5f) * gs) > .15f ? 250 : std::min(w, 80); }
				if ((e & 1) && (!cost[z * gn + X] || !cost[Z * gn + x])) continue; int nd = d + ((e & 1) ? w * 14 / 10 : w); if (nd < dist[m]) { dist[m] = nd; o[m] = (u8)((e + 4) & 7); bucket[nd % B].push_back(m); left++; } } } b.clear(); }
	}
	// Weg zwischen zwei Orten für Karren und Boten: x, z, x, z, ...; leer, wenn keiner hinführt. Brücken betritt und verlässt er an ihren Köpfen.
	void route(std::vector<float> &out, float ax, float az, float bx, float bz, bool wild = false) {
		static const int DX[8] = {1, 1, 0, -1, -1, -1, 0, 1}, DZ[8] = {0, 1, 1, 1, 0, -1, -1, -1};
		if (!gn) return; std::vector<u8> o; flood(o, bx, bz, wild); int k = cell(ax, az), end = cell(bx, bz); out = {ax, az};
		for (int i = 0; k != end; i++) { if (o[k] > 7 || i > gn * 8) { out.clear(); return; } k += DZ[o[k]] * gn + DX[o[k]];
			if (int id = !wild && !deck_of.empty() ? deck_of[k] : 0) {
				const Deck &b = deck[id - 1]; int l = k; for (int m = k; m >= 0 && deck_of[m] == id; m = ahead(o, m)) l = m; float in, to, w; along(b, go + (k % gn + .5f) * gs, go + (k / gn + .5f) * gs, in, w); along(b, go + (l % gn + .5f) * gs, go + (l / gn + .5f) * gs, to, w);
				if ((in < b.len * .5f) != (to < b.len * .5f)) { const bool up = to > in; for (int n = 0; n < 2; n++) { float u = (n == 0) == up ? -.5f : b.len + .5f; out.push_back(b.x + b.ux * u); out.push_back(b.z + b.uz * u); } k = l; continue; }
			}
			out.push_back(go + (k % gn + .5f) * gs); out.push_back(go + (k / gn + .5f) * gs); }
		out.push_back(bx); out.push_back(bz);
	}
	// Ein Haushalt zieht in eine andere Siedlung: Paar und Kinder. Den Weg gehen sie zu Fuß.
	int relocate(i32 id, int s) {
		int k = find(id); if (k < 0 || c[k].settlement == s) return 0; int was = c[k].settlement, n = 0; std::vector<int> all{k};
		int m = c[k].partner ? find(c[k].partner) : -1; if (m >= 0 && c[m].settlement == was) all.push_back(m); size_t grown = all.size();
		for (size_t i = 0; i < c.size(); i++) if (c[i].alive && c[i].age < 16 && c[i].settlement == was) for (size_t g = 0; g < grown; g++) if (c[i].mother == c[all[g]].id || c[i].father == c[all[g]].id) { all.push_back((int)i); break; }
		town(s); for (int i : all) { Citizen &q = c[i]; if (q.mode != FREE) continue; leave(q); q.settlement = (u8)s; q.home = -1; q.carry = 0; if (q.job != CHILD) q.job = NONE; q.act = IDLE; q.timer = .2f + rng.f(); n++; }
		return n;
	}
	// Wen es am ehesten fortzieht: obdachlos, unglücklich oder voller Furcht.
	i32 restless(int s) const {
		i32 id = 0; float most = -1; for (const Citizen &q : c) if (q.alive && q.settlement == s && q.mode == FREE && q.age >= 18 && q.age < 56 && q.job != SOLDIER && q.job != PRIEST) { float v = (q.home < 0 ? 1.0f : 0) + (1 - q.mood) + q.fear * .5f; if (v > most) { most = v; id = q.id; } }
		return id;
	}
	int field_for(int s) { Place &q = p[s]; if (q.field < 0) { q.field = (i32)fields.size(); fields.emplace_back(); field_age.push_back(-1); } if (field_age[q.field] < 0 && std::find(want.begin(), want.end(), q.field) == want.end()) want.push_back(q.field); return q.field; }

	// ------------------------------------------------------------------ Bestand
	int find(i32 id) const { return id > 0 && id < (i32)slot.size() ? slot[id] : -1; }
	int site(i32 id) const { for (size_t i = 0; i < p.size(); i++) if (p[i].used && p[i].id == id) return (int)i; return -1; }
	void emit(int e, int a, int b = 0, int d = 0) { events.push_back(e); events.push_back(a); events.push_back(b); events.push_back(d); }
	Town &town(int s) { if ((int)t.size() <= s) { size_t o = t.size(); t.resize(s + 1); for (size_t i = o; i < t.size(); i++) { memset(&t[i], 0, sizeof(Town)); for (int j = 0; j < JOBS; j++) t[i].want[j] = 1; } } return t[s]; }
	i32 add(int settlement, float x, float z, float age, int female, int first, int family) {
		Citizen q; memset(&q, 0, sizeof q); q.id = next_id++; q.alive = 1; q.female = (u8)(female != 0); q.first = (i16)first; q.family = (i16)family; q.settlement = (u8)settlement; q.x = x; q.z = z; q.age = age; q.span = rng.in(58, 88);
		q.home = q.site = q.talk = -1; q.partner = q.mother = q.father = 0; q.job = age < 14 ? CHILD : NONE; q.hunger = rng.in(.1f, .4f); q.energy = rng.in(.6f, 1); q.social = rng.in(.4f, .9f); q.health = 1; q.mood = .6f; q.belief = .25f; q.speed = rng.in(1.15f, 1.55f); q.look = rng.f(); q.yaw = q.pyaw = rng.in(0, 6.28f); q.spot = rng.u(); q.phase = std::fmod(q.id * .618034f, 1.0f);
		for (float &v : q.trait) v = cl((rng.f() + rng.f() + rng.f()) / 1.5f - 1, -1, 1); town(settlement);
		int k = -1; for (size_t i = 0; i < c.size(); i++) if (!c[i].alive) { k = (int)i; break; } if (k < 0) { k = (int)c.size(); c.push_back(q); } else c[k] = q;
		if ((int)slot.size() <= q.id) slot.resize(q.id + 256, -1); slot[q.id] = k; return q.id;
	}
	void remember(Citizen &q, int kind, i32 event, float valence, float strength, int hops) {
		Memory *w = &q.mem[0]; for (Memory &m : q.mem) { if (m.kind == kind && m.event == event) { m.strength = std::max(m.strength, strength); return; } if (m.strength < w->strength) w = &m; }
		if (strength > w->strength) *w = {(i16)kind, (i16)hops, event, valence, strength};
	}
	void bond(Citizen &q, i32 o, float d) {
		Bond *w = &q.bond[0]; for (Bond &b : q.bond) { if (b.other == o) { float was = b.affinity; b.affinity = cl(b.affinity + d, -1, 1); if (was < .5f && b.affinity >= .5f && q.id < o) emit(E_FRIENDS, q.id, o); if (was > -.5f && b.affinity <= -.5f && q.id < o) emit(E_QUARREL, q.id, o); return; } if (std::fabs(b.affinity) < std::fabs(w->affinity)) w = &b; }
		if (std::fabs(d) >= std::fabs(w->affinity)) *w = {o, d};
	}
	float affinity(const Citizen &q, i32 o) const { for (const Bond &b : q.bond) if (b.other == o) return b.affinity; return 0; }
	void leave(Citizen &q) { if (q.site >= 0 && p[q.site].count > 0) p[q.site].count--; q.site = -1; q.inside = 0; }
	void die(Citizen &q, int cause) {
		leave(q); q.alive = 0; slot[q.id] = -1; emit(E_DEATH, q.id, q.first | (q.family << 16), cause | (q.female << 8) | ((int)q.age << 16));
		for (Citizen &o : c) if (o.alive) { if (o.partner == q.id) { o.partner = 0; o.mood = cl(o.mood - .5f); } else if (o.mother == q.id || o.father == q.id || affinity(o, q.id) > .4f) o.mood = cl(o.mood - .25f); }
	}

	// Ein göttliches oder sonstiges Ereignis, das alle im Umkreis erleben.
	i32 witness(int kind, float x, float z, float r, float valence, float strength, float awe) {
		i32 e = next_event++; seen = 0; for (Citizen &q : c) { if (!q.alive || q.mode == HELD) continue; float d = std::hypot(q.x - x, q.z - z); if (d > r) continue; if (q.inside && d > r * .5f) continue; float s = strength * (1 - .6f * d / r); feel(q, valence, s, awe); remember(q, kind, e, valence, s, 0); seen++;
			if (valence < 0 && s > .25f && q.act != FLEE && q.trait[COURAGE] < s * 1.6f - .4f) { leave(q); q.act = FLEE; q.timer = 4 + 5 * s; q.yaw = std::atan2(q.x - x, q.z - z); } else if (awe > .3f && !q.inside && q.act != FLEE && q.act != FIGHT && q.react == 0 && rng.f() < .85f - .7f * d / r) { q.show = .8f + .5f * s + .5f * rng.f(); q.react = q.show + d * .02f + .8f * rng.f(); q.face = std::atan2(x - q.x, z - q.z); q.pose = valence > 0 ? (q.belief > .55f ? 6 : 9) : 0; } }
		return seen;
	}
	void feel(Citizen &q, float valence, float s, float awe) {
		float k = s * (1 + .4f * q.trait[PIETY]); q.love = cl(q.love + valence * k * .30f * (valence > 0 ? 1 + .3f * q.trait[KINDNESS] : 1), -1, 1); if (valence < 0) q.fear = cl(q.fear - valence * k * .45f * (1 - .5f * q.trait[COURAGE])); else q.fear = cl(q.fear - k * .08f);
		q.belief = cl(q.belief + awe * k * .35f); q.mood = cl(q.mood + valence * s * .3f);
	}

	// ------------------------------------------------------------------ Entscheidungen
	int nearest(const Citizen &q, int type, bool room) { int b = -1; float bd = 1e18f; for (size_t i = 0; i < p.size(); i++) { const Place &s = p[i]; if (!s.used || s.type != type || s.settlement != q.settlement || (room && s.count >= s.cap)) continue; float d = (s.x - q.x) * (s.x - q.x) + (s.z - q.z) * (s.z - q.z); if (d < bd) { bd = d; b = (int)i; } } return b; }
	void go_to(Citizen &q, int s, int act) { leave(q); q.site = s; q.act = (u8)act; q.timer = 0; q.spot = rng.u(); q.gesture = 0; if (s >= 0) { p[s].count++; field_for(s); } }
	int job_site(int job) { return job == SOLDIER ? S_CAMP : job == HUNTER ? S_LODGE : job == FISHER ? S_SHORE : job == FARMER ? S_FIELD : job == WOODCUTTER ? S_FOREST : job == MASON ? S_QUARRY : job == PRIEST ? S_TEMPLE : job == CRAFTER ? S_WORKSHOP : S_NONE; }
	bool open_repair(int s) { for (auto &q : p) if (q.used && q.type == S_REPAIR && q.settlement == s && q.work > 0) return true; return false; }
	// Wählt einen Ort der Siedlung per Los; nähere Orte ziehen stärker an, volle gar nicht.
	int draw(const Citizen &q, u32 types, float reach) {
		int best = -1; float sum = 0;
		for (size_t i = 0; i < p.size(); i++) {
			const Place &s = p[i]; if (!s.used || !(types >> s.type & 1) || s.settlement != q.settlement || (s.type != S_HOME && s.count >= s.cap)) continue;
			float w = 1 / (reach + std::hypot(s.x - q.x, s.z - q.z)); sum += w; if (rng.f() * sum < w) best = (int)i;
		}
		return best;
	}
	// Treffpunkt: Platz, Haustür eines Freundes oder die eigene.
	int meet(Citizen &q) {
		// Wer noch niemanden hat, geht lieber dorthin, wo etwas los ist.
		const bool single = !q.partner && q.age > 16 && q.age < 48; float r = single ? .3f + .7f * rng.f() : rng.f();
		if (r < .32f) { const Bond *b = nullptr; for (const Bond &x : q.bond) if (x.other && x.affinity > .3f && (!b || rng.f() < .5f)) b = &x; int k = b ? find(b->other) : -1; if (k >= 0 && c[k].home >= 0 && c[k].settlement == q.settlement) { int s = site(c[k].home); if (s >= 0) return s; } }
		if (r < .55f && q.home >= 0) { int s = site(q.home); if (s >= 0) return s; }
		int s = draw(q, 1u << S_SQUARE | 1u << S_WELL, single ? 80 : 25); return s >= 0 ? s : q.home >= 0 ? site(q.home) : -1;
	}
	void decide(Citizen &q) {
		// Jeder hat seinen eigenen Tagesablauf, bis zu einer guten Stunde versetzt.
		float now = hour + (q.look - .5f) * 2.4f; if (now < 0) now += 24; if (now >= 24) now -= 24;
		Town &w = town(q.settlement); bool night = now < 5.5f || now > 21.0f, evening = now > 17, noon = now > 11.8f && now < 13.2f, kid = q.age < 14; float *s = q.score; for (int i = 0; i < ACTS; i++) s[i] = 0;
		if (q.job == SOLDIER && w.target && q.health > .35f) { int k = site(w.target); if (k >= 0) { s[FIGHT] = 2; go_to(q, k, FIGHT); return; } }
		s[SLEEP] = (1 - q.energy) * (1 - q.energy) * 1.1f + (night ? .75f : 0) - (q.home < 0 ? .15f : 0); s[EAT] = w.stock[FOOD] > 0 ? q.hunger * q.hunger * 1.7f : 0;
		s[SOCIAL] = (1 - q.social) * (.75f + .35f * q.trait[SOCIABLE]) * (night ? .3f : evening ? 1.35f : noon ? 1.2f : .75f); s[PRAY] = q.belief * (.36f + .22f * q.trait[PIETY]) * (night ? .2f : 1) + (q.fear > .6f ? .2f : 0) + (q.job == PRIEST ? .1f : 0);
		s[WANDER] = (.16f + .12f * q.trait[CURIOSITY]) * (night ? .4f : 1); s[FETCH] = night || kid ? 0 : .20f + .08f * q.trait[DILIGENCE]; s[CHORE] = night || kid ? 0 : .26f + .14f * q.trait[DILIGENCE] + (q.job == NONE ? .16f : 0) + (evening ? .08f : 0);
		if (kid) s[PLAY] = night ? 0 : .5f; else if (!night) { float f = .58f + .18f * q.trait[DILIGENCE] - (evening ? .26f : noon ? .22f : 0) + (w.stock[FOOD] < 5 && q.job == FARMER ? .5f : 0); if (q.carry > 0) s[HAUL] = f + .3f; else if (q.job == BUILDER && open_repair(q.settlement)) s[BUILD] = f + .15f; else if (q.job == SOLDIER) s[WORK] = f * .8f; else if (job_site(q.job) != S_NONE) s[WORK] = f; }
		for (int i = 0; i < ACTS; i++) if (s[i] > 0) s[i] += rng.f() * (i == CHORE || i == FETCH || i == WANDER ? .22f : .10f);
		for (;;) {
			int b = IDLE; for (int i = 1; i < ACTS; i++) if (s[i] > s[b]) b = i; if (b == IDLE) { leave(q); q.act = IDLE; q.timer = 2; q.gesture = 0; return; } int k = -1; const int home = q.home >= 0 ? site(q.home) : -1;
			switch (b) {
				case SLEEP: k = home; if (k < 0) { leave(q); q.act = SLEEP; q.timer = 0; return; } break;
				case EAT: k = home >= 0 ? home : nearest(q, S_STORE, false); break;
				case HAUL: k = nearest(q, S_STORE, false); break;
				case WORK: k = q.job == FARMER ? draw(q, 1u << S_FIELD, 30) : q.job == CRAFTER || q.job == PRIEST ? draw(q, 1u << job_site(q.job), 40) : nearest(q, q.job == HUNTER ? S_HUNT : job_site(q.job), true); if (k < 0 && q.job == HUNTER) k = nearest(q, S_LODGE, true); break;
				case PRAY: k = draw(q, 1u << S_TEMPLE, 25); if (k < 0) k = nearest(q, S_TEMPLE, false); break;
				case SOCIAL: k = meet(q); break;
				case PLAY: k = draw(q, rng.f() < .45f ? 1u << S_SQUARE : 1u << S_HOME | 1u << S_FIELD, 20); break;
				case BUILD: k = nearest(q, S_REPAIR, true); break;
				case CHORE: k = home; break;
				case FETCH: k = nearest(q, S_WELL, true); break;
				case WANDER: k = draw(q, 1u << S_HOME | 1u << S_SQUARE | 1u << S_FIELD | 1u << S_WORKSHOP | 1u << S_TEMPLE | 1u << S_STORE, 60); break;
			}
			// Jäger nehmen Brotzeit mit, sonst liefen sie mittags den ganzen Weg zurück.
			if (k >= 0 && b == WORK && p[k].type == S_HUNT && q.hunger > .4f && w.stock[FOOD] >= .5f) { w.stock[FOOD] -= .5f; q.hunger = cl(q.hunger - .75f); }
			if (k >= 0) { go_to(q, k, b); return; } s[b] = -1;                       // kein Ort dafür, nächstbeste Absicht
		}
	}
	// Besetzt alle Stellen sofort und verteilt die Bewohner auf das, was sie gerade täten. Für neue Siedlungen.
	void settle(int s) {
		for (size_t i = 0; i < c.size(); i++) if (!administrate(s)) break;
		for (Citizen &q : c) {
			if (!q.alive || q.settlement != s || q.mode != FREE) continue;
			q.energy = rng.in(.55f, 1); q.social = rng.in(.25f, 1); decide(q); if (q.site < 0) continue;
			float tx, tz; stand(q, p[q.site], tx, tz); float k = rng.f() < .72f ? 1 : rng.f(); q.x = q.px = q.x + (tx - q.x) * k; q.z = q.pz = q.z + (tz - q.z) * k; if (gn && !cost[cell(q.x, q.z)]) { q.x = q.px = tx; q.z = q.pz = tz; } if (k == 1) q.timer = rng.in(.1f, 12);
		}
	}
	// Verwaltung: verteilt Berufe nach Bedarf, Vorrat und Vorgaben des Spielers.
	bool administrate(int s) {
		Town &w = town(s); int n = 0, have[JOBS] = {0}, places[SITES] = {0}; float repair = 0; for (auto &q : c) if (q.alive && q.settlement == s && q.age >= 14) { n++; have[q.job]++; } if (!n) return false; for (auto &q : p) if (q.used && q.settlement == s) { places[q.type] += q.cap; if (q.type == S_REPAIR) repair += q.work; }
		for (int j : {HUNTER, FISHER}) if (have[j] && !places[job_site(j)]) { for (auto &q : c) if (q.alive && q.settlement == s && q.job == j) { q.job = NONE; if (q.act == WORK) { leave(q); q.act = IDLE; q.timer = 1; } } have[NONE] += have[j]; have[j] = 0; }   // ohne Hütte keine Jäger, ohne Steg keine Fischer
		float need[JOBS] = {0}; need[FARMER] = .34f + (w.stock[FOOD] < n * 2 ? .25f : 0) - (w.stock[FOOD] > n * 12 ? .15f : 0); need[WOODCUTTER] = w.stock[WOOD] > 400 ? .05f : .16f; need[MASON] = w.stock[STONE] > 400 ? .04f : .12f; need[BUILDER] = repair > 0 ? .25f : .08f; need[PRIEST] = .05f; need[CRAFTER] = std::min(.24f, .07f + .0025f * places[S_WORKSHOP]); need[HUNTER] = .14f; need[FISHER] = .10f; float sum = .16f;   // so viele bleiben für Haus und Hof
		if (harvest < 1) { need[FARMER] *= .4f + .6f * harvest; need[FISHER] += .06f; } if (w.stock[WOOD] < n * fuel) need[WOODCUTTER] += .16f;   // auf ruhenden Feldern gibt es wenig zu tun, vor dem Winter wird Holz gemacht
		for (int j : WORKERS) { need[j] *= w.want[j]; if (job_site(j) != S_NONE && !places[job_site(j)]) need[j] = 0; sum += need[j]; }
		int worst = 0, best = 0; float lo = 0, hi = 0; for (int j : WORKERS) { float target = need[j] / sum * n; if (job_site(j) != S_NONE) target = std::min(target, (float)places[job_site(j)]); float d = target - have[j]; if (d > hi) { hi = d; best = j; } if (d < lo) { lo = d; worst = j; } }
		if (!best || hi < .6f) return false; for (auto &q : c) if (q.alive && q.settlement == s && q.age >= 14 && (q.job == NONE || q.job == CHILD || (have[NONE] + have[CHILD] == 0 && lo < -1 && q.job == worst))) { q.job = (u8)best; q.carry = 0; emit(E_JOB, q.id, best); return true; }
		return false;
	}

	// ------------------------------------------------------------------ Ablauf
	// Eigener Standplatz am Ort. Häuser haben eine Tür (face); wer nichts drinnen will, bleibt davor.
	void stand(const Citizen &q, const Place &s, float &x, float &z) const {
		float a = (q.spot & 1023) / 1023.0f, u = ((q.spot >> 10) & 255) / 255.0f, ang = a * 6.283f, r;
		if (s.type == S_HOME || s.type == S_STORE || s.type == S_WORKSHOP || s.type == S_LODGE) { bool in = q.act == SLEEP || q.act == EAT || q.act == HAUL; ang = s.face + (in ? 0 : (a - .5f) * 3.4f); r = in ? s.r * .86f : s.r * (1.02f + .55f * u); }
		else if (s.type == S_TEMPLE && q.act != WANDER) { ang = s.face + (a - .5f) * 1.5f; r = s.r * (.85f + .55f * u); }
		else r = (s.type == S_WELL ? .55f + .3f * u : s.type == S_NONE ? .72f + .25f * u : s.type == S_SQUARE ? .37f + .6f * std::sqrt(u) : .25f + .72f * std::sqrt(u)) * s.r;
		x = s.x + std::sin(ang) * r; z = s.z + std::cos(ang) * r;
	}
	// Ein Schritt in Richtung (dx, dz); weicht fremden Hauswänden seitlich aus.
	void stride(Citizen &q, float dx, float dz, float v, float left = 99) {
		float l = std::hypot(dx, dz) + 1e-5f; dx /= l; dz /= l; int k = gn && left > 1.3f && !solid_old && q.jam < 12 ? solid[cell(q.x, q.z)] : 0; const float was = q.jam; q.jam = std::max(0.0f, q.jam - v * .5f);
		if (k > 0) { const Place &b = p[k - 1]; float ox = q.x - b.x, oz = q.z - b.z, d = std::hypot(ox, oz) + 1e-4f, r = body(b); ox /= d; oz /= d; if (d < r + .4f && dx * ox + dz * oz < .1f) { q.jam = was + v; float side = dx * oz - dz * ox > 0 ? 1.f : -1.f; float push = d < r ? .9f : .15f; dx = oz * side + ox * push; dz = -ox * side + oz * push; l = std::hypot(dx, dz) + 1e-5f; dx /= l; dz /= l; } }
		q.x += dx * v; q.z += dz * v; q.moving = 1; q.dphase += v;
	}
	// Niemand rennt aus dem Stand los: anfahren, in der Kehre bremsen, vor dem eigenen Platz auslaufen. Ferne rechnen zu grob dafür.
	float ease(const Citizen &q, float dx, float dz, float d, float dt) const {
		if (dt > .3f) return 1; float e = strides[q.shown] <= 0 ? .4f : strides[q.before] > 0 ? 1 : std::min(1.0f, .5f + 1.6f * q.since), ahead = std::cos(std::atan2(dx, dz) - q.yaw);
		return std::min(e * (.55f + .45f * std::max(0.0f, ahead)), .28f + .5f * d);
	}
	// Blickrichtung im Bild. Sie folgt der gerechneten mit höchstens einer halben Drehung in einem Drittel Sekunde, auch wenn jemand herumfährt.
	static float facing(const Citizen &q) { float m = .9f * std::max(1, q.every); return q.pyaw + std::clamp(std::remainder(q.yaw - q.pyaw, 6.2831853f), -m, m); }
	// Zum Angelplatz auf dem Steg geht es über dessen Kopf und die Planken, nicht quer durchs Wasser.
	bool pier(const Citizen &q, const Place &s, float &dx, float &dz) const {
		if (s.type != S_SHORE || deck.empty()) return false; int id = deck_of[cell(s.x, s.z)]; if (!id) return false; const Deck &b = deck[id - 1]; float u, v, us, vs; along(b, q.x, q.z, u, v); along(b, s.x, s.z, us, vs);
		if (us < 0 || std::fabs(vs) > b.half + .3f || (u > -.3f && std::fabs(v) < b.half + .3f)) return false; dx = b.x + b.ux * .4f - q.x; dz = b.z + b.uz * .4f - q.z; return true;
	}
	bool walk(Citizen &q, float dt) {
		Place &s = p[q.site]; float tx, tz; stand(q, s, tx, tz); float dx = tx - q.x, dz = tz - q.z, d = std::hypot(dx, dz); if (d < .35f || (q.jam > 5 && d < 9)) { q.jam = 0; return true; }   // liegt der Platz hinter einer Wand, genügt es davor
		// Das Feld führt zur Ortsmitte; im Ort selbst geht es geradewegs zum eigenen Standplatz.
		if (std::hypot(s.x - q.x, s.z - q.z) > s.r * 1.6f + gs * 1.5f) { int f = field_for(q.site); if (field_age[f] >= 0) { int k = cell(q.x, q.z); u8 e = fields[f][k]; if (cross(q, fields[f], ((q.spot >> 18) & 255) / 255.0f - .5f, dx, dz)) {} else if (e < 8) { static const int DX[8] = {1, 1, 0, -1, -1, -1, 0, 1}, DZ[8] = {0, 1, 1, 1, 0, -1, -1, -1}; int m = k + DZ[e] * gn + DX[e]; u8 e2 = fields[f][m]; float cx = (m % gn) + .5f, cz = (m / gn) + .5f; if (e2 < 8) { cx += DX[e2] * .5f; cz += DZ[e2] * .5f; } float off = ((q.spot >> 18) & 255) / 255.0f - .5f; dx = go + (cx + off * .5f) * gs - q.x; dz = go + (cz - off * .5f) * gs - q.z; follow(q, dx, dz); } else if (e == 255) { int m = refuge(fields[f], q.x, q.z); if (m < 0) { q.act = IDLE; leave(q); q.timer = 3; return false; } dx = go + ((m % gn) + .5f) * gs - q.x; dz = go + ((m / gn) + .5f) * gs - q.z; } } } else if (!pier(q, s, dx, dz) && d > 5) follow(q, dx, dz);
		float v = q.speed * (trotting(q) ? 1.85f : q.act == FIGHT || (q.act == EAT && q.hunger > .8f) ? 1.5f : q.act == WANDER ? .8f : 1) * (q.age < 14 ? 1.15f : q.age > 60 ? .75f : 1) * dt * ease(q, dx, dz, d, dt); stride(q, dx, dz, std::min(v, d), d); press(q.x, q.z, std::min(v, d)); turn(q, std::atan2(dx, dz), dt); return false;
	}
	// Jäger traben hinaus und gehen auf den letzten Metern leise.
	bool trotting(const Citizen &q) const { return q.job == HUNTER && q.act == WORK && q.site >= 0 && p[q.site].type == S_HUNT && std::hypot(p[q.site].x - q.x, p[q.site].z - q.z) > 25; }
	void turn(Citizen &q, float yaw, float dt) { float d = std::remainder(yaw - q.yaw, 6.2831853f); q.yaw += d * std::min(1.0f, dt * 7); }
	// Läuft in Blickrichtung; aus der Nähe in einem Bogen dorthin, wohin sich der Körper gerade dreht.
	void drift(Citizen &q, float v, float dt) {
		if (dt < .3f) v *= strides[q.shown] <= 0 ? .3f : strides[q.shown] < 2 ? .6f : std::min(1.0f, (strides[q.before] > 0 ? .7f : .4f) + 1.6f * q.since);   // aus dem Gehen ins Laufen, aus dem Stand langsamer
		 const float way = dt < .3f ? facing(q) : q.yaw, X = q.x + std::sin(way) * v * dt, Z = q.z + std::cos(way) * v * dt; if (gn && ((!cost[cell(X, Z)] && cost[cell(q.x, q.z)]) || (depth(X, Z) > .3f && depth(q.x, q.z) <= .3f))) { q.yaw += 2.4f; return; } stride(q, std::sin(way), std::cos(way), v * dt);
	}
	// Nächster Gegner einer anderen Siedlung im Umkreis.
	int foe(const Citizen &q, float r) const { int b = -1; float bd = r * r; int g = cell(q.x, q.z), m = (int)(r / gs) + 1; for (int dz = -m; dz <= m; dz++) for (int dx = -m; dx <= m; dx++) { int k = g + dz * gn + dx; if (k < 0 || k >= gn * gn) continue; for (int i = cell_head[k]; i >= 0; i = cell_next[i]) { const Citizen &o = c[i]; if (!o.alive || o.settlement == q.settlement || o.inside || o.mode != FREE || o.age < 14 || o.act == FLEE || (q.job != SOLDIER && o.act != FIGHT)) continue; float d = (o.x - q.x) * (o.x - q.x) + (o.z - q.z) * (o.z - q.z); if (d < bd) { bd = d; b = i; } } } return b; }
	// Beherzte eilen an einen Ort, an dem es zu kämpfen gilt (Stätte vom Typ S_NONE); wer daneben steht und keinen Mut hat, rennt weg.
	int rally(int s, float reach, int n) {
		const Place &w = p[s]; std::vector<std::pair<float, i32>> able; int came = 0;
		for (Citizen &q : c) {
			// Jäger weckt der Lärm auch nachts, alle anderen schlafen weiter.
			if (!q.alive || q.settlement != w.settlement || q.mode != FREE || (q.job != HUNTER && (q.inside || q.act == SLEEP)) || q.act == FIGHT) continue; float d = std::hypot(q.x - w.x, q.z - w.z);
			float will = q.trait[COURAGE] + (q.job == SOLDIER || q.job == HUNTER ? 1 : 0) - q.fear * .5f - (q.health < .6f ? 1 : 0); if (d < reach * (q.job == HUNTER ? 1.8f : 1) && q.age >= 16 && q.age < 60 && will > -.15f) able.push_back({d - will * 15, q.id});
			else if (d < 16 && !q.inside) { leave(q); q.act = FLEE; q.timer = 5; q.yaw = std::atan2(q.x - w.x, q.z - w.z); }
		}
		std::sort(able.begin(), able.end()); for (auto &e : able) { if (came >= n) break; Citizen &q = c[find(e.second)]; go_to(q, s, FIGHT); q.gesture = 0; came++; }
		return came;
	}
	// Ein Augenblick im Kampf: Zahl und Kraft derer, die angekommen sind, und wie viele noch dabei sind. Einer von ihnen steckt `harm` ein.
	void brawl(int s, float harm, float *o) {
		std::vector<int> here; o[0] = o[1] = o[2] = 0;
		for (size_t i = 0; i < c.size(); i++) { Citizen &q = c[i]; if (!q.alive || q.act != FIGHT || q.site != s) continue; o[2]++; if (q.timer > 0) { o[0]++; o[1] += .7f + .3f * q.trait[COURAGE] + (q.job == SOLDIER ? 1.1f : q.job == HUNTER ? .8f : 0); here.push_back((int)i); } }
		if (harm <= 0 || here.empty()) return; Citizen &q = c[here[rng.n((int)here.size())]]; q.health -= harm; q.fear = cl(q.fear + harm);
		if (q.health < .35f) { q.health = std::max(q.health, .2f); leave(q); q.act = FLEE; q.timer = 7; q.yaw = std::atan2(q.x - p[s].x, q.z - p[s].z); }
	}
	// Der Kampf ist vorbei: jubeln oder erschrocken auseinanderlaufen.
	void disband(int s, bool won) {
		for (Citizen &q : c) if (q.alive && q.act == FIGHT && q.site == s) { leave(q); q.act = won ? IDLE : FLEE; q.gesture = 9; q.timer = won ? 3 + 2 * rng.f() : 6; if (won) { q.trait[COURAGE] = cl(q.trait[COURAGE] + .06f, -1, 1); q.mood = cl(q.mood + .15f); } else q.yaw = std::atan2(q.x - p[s].x, q.z - p[s].z); }
	}
	// Kampf: aufeinander zu, zuschlagen; wer angegriffen wird, wehrt sich oder flieht.
	void battle(Citizen &q, float dt) {
		int k = foe(q, 9); if (k < 0) { if (q.site < 0 || !p[q.site].used || (q.job == SOLDIER && !town(q.settlement).target)) { q.site = -1; q.gesture = 0; decide(q); return; } if (!q.timer && !walk(q, dt)) return; q.gesture = 3; q.timer += dt; if (p[q.site].type == S_NONE) { turn(q, std::atan2(p[q.site].x - q.x, p[q.site].z - q.z), dt); return; } if (q.timer > 4) { q.timer = .01f; emit(E_ASSAULT, q.id, p[q.site].id, q.settlement); } return; }
		Citizen &o = c[k]; float dx = o.x - q.x, dz = o.z - q.z, d = std::hypot(dx, dz); turn(q, std::atan2(dx, dz), dt); if (d > 1.1f) { stride(q, dx, dz, std::min(d - .9f, q.speed * 1.6f * dt * ease(q, dx, dz, d - 1.1f, dt))); return; }
		q.gesture = 3; o.health -= dt * (q.job == SOLDIER ? .11f : .05f) * (1 + .3f * q.trait[COURAGE]); o.fear = cl(o.fear + dt * .05f); if (o.act != FIGHT) { if (o.job == SOLDIER || o.trait[COURAGE] > .1f) { leave(o); o.act = FIGHT; o.timer = 0; } else { leave(o); o.act = FLEE; o.timer = 6; o.yaw = std::atan2(dx, dz); } }
	}
	void step(Citizen &q, float dt) {
		q.moving = 0; q.dphase = 0; act(q, dt); if (!q.alive) return;
		// Wechsel der Bewegung: Zurück zur vorigen läuft der Übergang rückwärts, ein dritter wartet das Ende ab. Nur Anhalten und Losgehen dulden keinen Aufschub, sonst rutschten die Füße.
		int k = clip(q); if (k == q.shown) q.since = std::min(q.since + dt, 9.0f); else if (k == q.before && q.since < BLEND) { std::swap(q.shown, q.before); q.since = BLEND - q.since; }
		else if (q.since < BLEND * .8f && dt < .3f && (strides[k] > 0) == (strides[q.shown] > 0)) q.since += dt; else { q.before = q.shown; q.shown = (u8)k; q.since = 0; }
		float len = strides[q.shown] * scale(q); q.dphase = len > .1f ? q.dphase / len : 0; q.phase = std::fmod(q.phase + q.dphase, 1.0f);
	}
	static float scale(const Citizen &q) { return q.age < 14 ? .52f + .42f * q.age / 14 : .95f + .1f * q.look; }
	static bool gazing(const Citizen &q) { return q.react > 0 && q.react <= q.show && !q.inside && q.act != FLEE && q.act != FIGHT; }
	void act(Citizen &q, float dt) {
		float days = dt / day_len; q.age += days; q.hunger = cl(q.hunger + days * 1.5f * appetite); if (q.act != SLEEP) q.energy = cl(q.energy - days * 1.35f); q.social = cl(q.social - days * (1.1f + .4f * q.trait[SOCIABLE])); q.fear = cl(q.fear - days * .25f); q.belief = cl(q.belief - days * .03f, .02f); q.love *= 1 - days * .02f; for (Memory &m : q.mem) m.strength *= 1 - days * .06f;
		const float *gw = gift[q.settlement & 63]; if (gw[G_HEAL] > 0 && q.hunger < 1 && q.health < 1) q.health = std::min(1.0f, q.health + days * gw[G_HEAL]); q.fear = cl(q.fear - days * gw[G_CALM]); if (q.age >= 5 && q.age < 16 && gw[G_LEARN] > 0) { q.trait[DILIGENCE] = std::min(1.0f, q.trait[DILIGENCE] + days * .05f * gw[G_LEARN]); q.trait[CURIOSITY] = std::min(1.0f, q.trait[CURIOSITY] + days * .04f * gw[G_LEARN]); }
		// In der Kälte brennt der Ofen. Ist das Lager leer, frieren alle: Laune und Kraft sinken, sterben kann daran niemand.
		const float hide = 1 - .65f * gw[G_WARM]; bool frost = false; if (cold > 0) { float &wood = town(q.settlement).stock[WOOD]; frost = wood <= 0; wood = std::max(0.0f, wood - days * BURN * cold * (1 - .35f * gw[G_WARM])); }
		float want = gw[G_CHEER] - (frost ? .35f * cold * hide : 0) + .35f + .25f * (1 - q.hunger) + .15f * q.energy + .15f * q.social + .12f * q.love - .2f * q.fear + (q.home >= 0 ? .05f : -.1f); q.mood += (cl(want) - q.mood) * std::min(1.0f, days * 6); if (q.hunger >= 1) q.health -= days * .7f; else if (frost) q.health = std::max(std::min(q.health, .35f), q.health - days * .5f * cold * hide); else if (q.health < 1) q.health = std::min(1.0f, q.health + days * .5f);
		if (q.health <= 0) { die(q, q.hunger >= 1 ? C_HUNGER : C_WOUND); return; } if (q.age > q.span) { die(q, C_AGE); return; } if (q.job == CHILD && q.age >= 14) { q.job = NONE; emit(E_ADULT, q.id); }
		if (q.react < 0) q.react = std::min(0.0f, q.react + dt); else if (q.react > 0) { if ((q.react -= dt) <= 0) q.react = -10; else if (gazing(q)) { turn(q, q.face, dt); return; } }
		if (q.act == FLEE) { drift(q, 3.4f * std::min(1.0f, .25f + q.timer), dt); if ((q.timer -= dt) <= 0) decide(q); return; } if (q.act == FIGHT) { battle(q, dt); return; } if (q.act == IDLE) { if ((q.timer -= dt) <= 0) decide(q); return; }
		if (q.act == SLEEP && q.site < 0) { q.energy = cl(q.energy + days * 2.4f); if (q.energy > .95f && hour > 5.5f) decide(q); return; }
		if (q.site < 0 || !p[q.site].used) { q.site = -1; decide(q); return; } if (!q.inside && q.timer == 0 && !walk(q, dt)) return; const bool door = q.act == SLEEP || q.act == EAT || q.act == HAUL;
		Place &s = p[q.site]; Town &w = town(q.settlement); const float *g = gift[q.settlement & 63]; q.timer += dt; if (!door && q.act != SOCIAL && q.act != PLAY && q.act != WANDER) turn(q, (s.type == S_HUNT && s.work <= 0) || s.type == S_SHORE ? s.face : std::atan2(s.x - q.x, s.z - q.z), dt); else if (door && s.type != S_HOME) turn(q, s.face + 3.1416f, dt);
		switch (q.act) {
			case SLEEP: q.inside = 1; q.energy = cl(q.energy + days * 3.1f); if (q.energy > .97f && hour > 5.5f && hour < 21) decide(q); break;
			case EAT: q.inside = s.type == S_HOME; if (q.timer > 5) { if (w.stock[FOOD] >= .5f) { w.stock[FOOD] -= .5f; q.hunger = cl(q.hunger - .75f); } decide(q); } break;
			case HAUL: if (q.timer > 1.5f) { w.stock[q.carry_kind] += q.carry; q.carry = 0; decide(q); } break;
			case WORK: { float k = (1 + .35f * q.trait[DILIGENCE]) * (.6f + .6f * q.mood); if (q.job == PRIEST) { w.belief += dt * .01f * k; if (q.timer > 40) decide(q); break; } if (q.job == SOLDIER) { q.trait[COURAGE] = cl(q.trait[COURAGE] + days * .05f, -1, 1); if (q.timer > 30) decide(q); break; } if (q.job == CRAFTER) { if (q.timer > 25) { if (w.stock[WOOD] > 12 && w.stock[GOODS] < 400) { w.stock[WOOD] -= .35f; w.stock[GOODS] += .5f * k * (1 + g[G_CRAFT]); } decide(q); } break; }
				// Auf der Pirsch warten sie, bis das Skript einen Wurf befiehlt; an den Fallen gibt es Kleinwild.
				if (q.job == HUNTER) { const bool out = s.type == S_HUNT; if (q.timer > (out && s.work <= 0 ? 70 : 24 / k)) { if (out && s.work > 0) { q.carry_kind = FOOD; q.carry = s.work * (.7f + .3f * k); } decide(q); } break; }
				// Fische kennen keine Jahreszeit, aber Launen: mal nur ein Schuh, mal der Fang des Tages.
				if (q.job == FISHER) { if (q.timer > 31 / k) { float luck = rng.f(); q.carry_kind = FOOD; q.carry = 3 * s.work * (.45f + 1.3f * luck * luck + .3f * luck) * (1 + g[G_FOOD]); decide(q); } break; }
				if (q.timer > 22 / k) { q.carry_kind = q.job == FARMER ? FOOD : q.job == WOODCUTTER ? WOOD : STONE; q.carry = q.job == FARMER ? 3.2f * s.work * harvest * (1 + g[G_FOOD]) : 1.6f * (1 + g[q.job == WOODCUTTER ? G_WOOD : G_STONE]); decide(q); } break; }
			case BUILD: if (s.work <= 0) { decide(q); break; } if (w.stock[WOOD] > .05f && w.stock[STONE] > .02f) { float k = dt * .10f * (1 + .35f * q.trait[DILIGENCE]) * (1 + g[G_BUILD]); w.stock[WOOD] -= k * .5f; w.stock[STONE] -= k * .25f; s.work -= k; if (s.work <= 0) emit(E_REPAIR, s.id, q.id); } if (q.timer > 35) decide(q); break;
			case PRAY: w.belief += dt * .02f * (w.foreign ? .5f : q.belief) * (1 + .3f * q.trait[PIETY]) * (1 + g[G_PRAY]); q.mood = cl(q.mood + days * .8f); if (q.timer > 20) { if (!w.foreign) q.belief = cl(q.belief + .01f); decide(q); } break;
			case CHORE: q.mood = cl(q.mood + days * .5f); if (q.timer > 14 + (q.spot >> 24) * .05f) decide(q); break;
			case FETCH: if (q.timer > 7) { q.mood = cl(q.mood + .01f); decide(q); } break;
			case WANDER: if (q.timer > 3 + (q.spot >> 24) * .02f) decide(q); break;
			case PLAY: q.social = cl(q.social + days * 5); drift(q, 1.9f * std::clamp(.2f + (25 - q.timer) * 1.2f, .2f, 1.0f), dt); if (std::hypot(s.x - q.x, s.z - q.z) > s.r && std::sin(q.yaw) * (s.x - q.x) + std::cos(q.yaw) * (s.z - q.z) < 0) q.yaw = std::atan2(s.x - q.x, s.z - q.z) + rng.in(-.8f, .8f); if (q.timer > 25) decide(q); break;
			case SOCIAL: q.social = cl(q.social + days * 11 * (1 + g[G_SOCIAL])); if (q.talk > 0) { int k = find(q.talk); if (k >= 0) { float dx = c[k].x - q.x, dz = c[k].z - q.z, d = std::hypot(dx, dz); turn(q, std::atan2(dx, dz), dt); if (d > 1.5f && d < 12) stride(q, dx, dz, std::min(d - 1.3f, q.speed * .8f * dt * ease(q, dx, dz, d - 1.5f, dt))); } } if (q.timer > 3 && q.talk < 0) talk(q); if (q.timer > 18) { q.talk = -1; decide(q); } break; }
	}
	// Gespräch: verändert Beziehungen und trägt Erinnerungen weiter, die dabei verblassen oder sich verdrehen.
	void talk(Citizen &q) {
		int gi = cell(q.x, q.z), best = -1; float bd = 170; const int reach = std::clamp((int)(12 / gs), 1, 8); for (int dz = -reach; dz <= reach; dz++) for (int dx = -reach; dx <= reach; dx++) { int k = gi + dz * gn + dx; if (k < 0 || k >= gn * gn) continue; for (int i = cell_head[k]; i >= 0; i = cell_next[i]) { Citizen &o = c[i]; if (!o.alive || &o == &q || o.act != SOCIAL || o.timer == 0) continue; float d = (o.x - q.x) * (o.x - q.x) + (o.z - q.z) * (o.z - q.z) - 60 * std::max(0.0f, affinity(q, o.id)) - (!q.partner && !o.partner && q.female != o.female && q.age > 17 && o.age > 17 ? 50 : 0); if (d < bd) { bd = d; best = i; } } }
		q.talk = 0; if (best < 0) return; Citizen &o = c[best]; q.talk = o.id; o.talk = q.id; 
		float fit = 0; for (int i = 0; i < TRAITS; i++) fit += 1 - std::fabs(q.trait[i] - o.trait[i]); fit = fit / TRAITS; float d = (fit - .42f) * .35f + rng.in(-.10f, .12f) + .06f * (q.trait[KINDNESS] + o.trait[KINDNESS]); bond(q, o.id, d); bond(o, q.id, d); q.mood = cl(q.mood + d * .3f);
		const Memory *m = &q.mem[0]; for (const Memory &x : q.mem) if (x.strength > m->strength) m = &x; if (m->strength > .12f) { float v = m->valence; if (rng.f() < .06f) v = -v * .7f; int hops = m->hops + 1; remember(o, m->kind, m->event, v, m->strength * .72f, hops); feel(o, v, m->strength * .25f, .3f); }
		if (!q.partner && !o.partner && q.female != o.female && q.age > 17 && o.age > 17 && std::fabs(q.age - o.age) < 14 && affinity(q, o.id) > .45f && q.mother != o.id && o.mother != q.id && q.father != o.id && o.father != q.id && (!q.mother || q.mother != o.mother)) { q.partner = o.id; o.partner = q.id; if (o.home >= 0) q.home = o.home; else o.home = q.home; emit(E_WEDDING, q.id, o.id); }
	}
	void families() {
		std::vector<int> n(p.size(), 0); for (auto &q : c) if (q.alive && q.home >= 0) { int s = site(q.home); if (s < 0) q.home = -1; else n[s]++; }
		for (auto &q : c) if (q.alive && q.home < 0) { int b = -1; for (size_t i = 0; i < p.size(); i++) if (p[i].used && p[i].type == S_HOME && p[i].settlement == q.settlement && n[i] < p[i].cap && (b < 0 || n[i] < n[b])) b = (int)i; if (b >= 0) { q.home = p[b].id; n[b]++; } }
		size_t m = c.size(); for (size_t i = 0; i < m; i++) { Citizen &q = c[i]; if (!q.alive || !q.female || !q.partner || q.age < 18 || q.age > 42 || q.mode != FREE) continue; int s = q.home >= 0 ? site(q.home) : -1; if (s < 0 || n[s] >= p[s].cap) continue; Town &w = town(q.settlement); if (w.stock[FOOD] < 10 || q.mood < .4f || rng.f() > .02f * births) continue;
			int pa = find(q.partner); if (pa < 0) continue; i32 mother = q.id, father = q.partner, home = q.home; int fam = q.family, st = q.settlement; float x = p[s].x, z = p[s].z; Citizen A = q, B = c[pa]; i32 id = add(st, x, z, 0, rng.f() < .5f, rng.n(64), fam); Citizen &k = c[find(id)]; k.mother = mother; k.father = father; k.home = home; for (int j = 0; j < TRAITS; j++) k.trait[j] = cl((rng.f() < .5f ? A.trait[j] : B.trait[j]) * .7f + k.trait[j] * .45f, -1, 1); k.belief = (A.belief + B.belief) * .4f; k.love = (A.love + B.love) * .35f; n[s]++; emit(E_BIRTH, id, mother, father); }
	}
	// Eine Erinnerung wird zur Legende, wenn viele sie kennen und einige davon nur vom Hörensagen.
	std::vector<i32> legends;
	void find_legends() {
		struct Know { i32 event, kind, all, hearsay; };
		std::vector<Know> known;
		int people = 0;
		for (const Citizen &q : c) {
			if (!q.alive) continue;
			people++;
			for (const Memory &m : q.mem) {
				if (m.strength < .08f) continue;
				auto it = std::find_if(known.begin(), known.end(), [&](const Know &k) { return k.event == m.event; });
				if (it == known.end()) it = known.insert(known.end(), {m.event, m.kind, 0, 0});
				it->all++;
				it->hearsay += m.hops > 0;
			}
		}
		for (const Know &k : known) {
			if (k.all < people * 2 / 5 || k.hearsay < std::max(4, people / 25)) continue;
			if (std::find(legends.begin(), legends.end(), k.event) != legends.end()) continue;
			legends.push_back(k.event);
			emit(E_LEGEND, k.event, k.kind, k.all);
		}
	}
	void run(float dt) {
		tick++; hour += dt / day_len * 24; if (hour >= 24) hour -= 24; if (dirty) { for (auto &a : field_age) a = -1; want.clear(); dirty = false; } computed = 0; if (solid_old && gn) find_solids(); for (int i = 0; i < 1 && !want.empty(); i++) { int f = want.front(); want.erase(want.begin()); compute(f); } if (!computed && !faded.empty()) refresh();
		if (gn) { cell_head.assign((size_t)gn * gn, -1); cell_next.assign(c.size() + 64, -1); for (size_t i = 0; i < c.size(); i++) if (c[i].alive && !c[i].inside && c[i].mode == FREE) { int k = cell(c[i].x, c[i].z); cell_next[i] = cell_head[k]; cell_head[k] = (i32)i; } }
		float r2 = fr * fr; for (size_t i = 0; i < c.size(); i++) { Citizen &q = c[i]; if (!q.alive || q.mode == HELD || q.mode == LOST) continue; float dx = q.x - fx, dz = q.z - fz; bool near = dx * dx + dz * dz < r2; if (!near && (tick + i) % 8) continue; q.px = q.x; q.pz = q.z; q.pyaw = facing(q); q.stamp = (i32)tick; q.every = near ? 1 : 8; step(q, near ? dt : dt * 8); }
		if (tick % 20 == 0) for (size_t s = 0; s < t.size(); s++) administrate((int)s); if (tick % 100 == 50) families(); if (tick % 200 == 0) find_legends();
	}

	// ------------------------------------------------------------------ Ausgabe
	int clip(const Citizen &q) const { return alias[wish(q) & 63]; }
	int wish(const Citizen &q) const {     // Reihenfolge der Bewegungen siehe assets/crowd/clips.json, Wünsche 16 bis 26 und ab 32 siehe crowd.gd
		if (!q.moving && gazing(q)) return q.pose;
		if (q.moving) return q.act == FLEE ? 26 : q.act == FIGHT || (q.act == PLAY && q.timer > 0) || trotting(q) ? 2 : q.carry > 0 ? 21 + std::min<int>(q.carry_kind, 2) : 1;
		if (q.act == FIGHT && q.gesture == 3) return 25; if (q.act == IDLE || q.act == FLEE || q.act == FIGHT) return q.gesture; if (q.act == SLEEP) return 12; if (q.site >= 0 && q.timer == 0) return 1;
		switch (q.act) {
			case WORK: if (q.job == HUNTER) return q.site >= 0 && p[q.site].type == S_HUNT ? (p[q.site].work > 0 ? 4 : 0) : 18; if (q.job == FISHER) return q.spot >> 20 & 1 ? (std::fmod(q.timer, 11.4f) < 7.6f ? 34 : 33) : q.timer < 2.1f ? 32 : 33; return q.job == WOODCUTTER ? 3 : q.job == SOLDIER ? 20 : q.job == FARMER ? 16 : q.job == PRIEST ? 19 : q.job == MASON ? 17 : 18;
			case BUILD: return 5; case PRAY: return 6; case SOCIAL: return q.talk > 0 ? (q.timer < 5 ? 15 : 7) : 0; case EAT: return 8; case PLAY: return (q.spot >> 20 & 3) ? 14 : 13;
			case CHORE: return (q.spot >> 20 & 3) == 0 ? 5 : (q.spot >> 20 & 3) == 1 ? 0 : 4; case FETCH: return 24;
		}
		return 0;
	}
	// Schreibt je sichtbarem Bewohner 16 Werte (Lage 3x4, dann Bewegung, Schrittphase, Aussehen, Bauart). kind 0 = nah, 1 = fern.
	// Bewegung = laufende + Restanteil der vorigen beim Übergang (0..1). Aussehen in 256 Stufen + Last (0 leer, 1 Nahrung, 2 Holz, 3 Stein).
	// Beruf + 16 * vorige Bewegung, +0,5 im Alter, +0,25 vom Nebelvolk, + Miene / 32. Die Grafikkarte rechnet mit halber Genauigkeit, größere Zahlen verlören die Nachkommastellen.
	// Miene für das Bild: 0 wie das Dorf, 1 Freude, 2 Furcht, 3 Hunger, 4 Staunen.
	static int mien(const Citizen &q) { return q.act == FLEE || q.fear > .55f ? 2 : gazing(q) ? 4 : q.hunger > .8f ? 3 : q.mood > .8f ? 1 : 0; }
	void render(std::vector<float> &o, float cx, float cz, float r0, float r1, int body) {
		float a = r0 * r0, b = r1 * r1; o.clear(); for (const Citizen &q : c) { if (!q.alive || q.inside || (q.mode != FREE && q.mode != LOST)) continue; float d = (q.x - cx) * (q.x - cx) + (q.z - cz) * (q.z - cz); if (d < a || d >= b) continue; int bd = q.age < 14 ? 2 : q.female; if (bd != body) continue;
			float k = q.every ? cl((tick - q.stamp + alpha) / q.every) : 1, X = q.px + (q.x - q.px) * k, Z = q.pz + (q.z - q.pz) * k; if (std::fabs(q.x - q.px) + std::fabs(q.z - q.pz) > 20) X = q.x, Z = q.z; float yaw = q.pyaw + (facing(q) - q.pyaw) * k;
			float s = scale(q), C = std::cos(yaw) * s, S = std::sin(yaw) * s, left = cl(1 - (q.since + (tick - q.stamp + alpha) * .1f) / BLEND, 0, q.shown < 32 ? .996f : .96f), ph = q.phase - q.dphase * (1 - k); ph -= std::floor(ph);   // im Stand bleibt die letzte Schrittphase stehen, sonst spränge das Bein beim Anhalten
			
			float v[16] = {C, 0, S, X, 0, s, 0, stand(X, Z), -S, 0, C, Z, (float)(q.shown & 63) + left, ph, (std::floor(std::min(q.look, .999f) * 256) + .5f) / 256 + (q.carry > 0 ? 1 + std::min<int>(q.carry_kind, 2) : 0), (float)(q.job + 16 * (q.before & 63)) + (q.age > 58 ? .5f : 0) + (q.family >= 64 ? .25f : 0) + mien(q) / 32.0f}; o.insert(o.end(), v, v + 16); }
	}
	i32 pick(float x, float z, float r) const { i32 b = 0; float bd = r * r; for (const Citizen &q : c) if (q.alive && !q.inside && (q.mode == FREE || q.mode == LOST)) { float d = (q.x - x) * (q.x - x) + (q.z - z) * (q.z - z); if (d < bd) { bd = d; b = q.id; } } return b; }
	void impact(std::vector<i32> &o, float x, float z, float r, float dmg) { for (Citizen &q : c) if (q.alive && !q.inside && q.mode == FREE) { float d = std::hypot(q.x - x, q.z - z); if (d < r) { q.health -= dmg * (1 - .5f * d / r); o.push_back(q.id); } } }
	void hash(u32 &x) const { x = 2166136261u; auto mix = [&](const void *d, size_t n) { const u8 *b = (const u8 *)d; for (size_t i = 0; i < n; i++) x = (x ^ b[i]) * 16777619u; }; for (const Citizen &q : c) if (q.alive) { mix(&q.id, 4); mix(&q.x, 8); mix(&q.hunger, 12); mix(&q.act, 1); } mix(t.data(), t.size() * sizeof(Town)); }

	// ------------------------------------------------------------------ Sichern
	struct Head { u32 magic; i32 version, citizen, place, town, nc, np, nt, nl, next_id, next_event; i64 tick; u64 rng; float hour; float pad; };
	void save(std::vector<u8> &o) const {
		// Füllbytes und Wegnummern gehören nicht zum Zustand und wären sonst zufällig.
		std::vector<Place> places(p); for (Place &q : places) q.field = -1, q.pad = 0;
		Head hd; memset(&hd, 0, sizeof hd); hd = Head{0x504D4F50, STATE_VERSION, (i32)sizeof(Citizen), (i32)sizeof(Place), (i32)sizeof(Town), (i32)c.size(), (i32)p.size(), (i32)t.size(), (i32)legends.size(), next_id, next_event, tick, rng.s, hour, 0}; { u8 *raw = (u8 *)&hd; const size_t end = offsetof(Head, next_event) + sizeof(hd.next_event); memset(raw + end, 0, offsetof(Head, tick) - end); } auto put = [&](const void *d, size_t n) { o.insert(o.end(), (const u8 *)d, (const u8 *)d + n); };
		put(&hd, sizeof hd); if (hd.nc) put(c.data(), c.size() * sizeof(Citizen)); if (hd.np) put(places.data(), places.size() * sizeof(Place)); if (hd.nt) put(t.data(), t.size() * sizeof(Town)); if (hd.nl) put(legends.data(), legends.size() * 4);
	}
	// Verwirft alle Richtungsfelder; sie entstehen bei Bedarf neu.
	void forget() { faded.clear(); fields.clear(); field_age.clear(); want.clear(); dirty = false; for (auto &s : p) s.field = -1; }
	static constexpr i32 EARLIER = offsetof(Citizen, react);   // Stände aus der Zeit vor dem Innehalten
	int load(const u8 *d, i64 n) {
		Head hd; if (n < (i64)sizeof hd) return 0; memcpy(&hd, d, sizeof hd); if (hd.magic != 0x504D4F50 || hd.version != STATE_VERSION || (hd.citizen != sizeof(Citizen) && hd.citizen != EARLIER) || hd.place != sizeof(Place) || (hd.town != sizeof(Town) && hd.town != sizeof(EarlierTown<9>) && hd.town != sizeof(EarlierTown<10>)) || hd.nc < 0 || hd.np < 0 || hd.nt < 0 || hd.nl < 0) return 0;
		i64 need = sizeof hd + (i64)hd.nc * hd.citizen + (i64)hd.np * sizeof(Place) + (i64)hd.nt * hd.town + (i64)hd.nl * 4; if (n != need || hd.next_id < 1 || hd.next_id > 100000000) return 0; const u8 *q = d + sizeof hd; auto get = [&](void *o, size_t k) { if (k) memcpy(o, q, k); q += k; };
		c.assign(hd.nc, Citizen{}); if (hd.citizen == sizeof(Citizen)) get(c.data(), c.size() * sizeof(Citizen)); else for (Citizen &a : c) get(&a, hd.citizen); p.resize(hd.np); get(p.data(), p.size() * sizeof(Place)); t.resize(hd.nt); if (hd.town == sizeof(Town)) get(t.data(), t.size() * sizeof(Town)); else if (hd.town == sizeof(EarlierTown<9>)) for (Town &a : t) { EarlierTown<9> e; get(&e, sizeof e); e.put(a); } else for (Town &a : t) { EarlierTown<10> e; get(&e, sizeof e); e.put(a); } legends.resize(hd.nl); get(legends.data(), legends.size() * 4);
		next_id = hd.next_id; next_event = hd.next_event; tick = hd.tick; rng.s = hd.rng; hour = hd.hour; slot.assign(next_id + 256, -1); fields.clear(); faded.clear(); field_age.clear(); want.clear(); events.clear(); solid_old = true; for (auto &s : p) { s.field = -1; if (s.settlement >= t.size()) return 0; }
		for (size_t i = 0; i < c.size(); i++) { Citizen &a = c[i]; if (!a.alive) continue; if (a.id < 1 || a.id >= next_id || a.site >= (i32)p.size() || a.site < -1 || a.settlement >= t.size() || a.job >= JOBS || a.act >= ACTS || a.carry_kind >= RESOURCES) { c.clear(); return 0; } slot[a.id] = (i32)i; } return 1;
	}
};
#define P (*(Population *)self)
#define FN [](void *self, const void *const *a, void *r)
using namespace gd;
const Method METHODS[] = {
	{"set_seed", NIL, 1, {INT}, FN { P.rng.s = (u64)ARG_L(0) * 2 + 1; for (int i = 0; i < 4; i++) P.rng.u(); }},
	{"set_clock", NIL, 2, {FLT, FLT}, FN { P.hour = ARG_F(0); P.day_len = std::max(10.0f, ARG_F(1)); }},
	{"set_rules", NIL, 2, {FLT, FLT}, FN { P.births = std::clamp(ARG_F(0), 0.0f, 20.0f); P.appetite = std::clamp(ARG_F(1), 0.0f, 10.0f); }},
	// Zuschläge einer Siedlung durch ihre Bauwerke, Reihenfolge wie enum Gift
	{"set_season", NIL, 3, {FLT, FLT, FLT}, FN { P.harvest = std::clamp(ARG_F(0), 0.0f, 10.0f); P.cold = std::clamp(ARG_F(1), 0.0f, 1.0f); P.fuel = std::clamp(ARG_F(2), 0.0f, 20.0f); }},
	{"set_gifts", NIL, 2, {INT, PFA}, FN { int s = ARG_I(0); if (s < 0 || s >= 64) return; const float *v = floats((void *)a[1]); i64 n = size(a[1], PFA); for (int i = 0; i < GIFTS; i++) P.gift[s][i] = i < n ? std::clamp(v[i], 0.0f, 10.0f) : 0; }},
	{"site_use", INT, 1, {INT}, FN { int k = P.site(ARG_I(0)); RET_I(k < 0 ? 0 : P.p[k].count); }},
	{"set_alpha", NIL, 1, {FLT}, FN { P.alpha = ARG_F(0); }},
	{"hour", FLT, 0, {}, FN { RET_F(P.hour); }},
	{"set_focus", NIL, 3, {FLT, FLT, FLT}, FN { P.fx = ARG_F(0); P.fz = ARG_F(1); P.fr = ARG_F(2); }},
	{"set_heights", NIL, 4, {INT, FLT, FLT, PFA}, FN { i64 n = ARG_L(0); if (n > 1 && size(a[3], PFA) >= n * n) P.set_heights((int)n, ARG_F(1), ARG_F(2), floats((void *)a[3])); }},
	{"set_water", NIL, 1, {PFA}, FN { if (P.hn && size(a[0], PFA) == (i64)P.hn * P.hn) P.set_water(floats((void *)a[0])); }},
	{"set_deck", NIL, 2, {INT, PFA}, FN { if (P.gn) P.set_deck(ARG_I(0), floats((void *)a[1]), size(a[1], PFA)); }},
	{"trail", PFA, 4, {FLT, FLT, FLT, FLT}, FN { std::vector<float> o; P.route(o, ARG_F(0), ARG_F(1), ARG_F(2), ARG_F(3), true); put_floats(r, o); }},
	{"patch_heights", NIL, 5, {INT, INT, INT, INT, PFA}, FN { if (P.hn && ARG_L(2) > 0 && ARG_L(3) > 0 && size(a[4], PFA) >= ARG_L(2) * ARG_L(3)) P.patch_heights(ARG_I(0), ARG_I(1), ARG_I(2), ARG_I(3), floats((void *)a[4])); }},
	{"mark_block", NIL, 4, {FLT, FLT, FLT, INT}, FN { if (P.gn) P.mark(P.block, ARG_F(0), ARG_F(1), ARG_F(2), ARG_I(3)); }},
	// Abnutzung des Bodens: Änderungen seit dem letzten Mal (Zelle, Stufe, ...), Zustand sichern und einspielen, eine Spur vorgeben.
	{"traces", PIA, 1, {INT}, FN { std::vector<i32> o; P.traces(o, ARG_I(0) != 0); resize(r, o.size(), PIA); if (!o.empty()) memcpy(ints(r), o.data(), o.size() * 4); }},
	{"keep_traces", PBA, 0, {}, FN { std::vector<u8> o; P.keep_traces(o); resize(r, o.size(), PBA); if (!o.empty()) memcpy(bytes(r), o.data(), o.size()); }},
	{"take_traces", NIL, 1, {PBA}, FN { if (P.gn) P.take_traces(bytes((void *)a[0]), size(a[0], PBA)); }},
	{"trace", NIL, 3, {FLT, FLT, INT}, FN { if (P.gn) { int k = P.turf(ARG_F(0), ARG_F(1)); P.wear[k] = (u16)std::max<int>(P.wear[k], std::clamp(ARG_I(2), 0, 65000)); P.traced = true; } }},
	{"mark_road", NIL, 4, {FLT, FLT, FLT, INT}, FN { if (P.gn) P.mark(P.road, ARG_F(0), ARG_F(1), ARG_F(2), ARG_I(3)); }},
	{"passable", INT, 2, {FLT, FLT}, FN { RET_I(P.gn ? P.cost[P.cell(ARG_F(0), ARG_F(1))] : 0); }},
	{"height", FLT, 2, {FLT, FLT}, FN { RET_F(P.ground(ARG_F(0), ARG_F(1))); }},
	// Begehbare Flächen eines Bauwerks: je sechs Werte x, z, Drehung, halbe Breite, halbe Tiefe, Oberkante. Leer entfernt sie.
	{"set_slabs", NIL, 2, {INT, PFA}, FN { P.slab.set(ARG_I(0), floats((void *)a[1]), size(a[1], PFA)); }},
	// Treppenstufen eines Wegs im selben Format, nur fürs Zeichnen; Nummer -1 räumt alle weg.
	{"set_treads", NIL, 2, {INT, PFA}, FN { if (ARG_I(0) < 0) { P.tread.all.clear(); P.tread.old = true; } else P.tread.set(ARG_I(0), floats((void *)a[1]), size(a[1], PFA)); }},
	{"stand", FLT, 2, {FLT, FLT}, FN { RET_F(P.stand(ARG_F(0), ARG_F(1))); }},
	// id, Art, x, z, Radius, Plätze, Arbeit bzw. Ertrag, Siedlung
	{"set_site", NIL, 8, {INT, INT, FLT, FLT, FLT, INT, FLT, INT}, FN { int k = P.site(ARG_I(0)); if (k < 0) { for (size_t i = 0; i < P.p.size(); i++) if (!P.p[i].used) { k = (int)i; break; } if (k < 0) { k = (int)P.p.size(); P.p.push_back({}); } P.p[k] = {}; P.p[k].field = -1; } Place &q = P.p[k]; if (q.used && q.field >= 0 && (q.x != ARG_F(2) || q.z != ARG_F(3))) P.field_age[q.field] = -1; q.id = ARG_I(0); q.used = 1; q.type = (u8)std::clamp(ARG_I(1), 0, (int)SITES - 1); q.x = ARG_F(2); q.z = ARG_F(3); q.r = ARG_F(4); q.cap = (i16)ARG_I(5); q.work = ARG_F(6); q.settlement = (u8)std::clamp(ARG_I(7), 0, 63); P.town(q.settlement); P.solid_old = true; }},
	{"set_moves", NIL, 2, {PFA, PIA}, FN { i64 n = size(a[0], PFA), m = size(a[1], PIA); for (i64 i = 0; i < 64; i++) { if (i < n) P.strides[i] = floats((void *)a[0])[i]; if (i < m) P.alias[i] = (u8)(ints((void *)a[1])[i] & 63); } }},
	{"face_site", NIL, 2, {INT, FLT}, FN { int k = P.site(ARG_I(0)); if (k >= 0) P.p[k].face = ARG_F(1); }},
	{"settle", NIL, 1, {INT}, FN { if (ARG_I(0) >= 0 && ARG_I(0) < (int)P.t.size()) P.settle(ARG_I(0)); }},
	// Siedlung gehört einem anderen Gott / greift eine Stätte an (0 = Frieden)
	{"set_foreign", NIL, 2, {INT, INT}, FN { if (ARG_I(0) >= 0 && ARG_I(0) < 64) P.town(ARG_I(0)).foreign = ARG_I(1); }},
	{"set_target", NIL, 2, {INT, INT}, FN { if (ARG_I(0) < 0 || ARG_I(0) >= 64) return; P.town(ARG_I(0)).target = ARG_I(1); for (Citizen &q : P.c) if (q.alive && q.settlement == ARG_I(0) && q.job == SOLDIER && q.mode == FREE) { P.leave(q); q.act = IDLE; q.timer = P.rng.in(.2f, 3); } }},
	// Zieht Bewohner ein (n > 0) oder entlässt sie (n < 0); liefert die Zahl der Betroffenen.
	{"draft", INT, 2, {INT, INT}, FN { int n = ARG_I(1), done = 0; for (int pass = 0; pass < 2; pass++) for (Citizen &q : P.c) { if (done >= std::abs(n)) break; if (!q.alive || q.settlement != ARG_I(0) || q.age < 16 || q.age > 58) continue; if (n > 0 && q.job != SOLDIER && (pass || q.trait[COURAGE] > .15f)) { q.job = SOLDIER; q.carry = 0; done++; } else if (n < 0 && q.job == SOLDIER) { q.job = NONE; if (q.act == FIGHT) { P.leave(q); q.act = IDLE; q.timer = 1; } done++; } } RET_I(done); }},
	// Alle Bewohner einer Siedlung wechseln zu einer anderen Gesinnung: Glaube und Liebe setzen
	{"sway", NIL, 3, {INT, FLT, FLT}, FN { for (Citizen &q : P.c) if (q.alive && q.settlement == ARG_I(0)) { q.belief = cl(q.belief + ARG_F(1), .02f); q.love = cl(q.love + ARG_F(2), -1, 1); } }},
	{"has_site", INT, 1, {INT}, FN { RET_I(P.site(ARG_I(0)) >= 0); }},
	{"rally", INT, 3, {INT, FLT, INT}, FN { int k = P.site(ARG_I(0)); RET_I(k < 0 ? 0 : P.rally(k, ARG_F(1), ARG_I(2))); }},
	{"brawl", PFA, 2, {INT, FLT}, FN { float o[3] = {0, 0, 0}; int k = P.site(ARG_I(0)); if (k >= 0) P.brawl(k, ARG_F(1), o); put_floats(r, std::vector<float>(o, o + 3)); }},
	// Jagd: wer am Platz angekommen ist, den Platz versetzen, jemandem Beute aufladen, eine Gebärde zeigen
	{"crew", PIA, 1, {INT}, FN { std::vector<i32> o; int k = P.site(ARG_I(0)); if (k >= 0) for (const Citizen &q : P.c) if (q.alive && q.site == k && q.act == WORK && q.timer > 0) o.push_back(q.id); put_ints(r, o); }},
	{"move_site", NIL, 3, {INT, FLT, FLT}, FN { int k = P.site(ARG_I(0)); if (k < 0) return; Place &s = P.p[k]; s.x = ARG_F(1); s.z = ARG_F(2); if (s.field >= 0) P.field_age[s.field] = -1; for (Citizen &q : P.c) if (q.alive && q.site == k) { q.timer = 0; q.spot = P.rng.u(); } }},
	{"burden", INT, 3, {INT, INT, FLT}, FN { int k = P.find(ARG_I(0)), to = -1; if (k >= 0 && P.c[k].mode == FREE && ARG_I(1) >= 0 && ARG_I(1) < RESOURCES) to = P.nearest(P.c[k], S_STORE, false); if (to >= 0) { P.c[k].carry_kind = (u8)ARG_I(1); P.c[k].carry = ARG_F(2); P.go_to(P.c[k], to, HAUL); } RET_I(to >= 0); }},
	{"pose", NIL, 4, {INT, INT, FLT, FLT}, FN { int k = P.find(ARG_I(0)); if (k >= 0) { Citizen &q = P.c[k]; q.pose = ARG_I(1) & 31; q.face = ARG_F(2); q.show = q.react = ARG_F(3); } }},
	{"disband", NIL, 2, {INT, INT}, FN { int k = P.site(ARG_I(0)); if (k >= 0) P.disband(k, ARG_I(1) != 0); }},
	{"remove_site", NIL, 1, {INT}, FN { int k = P.site(ARG_I(0)); if (k < 0) return; for (Citizen &q : P.c) if (q.alive) { if (q.home == ARG_I(0)) q.home = -1; if (q.site == k) { P.leave(q); q.act = IDLE; q.timer = .5f; } } P.p[k].used = 0; P.p[k].count = 0; P.solid_old = true; }},
	// Gibt jemandem einen Beruf und schickt ihn gleich an diesen Platz.
	{"employ", NIL, 3, {INT, INT, INT}, FN { int i = P.find(ARG_I(0)), k = P.site(ARG_I(2)); if (i < 0 || k < 0 || ARG_I(1) < 0 || ARG_I(1) >= JOBS) return; P.c[i].job = (u8)ARG_I(1); P.go_to(P.c[i], k, WORK); }},
	{"set_work", NIL, 2, {INT, FLT}, FN { int k = P.site(ARG_I(0)); if (k >= 0) P.p[k].work = ARG_F(1); }},
	{"site_work", FLT, 1, {INT}, FN { int k = P.site(ARG_I(0)); RET_F(k < 0 ? -1 : P.p[k].work); }},
	{"add", INT, 7, {INT, FLT, FLT, FLT, INT, INT, INT}, FN { RET_I(P.add(std::clamp(ARG_I(0), 0, 63), ARG_F(1), ARG_F(2), ARG_F(3), ARG_I(4), ARG_I(5), ARG_I(6))); }},
	{"kin", NIL, 3, {INT, INT, INT}, FN { int k = P.find(ARG_I(0)); if (k >= 0) { P.c[k].mother = ARG_I(1); P.c[k].father = ARG_I(2); } }},
	{"marry", NIL, 2, {INT, INT}, FN { int x = P.find(ARG_I(0)), y = P.find(ARG_I(1)); if (x >= 0 && y >= 0) { P.c[x].partner = ARG_I(1); P.c[y].partner = ARG_I(0); P.bond(P.c[x], ARG_I(1), .7f); P.bond(P.c[y], ARG_I(0), .7f); } }},
	{"set_home", NIL, 2, {INT, INT}, FN { int k = P.find(ARG_I(0)); if (k >= 0) P.c[k].home = ARG_I(1); }},
	{"forget_ways", NIL, 0, {}, FN { P.forget(); }},
	// Bebauung und Straßen des Wegrasters
	{"ways", PBA, 0, {}, FN { std::vector<u8> o(P.block); o.insert(o.end(), P.road.begin(), P.road.end()); resize(r, o.size(), PBA); memcpy(bytes(r), o.data(), o.size()); }},
	{"set_ways", NIL, 1, {PBA}, FN { size_t n = (size_t)P.gn * P.gn; if (!n || size(a[0], PBA) != (i64)n * 2) return; const u8 *q = bytes((void *)a[0]); if (!memcmp(q, P.block.data(), n) && !memcmp(q + n, P.road.data(), n)) return; P.block.assign(q, q + n); P.road.assign(q + n, q + 2 * n); P.grid_cost(0, 0, P.gn - 1, P.gn - 1); }},
	{"run", NIL, 1, {FLT}, FN { P.run(ARG_F(0)); }},
	{"count", INT, 0, {}, FN { i64 n = 0; for (auto &q : P.c) n += q.alive; RET_I(n); }},
	{"take_events", PIA, 0, {}, FN { put_ints(r, P.events); P.events.clear(); }},
	{"witness", INT, 7, {INT, FLT, FLT, FLT, FLT, FLT, FLT}, FN { RET_I(P.witness(ARG_I(0), ARG_F(1), ARG_F(2), std::max(.1f, ARG_F(3)), ARG_F(4), ARG_F(5), ARG_F(6))); }},
	{"stock", PFA, 1, {INT}, FN { std::vector<float> o(RESOURCES); if (ARG_I(0) >= 0 && ARG_I(0) < (int)P.t.size()) for (int i = 0; i < RESOURCES; i++) o[i] = P.t[ARG_I(0)].stock[i]; put_floats(r, o); }},
	{"add_stock", NIL, 3, {INT, INT, FLT}, FN { if (ARG_I(0) >= 0 && ARG_I(0) < 64 && ARG_I(1) >= 0 && ARG_I(1) < RESOURCES) { float &v = P.town(ARG_I(0)).stock[ARG_I(1)]; v = std::max(0.0f, v + ARG_F(2)); } }},
	{"set_priority", NIL, 3, {INT, INT, FLT}, FN { if (ARG_I(0) >= 0 && ARG_I(0) < 64 && ARG_I(1) > 0 && ARG_I(1) < JOBS && ARG_I(1) != CHILD && ARG_I(1) != SOLDIER) P.town(ARG_I(0)).want[ARG_I(1)] = std::clamp(ARG_F(2), 0.0f, 4.0f); }},
	{"take_belief", FLT, 1, {INT}, FN { float v = 0; if (ARG_I(0) >= 0 && ARG_I(0) < (int)P.t.size()) { v = P.t[ARG_I(0)].belief; P.t[ARG_I(0)].belief = 0; } RET_F(v); }},
	{"render", PFA, 5, {FLT, FLT, FLT, FLT, INT}, FN { std::vector<float> o; P.render(o, ARG_F(0), ARG_F(1), ARG_F(2), ARG_F(3), ARG_I(4)); put_floats(r, o); }},
	{"pick", INT, 3, {FLT, FLT, FLT}, FN { RET_I(P.pick(ARG_F(0), ARG_F(1), ARG_F(2))); }},
	{"hold", INT, 1, {INT}, FN { int k = P.find(ARG_I(0)); if (k >= 0) { P.leave(P.c[k]); P.c[k].mode = HELD; P.c[k].act = IDLE; } RET_I(k >= 0); }},
	{"strand", INT, 3, {INT, FLT, FLT}, FN { int k = P.find(ARG_I(0)); if (k >= 0) { Citizen &q = P.c[k]; P.leave(q); q.mode = LOST; q.act = IDLE; q.moving = 0; q.inside = 0; q.gesture = 10; q.x = q.px = ARG_F(1); q.z = q.pz = ARG_F(2); } RET_I(k >= 0); }},
	{"release", NIL, 5, {INT, FLT, FLT, FLT, FLT}, FN { int k = P.find(ARG_I(0)); if (k < 0) return; Citizen &q = P.c[k]; q.mode = FREE; q.x = q.px = ARG_F(1); q.z = q.pz = ARG_F(2); q.act = IDLE; q.timer = 1.5f + ARG_F(4) * 3; q.health -= ARG_F(3); q.fear = cl(q.fear + ARG_F(4) * .5f * (1 - .4f * q.trait[COURAGE])); q.belief = cl(q.belief + .25f); q.love = cl(q.love - ARG_F(3) * .8f, -1, 1); if (q.health <= 0) P.die(q, C_WOUND); }},
	{"impact", PIA, 4, {FLT, FLT, FLT, FLT}, FN { std::vector<i32> o; P.impact(o, ARG_F(0), ARG_F(1), ARG_F(2), ARG_F(3)); put_ints(r, o); }},
	{"move", INT, 2, {INT, INT}, FN { RET_I(P.relocate(ARG_I(0), std::clamp(ARG_I(1), 0, 63))); }},
	{"restless", INT, 1, {INT}, FN { RET_I(P.restless(ARG_I(0))); }},
	{"route", PFA, 4, {FLT, FLT, FLT, FLT}, FN { std::vector<float> o; P.route(o, ARG_F(0), ARG_F(1), ARG_F(2), ARG_F(3)); put_floats(r, o); }},
	// Eine Krankheit oder Rauferei trifft bis zu n Erwachsene; sterben kann daran niemand.
	{"ail", INT, 3, {INT, INT, FLT}, FN { std::vector<int> k; for (size_t i = 0; i < P.c.size(); i++) if (P.c[i].alive && P.c[i].mode == FREE && P.c[i].settlement == ARG_I(0) && P.c[i].age >= 16) k.push_back((int)i); int n = 0; while (n < ARG_I(1) && !k.empty()) { int e = P.rng.n((int)k.size()); Citizen &q = P.c[k[e]]; q.health = std::max(std::min(q.health, .2f), q.health - ARG_F(2)); k.erase(k.begin() + e); n++; } RET_I(n); }},
	{"hearten", NIL, 2, {INT, FLT}, FN { for (Citizen &q : P.c) if (q.alive && q.settlement == ARG_I(0)) q.trait[COURAGE] = cl(q.trait[COURAGE] + ARG_F(1), -1, 1); }},
	// Jemand zieht für immer fort, ohne zu sterben.
	{"banish", INT, 1, {INT}, FN { int k = P.find(ARG_I(0)); if (k >= 0) { Citizen &q = P.c[k]; P.leave(q); q.alive = 0; P.slot[q.id] = -1; for (Citizen &o : P.c) if (o.alive && o.partner == q.id) o.partner = 0; } RET_I(k >= 0); }},
	{"heal", INT, 4, {FLT, FLT, FLT, FLT}, FN { i64 n = 0; for (Citizen &q : P.c) if (q.alive && std::hypot(q.x - ARG_F(0), q.z - ARG_F(1)) < ARG_F(2) && q.health < 1) { q.health = std::min(1.0f, q.health + ARG_F(3)); n++; } RET_I(n); }},
	{"ids", PIA, 0, {}, FN { std::vector<i32> o; for (auto &q : P.c) if (q.alive) o.push_back(q.id); put_ints(r, o); }},
	// Ganzzahlen: Vorname, Familie, weiblich, Beruf, Tun, Partner, Mutter, Vater, Heim, Gespräch, Siedlung, drinnen, Zustand
	{"info_i", PIA, 1, {INT}, FN { std::vector<i32> o; int k = P.find(ARG_I(0)); if (k >= 0) { const Citizen &q = P.c[k]; o = {q.first, q.family, q.female, q.job, q.act, q.partner, q.mother, q.father, q.home, q.talk, q.settlement, q.inside, q.mode}; } put_ints(r, o); }},
	// Kommazahlen: x, y, z, Alter, Hunger, Kraft, Geselligkeit, Gesundheit, Laune, Liebe, Furcht, Glaube, 6 Wesenszüge, 11 Bewertungen
	{"info_f", PFA, 1, {INT}, FN { std::vector<float> o; int k = P.find(ARG_I(0)); if (k >= 0) { const Citizen &q = P.c[k]; o = {q.x, P.ground(q.x, q.z), q.z, q.age, q.hunger, q.energy, q.social, q.health, q.mood, q.love, q.fear, q.belief}; o.insert(o.end(), q.trait, q.trait + TRAITS); o.insert(o.end(), q.score, q.score + ACTS); } put_floats(r, o); }},
	{"look", FLT, 1, {INT}, FN { int k = P.find(ARG_I(0)); RET_F(k < 0 ? 0 : P.c[k].look); }},
	{"memories", PFA, 1, {INT}, FN { std::vector<float> o; int k = P.find(ARG_I(0)); if (k >= 0) for (auto &m : P.c[k].mem) if (m.strength > .02f) { o.push_back(m.kind); o.push_back((float)m.event); o.push_back(m.hops); o.push_back(m.valence); o.push_back(m.strength); } put_floats(r, o); }},
	{"bonds", PFA, 1, {INT}, FN { std::vector<float> o; int k = P.find(ARG_I(0)); if (k >= 0) for (auto &m : P.c[k].bond) if (m.other) { o.push_back((float)m.other); o.push_back(m.affinity); } put_floats(r, o); }},
	// Mittelwerte einer Siedlung: Zahl, Laune, Hunger, Liebe, Furcht, Glaube, Obdachlose, Kinder
	{"summary", PFA, 1, {INT}, FN { std::vector<float> o(8); for (auto &q : P.c) if (q.alive && q.settlement == ARG_I(0)) { o[0]++; o[1] += q.mood; o[2] += q.hunger; o[3] += q.love; o[4] += q.fear; o[5] += q.belief; o[6] += q.home < 0; o[7] += q.age < 14; } if (o[0] > 0) for (int i = 1; i < 6; i++) o[i] /= o[0]; put_floats(r, o); }},
	{"jobs", PIA, 1, {INT}, FN { std::vector<i32> o(JOBS); for (auto &q : P.c) if (q.alive && q.settlement == ARG_I(0)) o[q.job]++; put_ints(r, o); }},
	{"hash", INT, 0, {}, FN { u32 x; P.hash(x); RET_I(x); }},
	{"save", PBA, 0, {}, FN { std::vector<u8> o; P.save(o); resize(r, o.size(), PBA); memcpy(bytes(r), o.data(), o.size()); }},
	{"load", INT, 1, {PBA}, FN { i64 n = size(a[0], PBA); RET_I(n > 0 ? P.load(bytes((void *)a[0]), n) : 0); }},
};
}
extern const gd::ClassDef POPULATION_CLASS;
const gd::ClassDef POPULATION_CLASS = {"OmgPopulation", []() -> void * { return new Population(); }, [](void *p) { delete (Population *)p; }, METHODS, (int)(sizeof METHODS / sizeof METHODS[0])};
