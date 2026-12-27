// Anmeldung aller nativen Klassen bei Godot.
#include "gd.h"

namespace gd {
static GDExtensionInterfaceGetProcAddress proc; static GDExtensionClassLibraryPtr lib;
static GDExtensionInterfaceStringNameNewWithLatin1Chars sn_new;
static GDExtensionInterfaceClassdbConstructObject3 construct;
static GDExtensionInterfaceObjectSetInstance set_instance;
static GDExtensionInterfacePackedByteArrayOperatorIndex b_at;
static GDExtensionInterfacePackedInt32ArrayOperatorIndex i_at;
static GDExtensionInterfacePackedFloat32ArrayOperatorIndex f_at;
static GDExtensionVariantFromTypeConstructorFunc from_t[40];
static GDExtensionTypeFromVariantConstructorFunc to_t[40];
static GDExtensionPtrConstructor ctor[40]; static GDExtensionPtrDestructor dtor[40];
static GDExtensionPtrBuiltInMethod m_resize[40], m_size[40];

struct SN { void *p = nullptr; SN(const char *s) { sn_new(&p, s, 0); } };
static SN *empty; static void *estr = nullptr;
static bool packed(int t) { return t == PBA || t == PIA || t == PFA; }

i64 size(const void *x, int t) { i64 r = 0; m_size[t]((void *)x, nullptr, &r, 0); return r; }
void resize(void *x, i64 n, int t) { i64 r = 0; const void *ar[1] = {&n}; m_resize[t](x, ar, &r, 1); }
u8 *bytes(void *x) { return b_at(x, 0); }
i32 *ints(void *x) { return i_at(x, 0); }
float *floats(void *x) { return f_at(x, 0); }

static void ptrcall(void *ud, GDExtensionClassInstancePtr inst, const GDExtensionConstTypePtr *args, GDExtensionTypePtr ret) {
	i64 dummy[2]; ((const Method *)ud)->f(inst, args, ret ? ret : dummy);
}
static void call(void *ud, GDExtensionClassInstancePtr inst, const GDExtensionConstVariantPtr *args, GDExtensionInt argc, GDExtensionVariantPtr ret, GDExtensionCallError *err) {
	const Method &m = *(const Method *)ud;
	if (argc != m.argc) { err->error = argc < m.argc ? GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS : GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS; err->expected = m.argc; return; }
	i64 st[10][2]; const void *ptr[10];
	for (int i = 0; i < m.argc; i++) { memset(st[i], 0, 16); to_t[m.at[i]](st[i], (GDExtensionVariantPtr)args[i]); ptr[i] = st[i]; }
	i64 rv[2] = {0, 0}; if (packed(m.ret)) ctor[m.ret](rv, nullptr);
	m.f(inst, ptr, rv);
	if (m.ret != NIL) from_t[m.ret](ret, rv);
	if (packed(m.ret)) dtor[m.ret](rv);
	for (int i = 0; i < m.argc; i++) if (packed(m.at[i])) dtor[m.at[i]](st[i]);
	err->error = GDEXTENSION_CALL_OK;
}

struct Live { const ClassDef *def; SN *name, *parent; };
static std::vector<Live *> live;
static GDExtensionObjectPtr create(void *ud, GDExtensionBool) { Live *l = (Live *)ud; GDExtensionObjectPtr o = construct(&l->parent->p); set_instance(o, &l->name->p, l->def->make()); return o; }
static void destroy(void *ud, GDExtensionClassInstancePtr p) { ((Live *)ud)->def->drop(p); }

static void init(void *, GDExtensionInitializationLevel lv) {
	if (lv != GDEXTENSION_INITIALIZATION_SCENE) return;
	auto from = (GDExtensionInterfaceGetVariantFromTypeConstructor)proc("get_variant_from_type_constructor");
	auto to = (GDExtensionInterfaceGetVariantToTypeConstructor)proc("get_variant_to_type_constructor");
	auto gc = (GDExtensionInterfaceVariantGetPtrConstructor)proc("variant_get_ptr_constructor");
	auto gdt = (GDExtensionInterfaceVariantGetPtrDestructor)proc("variant_get_ptr_destructor");
	auto gm = (GDExtensionInterfaceVariantGetPtrBuiltinMethod)proc("variant_get_ptr_builtin_method");
	SN rz("resize"), si("size");
	for (int t : {(int)INT, (int)FLT, (int)PBA, (int)PIA, (int)PFA}) {
		from_t[t] = from((GDExtensionVariantType)t); to_t[t] = to((GDExtensionVariantType)t);
		if (!packed(t)) continue;
		ctor[t] = gc((GDExtensionVariantType)t, 0); dtor[t] = gdt((GDExtensionVariantType)t);
		m_resize[t] = gm((GDExtensionVariantType)t, &rz.p, 848867239); m_size[t] = gm((GDExtensionVariantType)t, &si.p, 3173160232);
	}
	empty = new SN(""); gc(GDEXTENSION_VARIANT_TYPE_STRING, 0)(&estr, nullptr);
	auto reg_class = (GDExtensionInterfaceClassdbRegisterExtensionClass6)proc("classdb_register_extension_class6");
	auto reg = (GDExtensionInterfaceClassdbRegisterExtensionClassMethod)proc("classdb_register_extension_class_method");
	for (int c = 0; c < CLASS_COUNT; c++) {
		Live *l = new Live{CLASSES[c], new SN(CLASSES[c]->name), new SN("RefCounted")}; live.push_back(l);
		GDExtensionClassCreationInfo6 ci; memset(&ci, 0, sizeof ci); ci.is_exposed = 1; ci.create_instance_func = create; ci.free_instance_func = destroy; ci.class_userdata = l;
		reg_class(lib, &l->name->p, &l->parent->p, &ci);
		for (int k = 0; k < l->def->count; k++) {
			const Method &m = l->def->methods[k]; SN nm(m.name); GDExtensionPropertyInfo pi[10], ri; GDExtensionClassMethodArgumentMetadata md[10];
			auto fill = [&](GDExtensionPropertyInfo &p, int t, SN *n) { memset(&p, 0, sizeof p); p.type = (GDExtensionVariantType)t; p.name = &n->p; p.class_name = &empty->p; p.hint_string = &estr; p.usage = 6; };
			for (int i = 0; i < m.argc; i++) { char b[4] = {'a', (char)('0' + i), 0}; fill(pi[i], m.at[i], new SN(b)); md[i] = GDEXTENSION_METHOD_ARGUMENT_METADATA_NONE; }
			fill(ri, m.ret, empty);
			GDExtensionClassMethodInfo mi; memset(&mi, 0, sizeof mi); mi.name = &nm.p; mi.method_userdata = (void *)&m; mi.call_func = call; mi.ptrcall_func = ptrcall; mi.method_flags = GDEXTENSION_METHOD_FLAGS_DEFAULT;
			mi.has_return_value = m.ret != NIL; mi.return_value_info = &ri; mi.argument_count = m.argc; mi.arguments_info = pi; mi.arguments_metadata = md;
			reg(lib, &l->name->p, &mi);
		}
	}
}
static void deinit(void *, GDExtensionInitializationLevel lv) {
	if (lv != GDEXTENSION_INITIALIZATION_SCENE) return;
	auto un = (GDExtensionInterfaceClassdbUnregisterExtensionClass)proc("classdb_unregister_extension_class");
	for (Live *l : live) un(lib, &l->name->p);
}
}

