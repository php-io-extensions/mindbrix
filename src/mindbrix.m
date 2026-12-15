#include "runtime.h"
#include "ext/standard/info.h"

ZEND_DECLARE_MODULE_GLOBALS(mindbrix)

static PHP_GINIT_FUNCTION(mindbrix)
{
#if defined(COMPILE_DL_MINDBRIX) && defined(ZTS)
	ZEND_TSRMLS_CACHE_UPDATE();
#endif
	zend_hash_init(&mindbrix_globals->boxes, 64, NULL, NULL, 1);
}

static PHP_GSHUTDOWN_FUNCTION(mindbrix)
{
	zend_hash_destroy(&mindbrix_globals->boxes);
}

PHP_MINIT_FUNCTION(mindbrix)
{
	/* Nothing in the binary adopts RASceneListDelegate, so this reference is what puts the
	 * protocol in the Objective-C runtime, where a delegate object made elsewhere finds it by name. */
	(void) @protocol(RASceneListDelegate);

	if (mindbrix_register_RasterizerAPI() == FAILURE) {
		return FAILURE;
	}
	mindbrix_register_RasterizerView();
	return SUCCESS;
}

PHP_RINIT_FUNCTION(mindbrix)
{
#if defined(COMPILE_DL_MINDBRIX) && defined(ZTS)
	ZEND_TSRMLS_CACHE_UPDATE();
#endif
	return SUCCESS;
}

PHP_MINFO_FUNCTION(mindbrix)
{
	php_info_print_table_start();
	php_info_print_table_header(2, "mindbrix support", "enabled");
	php_info_print_table_row(2, "Version", PHP_MINDBRIX_VERSION);
	php_info_print_table_row(2, "mindbrix/Rasterizer", PHP_MINDBRIX_RASTERIZER_COMMIT);
	php_info_print_table_end();
}

zend_module_entry mindbrix_module_entry = {
	STANDARD_MODULE_HEADER,
	"mindbrix",
	NULL,
	PHP_MINIT(mindbrix),
	NULL,
	PHP_RINIT(mindbrix),
	NULL,
	PHP_MINFO(mindbrix),
	PHP_MINDBRIX_VERSION,
	PHP_MODULE_GLOBALS(mindbrix),
	PHP_GINIT(mindbrix),
	PHP_GSHUTDOWN(mindbrix),
	NULL,
	STANDARD_MODULE_PROPERTIES_EX
};

#ifdef COMPILE_DL_MINDBRIX
# ifdef ZTS
ZEND_TSRMLS_CACHE_DEFINE()
# endif
ZEND_GET_MODULE(mindbrix)
#endif
