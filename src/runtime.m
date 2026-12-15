#include "runtime.h"

#include <pthread.h>
#include <objc/runtime.h>

static zend_object_handlers mindbrix_handlers;

static zend_object *mindbrix_create_object(zend_class_entry *ce)
{
	mindbrix_object *intern = zend_object_alloc(sizeof(mindbrix_object), ce);

	zend_object_std_init(&intern->std, ce);
	object_properties_init(&intern->std, ce);
	intern->std.handlers = &mindbrix_handlers;

	return &intern->std;
}

static void mindbrix_free_object(zend_object *object)
{
	mindbrix_object *intern = mindbrix_object_from(object);

	if (intern->ptr != nil) {
		zend_hash_index_del(&MINDBRIX_G(boxes), (zend_ulong) (uintptr_t) intern->ptr);

		@autoreleasepool {
			[intern->ptr release];
		}

		intern->ptr = nil;
	}

	zend_object_std_dtor(object);
}

void mindbrix_object_setup(zend_class_entry *ce)
{
	static bool handlers_ready = false;

	if (!handlers_ready) {
		memcpy(&mindbrix_handlers, zend_get_std_object_handlers(), sizeof(zend_object_handlers));
		mindbrix_handlers.offset = XtOffsetOf(mindbrix_object, std);
		mindbrix_handlers.free_obj = mindbrix_free_object;
		mindbrix_handlers.clone_obj = NULL;
		mindbrix_handlers.compare = zend_objects_not_comparable;
		handlers_ready = true;
	}

	ce->create_object = mindbrix_create_object;
	ce->default_object_handlers = &mindbrix_handlers;
	ce->ce_flags |= ZEND_ACC_NOT_SERIALIZABLE;
}

static bool mindbrix_box_existing(zval *rv, id obj)
{
	zend_object *existing = zend_hash_index_find_ptr(&MINDBRIX_G(boxes), (zend_ulong) (uintptr_t) obj);

	if (existing == NULL) {
		return false;
	}

	ZVAL_OBJ_COPY(rv, existing);
	return true;
}

static void mindbrix_box_new(zval *rv, id retained, zend_class_entry *ce)
{
	object_init_ex(rv, ce);
	mindbrix_object_from(Z_OBJ_P(rv))->ptr = retained;
	zend_hash_index_add_new_ptr(&MINDBRIX_G(boxes), (zend_ulong) (uintptr_t) retained, Z_OBJ_P(rv));
}

void mindbrix_box(zval *rv, id obj, zend_class_entry *ce)
{
	if (obj == nil) {
		ZVAL_NULL(rv);
		return;
	}

	if (mindbrix_box_existing(rv, obj)) {
		return;
	}

	mindbrix_box_new(rv, [obj retain], ce);
}

void mindbrix_box_owned(zval *rv, id obj, zend_class_entry *ce)
{
	if (obj == nil) {
		ZVAL_NULL(rv);
		return;
	}

	if (mindbrix_box_existing(rv, obj)) {
		@autoreleasepool {
			[obj release];
		}
		return;
	}

	mindbrix_box_new(rv, obj, ce);
}

void mindbrix_throw_nsexception(NSException *exception)
{
	if (EG(exception) != NULL) {
		return;
	}

	zend_throw_exception_ex(mindbrix_ce_MindbrixException, 0, "%s: %s",
		[[exception name] UTF8String] ?: "NSException",
		[[exception reason] UTF8String] ?: "(no reason)");
}

void mindbrix_pointer(INTERNAL_FUNCTION_PARAMETERS)
{
	ZEND_PARSE_PARAMETERS_NONE();

	RETURN_LONG((zend_long) (uintptr_t) THIS_ID);
}

void mindbrix_from_pointer(INTERNAL_FUNCTION_PARAMETERS)
{
	zend_long pointer;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_LONG(pointer)
	ZEND_PARSE_PARAMETERS_END();

	/* The address is trusted to hold the called class's native object; 0 is nil, which boxes as null. */
	MINDBRIX_BEGIN
		mindbrix_box(return_value, (id) (uintptr_t) pointer, zend_get_called_scope(execute_data));
	MINDBRIX_END
}

void mindbrix_return_rect(zval *rv, CGRect r)
{
	array_init_size(rv, 4);
	add_next_index_double(rv, r.origin.x);
	add_next_index_double(rv, r.origin.y);
	add_next_index_double(rv, r.size.width);
	add_next_index_double(rv, r.size.height);
}