#ifdef _WIN32
#define EXPORT extern "C" __declspec(dllexport)
#else
#define EXPORT extern "C" __attribute__((visibility("default")))
#endif
EXPORT GDExtensionBool omg_init(GDExtensionInterfaceGetProcAddress p, GDExtensionClassLibraryPtr l, GDExtensionInitialization *r) {
	gd::proc = p; gd::lib = l;
	gd::sn_new = (GDExtensionInterfaceStringNameNewWithLatin1Chars)p("string_name_new_with_latin1_chars");
	gd::construct = (GDExtensionInterfaceClassdbConstructObject3)p("classdb_construct_object3");
	gd::set_instance = (GDExtensionInterfaceObjectSetInstance)p("object_set_instance");
	gd::b_at = (GDExtensionInterfacePackedByteArrayOperatorIndex)p("packed_byte_array_operator_index");
	gd::i_at = (GDExtensionInterfacePackedInt32ArrayOperatorIndex)p("packed_int32_array_operator_index");
	gd::f_at = (GDExtensionInterfacePackedFloat32ArrayOperatorIndex)p("packed_float32_array_operator_index");
	r->initialize = gd::init; r->deinitialize = gd::deinit; r->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE; r->userdata = nullptr;
	return 1;
}

extern const gd::ClassDef POPULATION_CLASS, WORLDGEN_CLASS;
const gd::ClassDef *gd::CLASSES[] = {&POPULATION_CLASS, &WORLDGEN_CLASS};
const int gd::CLASS_COUNT = 2;
