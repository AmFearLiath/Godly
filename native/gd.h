// Schlanke Anbindung an Godot über die C-Schnittstelle, ohne godot-cpp und ohne SCons.
//
// Eine Klasse wird über eine Tabelle von `gd::Method` angemeldet. Unterstützt werden
// int, float, PackedByteArray, PackedInt32Array und PackedFloat32Array.
#pragma once
#include <cstdint>
#include <cstring>
#include <vector>
#include "gdextension_interface.h"

typedef int8_t i8; typedef uint8_t u8; typedef int16_t i16; typedef uint16_t u16;
typedef int32_t i32; typedef uint32_t u32; typedef int64_t i64; typedef uint64_t u64;

namespace gd {
enum Type { NIL = 0, INT = GDEXTENSION_VARIANT_TYPE_INT, FLT = GDEXTENSION_VARIANT_TYPE_FLOAT,
	PBA = GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY, PIA = GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY,
	PFA = GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY };

typedef void (*Fn)(void *self, const void *const *a, void *r);
struct Method { const char *name; int ret; int argc; int at[10]; Fn f; };

i64 size(const void *array, int type);
void resize(void *array, i64 n, int type);
u8 *bytes(void *array);
i32 *ints(void *array);
float *floats(void *array);

template <class V> void put_ints(void *r, const V &v) { resize(r, (i64)v.size(), PIA); if (!v.empty()) memcpy(ints(r), v.data(), v.size() * 4); }
template <class V> void put_floats(void *r, const V &v) { resize(r, (i64)v.size(), PFA); if (!v.empty()) memcpy(floats(r), v.data(), v.size() * 4); }

struct ClassDef { const char *name; void *(*make)(); void (*drop)(void *); const Method *methods; int count; };
/// Jede Quelldatei liefert ihre Klassen über eine solche Funktion, siehe init.cpp.
extern const ClassDef *CLASSES[]; extern const int CLASS_COUNT;
}

#define ARG_I(j) ((int)*(const i64 *)a[j])
#define ARG_L(j) (*(const i64 *)a[j])
#define ARG_F(j) ((float)*(const double *)a[j])
#define RET_I(v) (*(i64 *)r = (i64)(v))
#define RET_F(v) (*(double *)r = (double)(v))