void mindbrix_return_transform(zval *rv, CGAffineTransform t)
{
	array_init_size(rv, 6);
	add_next_index_double(rv, t.a);
	add_next_index_double(rv, t.b);
	add_next_index_double(rv, t.c);
	add_next_index_double(rv, t.d);
	add_next_index_double(rv, t.tx);
	add_next_index_double(rv, t.ty);
}

/*
 * Geometry Rasterizer subdivides must be finite. Its curve writers count subdivisions in a float
 * (GeometryWriter::Cubic and ::Quadratic, looping while (--count)); INF or NaN geometry makes a
 * count that never reaches 0, so the display drawing it never returns and memory grows until the
 * process is killed. lib/Rasterizer carries a fix for the loop (.okf/architecture/safety.md, "Curve subdivision");
 * the binding also refuses non-finite geometry, so it holds against an unpatched Rasterizer.
 * Clip rects are not checked: CGRectNull (infinite origin) is how a caller asks for no clip.
 */
bool mindbrix_finite(uint32_t arg_num, double v)
{
	if (isfinite(v)) {
		return true;
	}
	zend_argument_value_error(arg_num, "must be finite");
	return false;
}

bool mindbrix_finite_rect(uint32_t arg_num, CGRect r)
{
	if (isfinite(r.origin.x) && isfinite(r.origin.y) && isfinite(r.size.width) && isfinite(r.size.height)) {
		return true;
	}
	zend_argument_value_error(arg_num, "must be finite");
	return false;
}

bool mindbrix_finite_transform(uint32_t arg_num, CGAffineTransform t)
{
	if (isfinite(t.a) && isfinite(t.b) && isfinite(t.c) && isfinite(t.d) && isfinite(t.tx) && isfinite(t.ty)) {
		return true;
	}
	zend_argument_value_error(arg_num, "must be finite");
	return false;
}

/*
 * A CF object at an address another extension answered. The address is trusted to hold a CF object
 * (as every fromPointer() trusts it); 0 and an object of another CF type are refused, since Rasterizer
 * would read either as the type it wants.
 */
CFTypeRef mindbrix_cf_from_address(zend_long address, CFTypeID type, const char *name, uint32_t arg_num)
{
	CFTypeRef ref = (CFTypeRef) (uintptr_t) address;

	if (ref == NULL) {
		zend_argument_value_error(arg_num, "must not be a null address");
		return NULL;
	}
	if (CFGetTypeID(ref) != type) {
		zend_argument_type_error(arg_num, "must be the address of a %s", name);
		return NULL;
	}
	return ref;
}

/* An Objective-C object at an address another extension answered; 0 and an object of another class are refused. */
id mindbrix_objc_from_address(zend_long address, Class cls, uint32_t arg_num)
{
	id obj = (id) (uintptr_t) address;

	if (obj == nil) {
		zend_argument_value_error(arg_num, "must not be a null address");
		return nil;
	}
	if (![obj isKindOfClass:cls]) {
		zend_argument_type_error(arg_num, "must be the address of an %s", class_getName(cls));
		return nil;
	}
	return obj;
}

zend_long mindbrix_enum_value(zend_object *case_obj)
{
	return Z_LVAL_P(zend_enum_fetch_case_value(case_obj));
}

void mindbrix_return_enum(zval *rv, zend_class_entry *ce, zend_long value)
{
	zend_object *case_obj = NULL;

	if (zend_enum_get_case_by_value(&case_obj, ce, value, NULL, true) == SUCCESS && case_obj != NULL) {
		ZVAL_OBJ_COPY(rv, case_obj);
		return;
	}

	ZVAL_LONG(rv, value);
}

NSArray *mindbrix_object_array(HashTable *ht, zend_class_entry *ce, uint32_t arg_num)
{
	NSMutableArray *objects = [NSMutableArray arrayWithCapacity:zend_hash_num_elements(ht)];
	zval *value;

	ZEND_HASH_FOREACH_VAL(ht, value) {
		ZVAL_DEREF(value);
		if (Z_TYPE_P(value) != IS_OBJECT || !instanceof_function(Z_OBJCE_P(value), ce)) {
			zend_argument_type_error(arg_num, "must contain only %s objects, %s given", ZSTR_VAL(ce->name), zend_zval_value_name(value));
			return nil;
		}
		[objects addObject:MINDBRIX_ID(Z_OBJ_P(value))];
	} ZEND_HASH_FOREACH_END();

	return objects;
}

bool mindbrix_on_main_thread(void)
{
	return pthread_main_np() != 0;
}
