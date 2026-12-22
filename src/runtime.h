/*
 * mindbrix's own object model: one PHP object per native object, retained while PHP holds it,
 * boxed as the binding's declared class. An NSException becomes MindbrixException. No other
 * extension's classes or headers are used: an Apple object another extension holds crosses as
 * its address (that extension's pointer()), a struct as its fields.
 */

#ifndef MINDBRIX_RUNTIME_H
#define MINDBRIX_RUNTIME_H

#ifdef HAVE_CONFIG_H
# include "config.h"
#endif

#include <stddef.h>

#include "php.h"
#include "zend_enum.h"
#include "zend_exceptions.h"
#include "ext/spl/spl_exceptions.h"
#include "php_mindbrix.h"

#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>
#import "RasterizerAPI.h"
#import "RasterizerView.h"

ZEND_BEGIN_MODULE_GLOBALS(mindbrix)
	HashTable boxes;               /* native address => zend_object*, not refcounted */
ZEND_END_MODULE_GLOBALS(mindbrix)

ZEND_EXTERN_MODULE_GLOBALS(mindbrix)
#define MINDBRIX_G(v) ZEND_MODULE_GLOBALS_ACCESSOR(mindbrix, v)

typedef struct {
	id ptr;                        /* retained, nil before boxing */
	zend_object std;
} mindbrix_object;

static zend_always_inline mindbrix_object *mindbrix_object_from(zend_object *obj)
{
	return (mindbrix_object *) ((char *) obj - offsetof(mindbrix_object, std));
}

#define MINDBRIX_ID(zobj) (mindbrix_object_from(zobj)->ptr)
#define THIS_ID MINDBRIX_ID(Z_OBJ_P(ZEND_THIS))

extern zend_class_entry *mindbrix_ce_MindbrixException;
extern zend_class_entry *mindbrix_ce_RACapStyle;
extern zend_class_entry *mindbrix_ce_RAJoinStyle;
extern zend_class_entry *mindbrix_ce_RABlendMode;
extern zend_class_entry *mindbrix_ce_RAPaint;
extern zend_class_entry *mindbrix_ce_RAPath;
extern zend_class_entry *mindbrix_ce_RADraw;
extern zend_class_entry *mindbrix_ce_RAScene;
extern zend_class_entry *mindbrix_ce_RASceneList;
extern zend_class_entry *mindbrix_ce_RasterizerView;

void mindbrix_object_setup(zend_class_entry *ce);
/* Boxes obj as ce, or answers the PHP object already holding obj. nil → null. */
void mindbrix_box(zval *rv, id obj, zend_class_entry *ce);
/* Boxes a +1 object (alloc/init) without a second retain. */
void mindbrix_box_owned(zval *rv, id obj, zend_class_entry *ce);
void mindbrix_throw_nsexception(NSException *exception);

/* pointer() of any mindbrix object; fromPointer() boxes a trusted address as the called class. */
void mindbrix_pointer(INTERNAL_FUNCTION_PARAMETERS);
void mindbrix_from_pointer(INTERNAL_FUNCTION_PARAMETERS);

/* Structs as plain values. */
void mindbrix_return_rect(zval *rv, CGRect r);
void mindbrix_return_transform(zval *rv, CGAffineTransform t);
/* ValueError for a non-finite value: Rasterizer's curve writers loop forever on one. */
bool mindbrix_finite(uint32_t arg_num, double v);
bool mindbrix_finite_rect(uint32_t arg_num, CGRect r);
bool mindbrix_finite_transform(uint32_t arg_num, CGAffineTransform t);

/* An Apple object another extension holds, by address: a ValueError for 0, a TypeError for the wrong type. */
CFTypeRef mindbrix_cf_from_address(zend_long address, CFTypeID type, const char *name, uint32_t arg_num);
id mindbrix_objc_from_address(zend_long address, Class cls, uint32_t arg_num);

zend_long mindbrix_enum_value(zend_object *case_obj);
void mindbrix_return_enum(zval *rv, zend_class_entry *ce, zend_long value);

/* NSArray of the native objects in a PHP array of ce objects (autoreleased); nil with a TypeError. */
NSArray *mindbrix_object_array(HashTable *ht, zend_class_entry *ce, uint32_t arg_num);

bool mindbrix_on_main_thread(void);

#define MINDBRIX_BEGIN @autoreleasepool { @try {
#define MINDBRIX_END } @catch (NSException *mindbrix_exception) { mindbrix_throw_nsexception(mindbrix_exception); RETURN_THROWS(); } }

/* RasterizerView is an NSView: AppKit allows a view only on the main thread. */
#define MINDBRIX_REQUIRE_MAIN_THREAD() do { \
	if (!mindbrix_on_main_thread()) { \
		zend_throw_exception_ex(mindbrix_ce_MindbrixException, 0, "%s::%s() must be called on the main thread", \
			ZSTR_VAL(EX(func)->common.scope->name), ZSTR_VAL(EX(func)->common.function_name)); \
		RETURN_THROWS(); \
	} \
} while (0)

zend_result mindbrix_register_RasterizerAPI(void);
void mindbrix_register_RasterizerView(void);

#endif
