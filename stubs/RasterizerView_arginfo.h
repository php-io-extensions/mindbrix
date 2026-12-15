/* This is a generated file, edit the .stub.php file instead.
 * Stub hash: e09ef6a75b18e6be8efd36d3eb26893632630d5a */

ZEND_BEGIN_ARG_INFO_EX(arginfo_class_RasterizerView___construct, 0, 0, 0)
ZEND_END_ARG_INFO()

ZEND_BEGIN_ARG_WITH_RETURN_TYPE_INFO_EX(arginfo_class_RasterizerView_pointer, 0, 0, IS_LONG, 0)
ZEND_END_ARG_INFO()

ZEND_BEGIN_ARG_WITH_RETURN_TYPE_INFO_EX(arginfo_class_RasterizerView_fromPointer, 0, 1, IS_STATIC, 1)
	ZEND_ARG_TYPE_INFO(0, pointer, IS_LONG, 0)
ZEND_END_ARG_INFO()

ZEND_BEGIN_ARG_WITH_RETURN_TYPE_INFO_EX(arginfo_class_RasterizerView_initWithFrame, 0, 4, IS_STATIC, 0)
	ZEND_ARG_TYPE_INFO(0, x, IS_DOUBLE, 0)
	ZEND_ARG_TYPE_INFO(0, y, IS_DOUBLE, 0)
	ZEND_ARG_TYPE_INFO(0, width, IS_DOUBLE, 0)
	ZEND_ARG_TYPE_INFO(0, height, IS_DOUBLE, 0)
ZEND_END_ARG_INFO()

#define arginfo_class_RasterizerView_listDelegate arginfo_class_RasterizerView_pointer

ZEND_BEGIN_ARG_WITH_RETURN_TYPE_INFO_EX(arginfo_class_RasterizerView_setListDelegate, 0, 1, IS_VOID, 0)
	ZEND_ARG_TYPE_INFO(0, listDelegate, IS_LONG, 0)
ZEND_END_ARG_INFO()

ZEND_BEGIN_ARG_WITH_RETURN_TYPE_INFO_EX(arginfo_class_RasterizerView_useCG, 0, 0, _IS_BOOL, 0)
ZEND_END_ARG_INFO()

ZEND_BEGIN_ARG_WITH_RETURN_TYPE_INFO_EX(arginfo_class_RasterizerView_setUseCG, 0, 1, IS_VOID, 0)
	ZEND_ARG_TYPE_INFO(0, useCG, _IS_BOOL, 0)
ZEND_END_ARG_INFO()

ZEND_METHOD(RasterizerView, __construct);
ZEND_METHOD(RasterizerView, pointer);
ZEND_METHOD(RasterizerView, fromPointer);
ZEND_METHOD(RasterizerView, initWithFrame);
ZEND_METHOD(RasterizerView, listDelegate);
ZEND_METHOD(RasterizerView, setListDelegate);
ZEND_METHOD(RasterizerView, useCG);
ZEND_METHOD(RasterizerView, setUseCG);

static const zend_function_entry class_RasterizerView_methods[] = {
	ZEND_ME(RasterizerView, __construct, arginfo_class_RasterizerView___construct, ZEND_ACC_PRIVATE)
	ZEND_ME(RasterizerView, pointer, arginfo_class_RasterizerView_pointer, ZEND_ACC_PUBLIC)
	ZEND_ME(RasterizerView, fromPointer, arginfo_class_RasterizerView_fromPointer, ZEND_ACC_PUBLIC|ZEND_ACC_STATIC)
	ZEND_ME(RasterizerView, initWithFrame, arginfo_class_RasterizerView_initWithFrame, ZEND_ACC_PUBLIC|ZEND_ACC_STATIC)
	ZEND_ME(RasterizerView, listDelegate, arginfo_class_RasterizerView_listDelegate, ZEND_ACC_PUBLIC)
	ZEND_ME(RasterizerView, setListDelegate, arginfo_class_RasterizerView_setListDelegate, ZEND_ACC_PUBLIC)
	ZEND_ME(RasterizerView, useCG, arginfo_class_RasterizerView_useCG, ZEND_ACC_PUBLIC)
	ZEND_ME(RasterizerView, setUseCG, arginfo_class_RasterizerView_setUseCG, ZEND_ACC_PUBLIC)
	ZEND_FE_END
};

static zend_class_entry *register_class_RasterizerView(void)
{
	zend_class_entry ce, *class_entry;

	INIT_CLASS_ENTRY(ce, "RasterizerView", class_RasterizerView_methods);
	class_entry = zend_register_internal_class_with_flags(&ce, NULL, ZEND_ACC_NOT_SERIALIZABLE);

	return class_entry;
}
