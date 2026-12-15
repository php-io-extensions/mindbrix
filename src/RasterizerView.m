#include "runtime.h"
#include "../stubs/RasterizerView_arginfo.h"

zend_class_entry *mindbrix_ce_RasterizerView;

#define THIS_VIEW ((RasterizerView *) THIS_ID)

void mindbrix_register_RasterizerView(void)
{
	mindbrix_ce_RasterizerView = register_class_RasterizerView();
	mindbrix_object_setup(mindbrix_ce_RasterizerView);
}

/*
 * RasterizerView is an NSView: every method that touches the view is gated to the main thread.
 * The delegate is held weakly by the view; the getter answers its address while something else keeps it.
 */

ZEND_METHOD(RasterizerView, __construct)
{
	ZEND_PARSE_PARAMETERS_NONE();
}

ZEND_METHOD(RasterizerView, pointer)
{
	mindbrix_pointer(INTERNAL_FUNCTION_PARAM_PASSTHRU);
}

ZEND_METHOD(RasterizerView, fromPointer)
{
	mindbrix_from_pointer(INTERNAL_FUNCTION_PARAM_PASSTHRU);
}

ZEND_METHOD(RasterizerView, initWithFrame)
{
	double x, y, width, height;

	ZEND_PARSE_PARAMETERS_START(4, 4)
		Z_PARAM_DOUBLE(x)
		Z_PARAM_DOUBLE(y)
		Z_PARAM_DOUBLE(width)
		Z_PARAM_DOUBLE(height)
	ZEND_PARSE_PARAMETERS_END();
	MINDBRIX_REQUIRE_MAIN_THREAD();

	MINDBRIX_BEGIN
		mindbrix_box_owned(return_value, [[RasterizerView alloc] initWithFrame:NSMakeRect(x, y, width, height)], zend_get_called_scope(execute_data));
	MINDBRIX_END
}

ZEND_METHOD(RasterizerView, listDelegate)
{
	ZEND_PARSE_PARAMETERS_NONE();
	MINDBRIX_REQUIRE_MAIN_THREAD();

	MINDBRIX_BEGIN
		RETVAL_LONG((zend_long) (uintptr_t) THIS_VIEW.listDelegate);
	MINDBRIX_END
}

ZEND_METHOD(RasterizerView, setListDelegate)
{
	zend_long address;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_LONG(address)
	ZEND_PARSE_PARAMETERS_END();
	MINDBRIX_REQUIRE_MAIN_THREAD();

	/* The address is trusted to hold an object conforming to RASceneListDelegate; 0 is none. */
	MINDBRIX_BEGIN
		THIS_VIEW.listDelegate = (id<RASceneListDelegate>) (uintptr_t) address;
	MINDBRIX_END
}

ZEND_METHOD(RasterizerView, useCG)
{
	ZEND_PARSE_PARAMETERS_NONE();
	MINDBRIX_REQUIRE_MAIN_THREAD();

	MINDBRIX_BEGIN
		RETVAL_BOOL(THIS_VIEW.useCG);
	MINDBRIX_END
}

ZEND_METHOD(RasterizerView, setUseCG)
{
	bool useCG;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_BOOL(useCG)
	ZEND_PARSE_PARAMETERS_END();
	MINDBRIX_REQUIRE_MAIN_THREAD();

	MINDBRIX_BEGIN
		THIS_VIEW.useCG = useCG;
	MINDBRIX_END
}
