#include "runtime.h"
#include "../stubs/RasterizerAPI_arginfo.h"

_Static_assert(kCapButt == 0 && kCapSquare == 1 && kCapRound == 2, "RACapStyle values moved");
_Static_assert(kJoinMiter == 0 && kJoinRound == 1 && kJoinBevel == 2, "RAJoinStyle values moved");
_Static_assert(kRABlendNormal == 0 && kRABlendMultiply == 1 && kRABlendScreen == 2 && kRABlendOverlay == 3
	&& kRABlendDarken == 4 && kRABlendLighten == 5 && kRABlendColorDodge == 6 && kRABlendColorBurn == 7
	&& kRABlendSoftLight == 8 && kRABlendHardLight == 9 && kRABlendDifference == 10 && kRABlendExclusion == 11
	&& kRABlendHue == 12 && kRABlendSaturation == 13 && kRABlendColor == 14 && kRABlendLuminosity == 15,
	"RABlendMode values moved");

zend_class_entry *mindbrix_ce_MindbrixException;
zend_class_entry *mindbrix_ce_RACapStyle;
zend_class_entry *mindbrix_ce_RAJoinStyle;
zend_class_entry *mindbrix_ce_RABlendMode;
zend_class_entry *mindbrix_ce_RAPaint;
zend_class_entry *mindbrix_ce_RAPath;
zend_class_entry *mindbrix_ce_RADraw;
zend_class_entry *mindbrix_ce_RAScene;
zend_class_entry *mindbrix_ce_RASceneList;

zend_result mindbrix_register_RasterizerAPI(void)
{
	mindbrix_ce_MindbrixException = register_class_MindbrixException(spl_ce_RuntimeException);

	mindbrix_ce_RACapStyle = register_class_RACapStyle();
	mindbrix_ce_RAJoinStyle = register_class_RAJoinStyle();
	mindbrix_ce_RABlendMode = register_class_RABlendMode();

	mindbrix_ce_RAPaint = register_class_RAPaint();
	mindbrix_object_setup(mindbrix_ce_RAPaint);

	mindbrix_ce_RAPath = register_class_RAPath();
	mindbrix_object_setup(mindbrix_ce_RAPath);

	mindbrix_ce_RADraw = register_class_RADraw();
	mindbrix_object_setup(mindbrix_ce_RADraw);

	mindbrix_ce_RAScene = register_class_RAScene();
	mindbrix_object_setup(mindbrix_ce_RAScene);

	mindbrix_ce_RASceneList = register_class_RASceneList();
	mindbrix_object_setup(mindbrix_ce_RASceneList);

	return SUCCESS;
}

/* ---- values ---------------------------------------------------------------------------- */

/* NSArray<NSNumber *> from a PHP array of ints and floats (autoreleased); nil with a TypeError for anything else. */
static NSArray *mindbrix_number_array(HashTable *ht, uint32_t arg_num)
{
	NSMutableArray *numbers = [NSMutableArray arrayWithCapacity:zend_hash_num_elements(ht)];
	zval *value;

	ZEND_HASH_FOREACH_VAL(ht, value) {
		ZVAL_DEREF(value);
		if (Z_TYPE_P(value) == IS_LONG) {
			[numbers addObject:[NSNumber numberWithDouble:(double) Z_LVAL_P(value)]];
		} else if (Z_TYPE_P(value) == IS_DOUBLE) {
			[numbers addObject:[NSNumber numberWithDouble:Z_DVAL_P(value)]];
		} else {
			zend_argument_type_error(arg_num, "must contain only int or float values, %s given", zend_zval_value_name(value));
			return nil;
		}
	} ZEND_HASH_FOREACH_END();

	return numbers;
}

/* The NSURL of a URL string; nil with a ValueError when NSURL cannot read it
 * or it has no path, since Rasterizer opens url.path.UTF8String. */
static NSURL *mindbrix_url_from(zend_string *url, uint32_t arg_num)
{
	NSString *string = [[[NSString alloc] initWithBytes:ZSTR_VAL(url) length:ZSTR_LEN(url) encoding:NSUTF8StringEncoding] autorelease];
	NSURL *made = string != nil ? [NSURL URLWithString:string] : nil;

	if (made == nil || made.path.length == 0) {
		zend_argument_value_error(arg_num, "must be a URL NSURL can read");
		return nil;
	}
	return made;
}

static bool mindbrix_finite_each(uint32_t first_arg, const double *v, int count)
{
	for (int i = 0; i < count; i++) {
		if (!mindbrix_finite(first_arg + (uint32_t) i, v[i])) {
			return false;
		}
	}
	return true;
}

#define MINDBRIX_PARAM_TRANSFORM(t) \
	Z_PARAM_DOUBLE(t[0]) Z_PARAM_DOUBLE(t[1]) Z_PARAM_DOUBLE(t[2]) Z_PARAM_DOUBLE(t[3]) Z_PARAM_DOUBLE(t[4]) Z_PARAM_DOUBLE(t[5])
#define MINDBRIX_PARAM_RECT(r) \
	Z_PARAM_DOUBLE(r[0]) Z_PARAM_DOUBLE(r[1]) Z_PARAM_DOUBLE(r[2]) Z_PARAM_DOUBLE(r[3])
#define MINDBRIX_TRANSFORM(t) CGAffineTransformMake(t[0], t[1], t[2], t[3], t[4], t[5])
#define MINDBRIX_RECT(r) CGRectMake(r[0], r[1], r[2], r[3])

/* ---- RAPaint --------------------------------------------------------------------------- */

ZEND_METHOD(RAPaint, __construct)
{
	ZEND_PARSE_PARAMETERS_NONE();
}

ZEND_METHOD(RAPaint, pointer)
{
	mindbrix_pointer(INTERNAL_FUNCTION_PARAM_PASSTHRU);
}

ZEND_METHOD(RAPaint, fromPointer)
{
	mindbrix_from_pointer(INTERNAL_FUNCTION_PARAM_PASSTHRU);
}

ZEND_METHOD(RAPaint, init)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		mindbrix_box_owned(return_value, [[RAPaint alloc] init], zend_get_called_scope(execute_data));
	MINDBRIX_END
}

ZEND_METHOD(RAPaint, initWithGrayAlpha)
{
	double gray, alpha;

	ZEND_PARSE_PARAMETERS_START(2, 2)
		Z_PARAM_DOUBLE(gray)
		Z_PARAM_DOUBLE(alpha)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		mindbrix_box_owned(return_value, [[RAPaint alloc] initWithGray:gray alpha:alpha], zend_get_called_scope(execute_data));
	MINDBRIX_END
}

ZEND_METHOD(RAPaint, initWithHueSaturationValueAlpha)
{
	double hue, saturation, value, alpha;

	ZEND_PARSE_PARAMETERS_START(4, 4)
		Z_PARAM_DOUBLE(hue)
		Z_PARAM_DOUBLE(saturation)
		Z_PARAM_DOUBLE(value)
		Z_PARAM_DOUBLE(alpha)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		mindbrix_box_owned(return_value, [[RAPaint alloc] initWithHue:hue saturation:saturation value:value alpha:alpha], zend_get_called_scope(execute_data));
	MINDBRIX_END
}

ZEND_METHOD(RAPaint, initWithRedGreenBlueAlpha)
{
	double red, green, blue, alpha;

	ZEND_PARSE_PARAMETERS_START(4, 4)
		Z_PARAM_DOUBLE(red)
		Z_PARAM_DOUBLE(green)
		Z_PARAM_DOUBLE(blue)
		Z_PARAM_DOUBLE(alpha)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		mindbrix_box_owned(return_value, [[RAPaint alloc] initWithRed:red green:green blue:blue alpha:alpha], zend_get_called_scope(execute_data));
	MINDBRIX_END
}

ZEND_METHOD(RAPaint, initWithCGColor)
{
	zend_long address;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_LONG(address)
	ZEND_PARSE_PARAMETERS_END();
	CGColorRef color = (CGColorRef) mindbrix_cf_from_address(address, CGColorGetTypeID(), "CGColorRef", 1);
	if (color == NULL) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		mindbrix_box_owned(return_value, [[RAPaint alloc] initWithCGColor:color], zend_get_called_scope(execute_data));
	MINDBRIX_END
}

ZEND_METHOD(RAPaint, initLinearLocationsStartEnd)
{
	HashTable *colors, *locations;
	double sx, sy, ex, ey;

	ZEND_PARSE_PARAMETERS_START(6, 6)
		Z_PARAM_ARRAY_HT(colors)
		Z_PARAM_ARRAY_HT(locations)
		Z_PARAM_DOUBLE(sx)
		Z_PARAM_DOUBLE(sy)
		Z_PARAM_DOUBLE(ex)
		Z_PARAM_DOUBLE(ey)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		NSArray *paints = mindbrix_object_array(colors, mindbrix_ce_RAPaint, 1);
		if (paints == nil) {
			RETURN_THROWS();
		}
		NSArray *numbers = mindbrix_number_array(locations, 2);
		if (numbers == nil) {
			RETURN_THROWS();
		}
		mindbrix_box_owned(return_value, [[RAPaint alloc] initLinear:paints locations:numbers start:CGPointMake(sx, sy) end:CGPointMake(ex, ey)],
			zend_get_called_scope(execute_data));
	MINDBRIX_END
}

ZEND_METHOD(RAPaint, initRadialLocationsCenterRadius)
{
	HashTable *colors, *locations;
	double cx, cy, radius;

	ZEND_PARSE_PARAMETERS_START(5, 5)
		Z_PARAM_ARRAY_HT(colors)
		Z_PARAM_ARRAY_HT(locations)
		Z_PARAM_DOUBLE(cx)
		Z_PARAM_DOUBLE(cy)
		Z_PARAM_DOUBLE(radius)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		NSArray *paints = mindbrix_object_array(colors, mindbrix_ce_RAPaint, 1);
		if (paints == nil) {
			RETURN_THROWS();
		}
		NSArray *numbers = mindbrix_number_array(locations, 2);
		if (numbers == nil) {
			RETURN_THROWS();
		}
		mindbrix_box_owned(return_value, [[RAPaint alloc] initRadial:paints locations:numbers center:CGPointMake(cx, cy) radius:radius],
			zend_get_called_scope(execute_data));
	MINDBRIX_END
}

ZEND_METHOD(RAPaint, initWithCGImage)
{
	zend_long address;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_LONG(address)
	ZEND_PARSE_PARAMETERS_END();
	CGImageRef image = (CGImageRef) mindbrix_cf_from_address(address, CGImageGetTypeID(), "CGImageRef", 1);
	if (image == NULL) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		mindbrix_box_owned(return_value, [[RAPaint alloc] initWithCGImage:image], zend_get_called_scope(execute_data));
	MINDBRIX_END
}

/* ---- RAPath ---------------------------------------------------------------------------- */

ZEND_METHOD(RAPath, __construct)
{
	ZEND_PARSE_PARAMETERS_NONE();
}

ZEND_METHOD(RAPath, pointer)
{
	mindbrix_pointer(INTERNAL_FUNCTION_PARAM_PASSTHRU);
}

ZEND_METHOD(RAPath, fromPointer)
{
	mindbrix_from_pointer(INTERNAL_FUNCTION_PARAM_PASSTHRU);
}

ZEND_METHOD(RAPath, init)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		mindbrix_box_owned(return_value, [[RAPath alloc] init], zend_get_called_scope(execute_data));
	MINDBRIX_END
}

ZEND_METHOD(RAPath, bounds)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		mindbrix_return_rect(return_value, [(RAPath *) THIS_ID bounds]);
	MINDBRIX_END
}

ZEND_METHOD(RAPath, initWithCGPath)
{
	zend_long address;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_LONG(address)
	ZEND_PARSE_PARAMETERS_END();
	CGPathRef cg = (CGPathRef) mindbrix_cf_from_address(address, CGPathGetTypeID(), "CGPathRef", 1);
	if (cg == NULL) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		mindbrix_box_owned(return_value, [[RAPath alloc] initWithCGPath:cg], zend_get_called_scope(execute_data));
	MINDBRIX_END
}

ZEND_METHOD(RAPath, initWithRect)
{
	double r[4];

	ZEND_PARSE_PARAMETERS_START(4, 4)
		MINDBRIX_PARAM_RECT(r)
	ZEND_PARSE_PARAMETERS_END();
	if (!mindbrix_finite_each(1, r, 4)) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		mindbrix_box_owned(return_value, [[RAPath alloc] initWithRect:MINDBRIX_RECT(r)], zend_get_called_scope(execute_data));
	MINDBRIX_END
}

ZEND_METHOD(RAPath, initWithEllipse)
{
	double r[4];

	ZEND_PARSE_PARAMETERS_START(4, 4)
		MINDBRIX_PARAM_RECT(r)
	ZEND_PARSE_PARAMETERS_END();
	if (!mindbrix_finite_each(1, r, 4)) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		mindbrix_box_owned(return_value, [[RAPath alloc] initWithEllipse:MINDBRIX_RECT(r)], zend_get_called_scope(execute_data));
	MINDBRIX_END
}

ZEND_METHOD(RAPath, initWithRoundedRectCornerWidthCornerHeight)
{
	double r[4], cornerWidth, cornerHeight;

	ZEND_PARSE_PARAMETERS_START(6, 6)
		MINDBRIX_PARAM_RECT(r)
		Z_PARAM_DOUBLE(cornerWidth)
		Z_PARAM_DOUBLE(cornerHeight)
	ZEND_PARSE_PARAMETERS_END();
	if (!mindbrix_finite_each(1, r, 4) || !mindbrix_finite(5, cornerWidth) || !mindbrix_finite(6, cornerHeight)) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		mindbrix_box_owned(return_value, [[RAPath alloc] initWithRoundedRect:MINDBRIX_RECT(r) cornerWidth:cornerWidth cornerHeight:cornerHeight],
			zend_get_called_scope(execute_data));
	MINDBRIX_END
}

ZEND_METHOD(RAPath, moveToY)
{
	double x, y;

	ZEND_PARSE_PARAMETERS_START(2, 2)
		Z_PARAM_DOUBLE(x)
		Z_PARAM_DOUBLE(y)
	ZEND_PARSE_PARAMETERS_END();
	if (!mindbrix_finite(1, x) || !mindbrix_finite(2, y)) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		[(RAPath *) THIS_ID moveTo:x y:y];
	MINDBRIX_END
}

ZEND_METHOD(RAPath, lineToY)
{
	double x, y;

	ZEND_PARSE_PARAMETERS_START(2, 2)
		Z_PARAM_DOUBLE(x)
		Z_PARAM_DOUBLE(y)
	ZEND_PARSE_PARAMETERS_END();
	if (!mindbrix_finite(1, x) || !mindbrix_finite(2, y)) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		[(RAPath *) THIS_ID lineTo:x y:y];
	MINDBRIX_END
}

ZEND_METHOD(RAPath, quadToY1X2Y2)
{
	double v[4];

	ZEND_PARSE_PARAMETERS_START(4, 4)
		Z_PARAM_DOUBLE(v[0])
		Z_PARAM_DOUBLE(v[1])
		Z_PARAM_DOUBLE(v[2])
		Z_PARAM_DOUBLE(v[3])
	ZEND_PARSE_PARAMETERS_END();
	if (!mindbrix_finite_each(1, v, 4)) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		[(RAPath *) THIS_ID quadTo:v[0] y1:v[1] x2:v[2] y2:v[3]];
	MINDBRIX_END
}

ZEND_METHOD(RAPath, cubicToY1X2Y2X3Y3)
{
	double v[6];

	ZEND_PARSE_PARAMETERS_START(6, 6)
		Z_PARAM_DOUBLE(v[0])
		Z_PARAM_DOUBLE(v[1])
		Z_PARAM_DOUBLE(v[2])
		Z_PARAM_DOUBLE(v[3])
		Z_PARAM_DOUBLE(v[4])
		Z_PARAM_DOUBLE(v[5])
	ZEND_PARSE_PARAMETERS_END();
	if (!mindbrix_finite_each(1, v, 6)) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		[(RAPath *) THIS_ID cubicTo:v[0] y1:v[1] x2:v[2] y2:v[3] x3:v[4] y3:v[5]];
	MINDBRIX_END
}

ZEND_METHOD(RAPath, close)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		[(RAPath *) THIS_ID close];
	MINDBRIX_END
}

ZEND_METHOD(RAPath, addCGPath)
{
	zend_long address;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_LONG(address)
	ZEND_PARSE_PARAMETERS_END();
	CGPathRef cg = (CGPathRef) mindbrix_cf_from_address(address, CGPathGetTypeID(), "CGPathRef", 1);
	if (cg == NULL) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		[(RAPath *) THIS_ID addCGPath:cg];
	MINDBRIX_END
}

ZEND_METHOD(RAPath, writeToCGPath)
{
	zend_long address;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_LONG(address)
	ZEND_PARSE_PARAMETERS_END();
	CGPathRef cg = (CGPathRef) mindbrix_cf_from_address(address, CGPathGetTypeID(), "CGMutablePathRef", 1);
	if (cg == NULL) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		[(RAPath *) THIS_ID writeToCGPath:(CGMutablePathRef) cg];
	MINDBRIX_END
}

ZEND_METHOD(RAPath, addRect)
{
	double r[4];

	ZEND_PARSE_PARAMETERS_START(4, 4)
		MINDBRIX_PARAM_RECT(r)
	ZEND_PARSE_PARAMETERS_END();
	if (!mindbrix_finite_each(1, r, 4)) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		[(RAPath *) THIS_ID addRect:MINDBRIX_RECT(r)];
	MINDBRIX_END
}

ZEND_METHOD(RAPath, addEllipse)
{
	double r[4];

	ZEND_PARSE_PARAMETERS_START(4, 4)
		MINDBRIX_PARAM_RECT(r)
	ZEND_PARSE_PARAMETERS_END();
	if (!mindbrix_finite_each(1, r, 4)) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		[(RAPath *) THIS_ID addEllipse:MINDBRIX_RECT(r)];
	MINDBRIX_END
}

ZEND_METHOD(RAPath, addRoundedRectCornerWidthCornerHeight)
{
	double r[4], cornerWidth, cornerHeight;

	ZEND_PARSE_PARAMETERS_START(6, 6)
		MINDBRIX_PARAM_RECT(r)
		Z_PARAM_DOUBLE(cornerWidth)
		Z_PARAM_DOUBLE(cornerHeight)
	ZEND_PARSE_PARAMETERS_END();
	if (!mindbrix_finite_each(1, r, 4) || !mindbrix_finite(5, cornerWidth) || !mindbrix_finite(6, cornerHeight)) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		[(RAPath *) THIS_ID addRoundedRect:MINDBRIX_RECT(r) cornerWidth:cornerWidth cornerHeight:cornerHeight];
	MINDBRIX_END
}

ZEND_METHOD(RAPath, dashedCopyWithPhaseLengths)
{
	double phase;
	HashTable *lengths;

	ZEND_PARSE_PARAMETERS_START(2, 2)
		Z_PARAM_DOUBLE(phase)
		Z_PARAM_ARRAY_HT(lengths)
	ZEND_PARSE_PARAMETERS_END();
	if (!mindbrix_finite(1, phase)) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		NSArray *numbers = mindbrix_number_array(lengths, 2);
		if (numbers == nil) {
			RETURN_THROWS();
		}
		for (NSNumber *length in numbers) {
			if (!isfinite([length doubleValue])) {
				zend_argument_value_error(2, "must contain only finite values");
				RETURN_THROWS();
			}
		}
		mindbrix_box(return_value, [(RAPath *) THIS_ID dashedCopyWithPhase:phase lengths:numbers], mindbrix_ce_RAPath);
	MINDBRIX_END
}

/* ---- RADraw ---------------------------------------------------------------------------- */

ZEND_METHOD(RADraw, __construct)
{
	ZEND_PARSE_PARAMETERS_NONE();
}

ZEND_METHOD(RADraw, pointer)
{
	mindbrix_pointer(INTERNAL_FUNCTION_PARAM_PASSTHRU);
}

ZEND_METHOD(RADraw, fromPointer)
{
	mindbrix_from_pointer(INTERNAL_FUNCTION_PARAM_PASSTHRU);
}

ZEND_METHOD(RADraw, init)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		mindbrix_box_owned(return_value, [[RADraw alloc] init], zend_get_called_scope(execute_data));
	MINDBRIX_END
}

ZEND_METHOD(RADraw, initWithPathCtmColor)
{
	zend_object *path, *color;
	double t[6];

	ZEND_PARSE_PARAMETERS_START(8, 8)
		Z_PARAM_OBJ_OF_CLASS(path, mindbrix_ce_RAPath)
		MINDBRIX_PARAM_TRANSFORM(t)
		Z_PARAM_OBJ_OF_CLASS(color, mindbrix_ce_RAPaint)
	ZEND_PARSE_PARAMETERS_END();
	if (!mindbrix_finite_each(2, t, 6)) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		mindbrix_box_owned(return_value,
			[[RADraw alloc] initWithPath:(RAPath *) MINDBRIX_ID(path) ctm:MINDBRIX_TRANSFORM(t) color:(RAPaint *) MINDBRIX_ID(color)],
			zend_get_called_scope(execute_data));
	MINDBRIX_END
}

ZEND_METHOD(RADraw, path)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		mindbrix_box(return_value, [(RADraw *) THIS_ID path], mindbrix_ce_RAPath);
	MINDBRIX_END
}

ZEND_METHOD(RADraw, setPath)
{
	zend_object *path;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_OBJ_OF_CLASS(path, mindbrix_ce_RAPath)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		[(RADraw *) THIS_ID setPath:(RAPath *) MINDBRIX_ID(path)];
	MINDBRIX_END
}

ZEND_METHOD(RADraw, ctm)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		mindbrix_return_transform(return_value, [(RADraw *) THIS_ID ctm]);
	MINDBRIX_END
}

ZEND_METHOD(RADraw, setCtm)
{
	double t[6];

	ZEND_PARSE_PARAMETERS_START(6, 6)
		MINDBRIX_PARAM_TRANSFORM(t)
	ZEND_PARSE_PARAMETERS_END();
	if (!mindbrix_finite_each(1, t, 6)) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		[(RADraw *) THIS_ID setCtm:MINDBRIX_TRANSFORM(t)];
	MINDBRIX_END
}

ZEND_METHOD(RADraw, color)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		mindbrix_box(return_value, [(RADraw *) THIS_ID color], mindbrix_ce_RAPaint);
	MINDBRIX_END
}

ZEND_METHOD(RADraw, setColor)
{
	zend_object *color;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_OBJ_OF_CLASS(color, mindbrix_ce_RAPaint)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		[(RADraw *) THIS_ID setColor:(RAPaint *) MINDBRIX_ID(color)];
	MINDBRIX_END
}

ZEND_METHOD(RADraw, width)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		RETVAL_DOUBLE([(RADraw *) THIS_ID width]);
	MINDBRIX_END
}

ZEND_METHOD(RADraw, setWidth)
{
	double width;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_DOUBLE(width)
	ZEND_PARSE_PARAMETERS_END();
	if (!mindbrix_finite(1, width)) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		[(RADraw *) THIS_ID setWidth:width];
	MINDBRIX_END
}

ZEND_METHOD(RADraw, evenOdd)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		RETVAL_BOOL([(RADraw *) THIS_ID evenOdd]);
	MINDBRIX_END
}

ZEND_METHOD(RADraw, setEvenOdd)
{
	bool evenOdd;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_BOOL(evenOdd)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		[(RADraw *) THIS_ID setEvenOdd:evenOdd];
	MINDBRIX_END
}

ZEND_METHOD(RADraw, capStyle)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		mindbrix_return_enum(return_value, mindbrix_ce_RACapStyle, (zend_long) [(RADraw *) THIS_ID capStyle]);
	MINDBRIX_END
}

ZEND_METHOD(RADraw, setCapStyle)
{
	zend_object *capStyle;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_OBJ_OF_CLASS(capStyle, mindbrix_ce_RACapStyle)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		[(RADraw *) THIS_ID setCapStyle:(RACapStyle) mindbrix_enum_value(capStyle)];
	MINDBRIX_END
}

ZEND_METHOD(RADraw, joinStyle)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		mindbrix_return_enum(return_value, mindbrix_ce_RAJoinStyle, (zend_long) [(RADraw *) THIS_ID joinStyle]);
	MINDBRIX_END
}

ZEND_METHOD(RADraw, setJoinStyle)
{
	zend_object *joinStyle;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_OBJ_OF_CLASS(joinStyle, mindbrix_ce_RAJoinStyle)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		[(RADraw *) THIS_ID setJoinStyle:(RAJoinStyle) mindbrix_enum_value(joinStyle)];
	MINDBRIX_END
}

ZEND_METHOD(RADraw, clip)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		mindbrix_return_rect(return_value, [(RADraw *) THIS_ID clip]);
	MINDBRIX_END
}

ZEND_METHOD(RADraw, setClip)
{
	double r[4];

	ZEND_PARSE_PARAMETERS_START(4, 4)
		MINDBRIX_PARAM_RECT(r)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		[(RADraw *) THIS_ID setClip:MINDBRIX_RECT(r)];
	MINDBRIX_END
}

ZEND_METHOD(RADraw, clipPath)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		mindbrix_box(return_value, [(RADraw *) THIS_ID clipPath], mindbrix_ce_RAPath);
	MINDBRIX_END
}

ZEND_METHOD(RADraw, setClipPath)
{
	zend_object *clipPath = NULL;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_OBJ_OF_CLASS_OR_NULL(clipPath, mindbrix_ce_RAPath)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		[(RADraw *) THIS_ID setClipPath:clipPath != NULL ? (RAPath *) MINDBRIX_ID(clipPath) : nil];
	MINDBRIX_END
}

ZEND_METHOD(RADraw, clipEvenOdd)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		RETVAL_BOOL([(RADraw *) THIS_ID clipEvenOdd]);
	MINDBRIX_END
}

ZEND_METHOD(RADraw, setClipEvenOdd)
{
	bool clipEvenOdd;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_BOOL(clipEvenOdd)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		[(RADraw *) THIS_ID setClipEvenOdd:clipEvenOdd];
	MINDBRIX_END
}

ZEND_METHOD(RADraw, hidden)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		RETVAL_BOOL([(RADraw *) THIS_ID hidden]);
	MINDBRIX_END
}

ZEND_METHOD(RADraw, setHidden)
{
	bool hidden;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_BOOL(hidden)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		[(RADraw *) THIS_ID setHidden:hidden];
	MINDBRIX_END
}

ZEND_METHOD(RADraw, blendMode)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		mindbrix_return_enum(return_value, mindbrix_ce_RABlendMode, (zend_long) [(RADraw *) THIS_ID blendMode]);
	MINDBRIX_END
}

ZEND_METHOD(RADraw, setBlendMode)
{
	zend_object *blendMode;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_OBJ_OF_CLASS(blendMode, mindbrix_ce_RABlendMode)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		[(RADraw *) THIS_ID setBlendMode:(RABlendMode) mindbrix_enum_value(blendMode)];
	MINDBRIX_END
}

/* ---- RAScene --------------------------------------------------------------------------- */

ZEND_METHOD(RAScene, __construct)
{
	ZEND_PARSE_PARAMETERS_NONE();
}

ZEND_METHOD(RAScene, pointer)
{
	mindbrix_pointer(INTERNAL_FUNCTION_PARAM_PASSTHRU);
}

ZEND_METHOD(RAScene, fromPointer)
{
	mindbrix_from_pointer(INTERNAL_FUNCTION_PARAM_PASSTHRU);
}

ZEND_METHOD(RAScene, init)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		mindbrix_box_owned(return_value, [[RAScene alloc] init], zend_get_called_scope(execute_data));
	MINDBRIX_END
}

ZEND_METHOD(RAScene, bounds)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		mindbrix_return_rect(return_value, [(RAScene *) THIS_ID bounds]);
	MINDBRIX_END
}

ZEND_METHOD(RAScene, count)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		RETVAL_LONG((zend_long) [(RAScene *) THIS_ID count]);
	MINDBRIX_END
}

ZEND_METHOD(RAScene, addDraw)
{
	zend_object *draw;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_OBJ_OF_CLASS(draw, mindbrix_ce_RADraw)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		[(RAScene *) THIS_ID addDraw:(RADraw *) MINDBRIX_ID(draw)];
	MINDBRIX_END
}

ZEND_METHOD(RAScene, addImageCtm)
{
	zend_object *image;
	double t[6];

	ZEND_PARSE_PARAMETERS_START(7, 7)
		Z_PARAM_OBJ_OF_CLASS(image, mindbrix_ce_RAPaint)
		MINDBRIX_PARAM_TRANSFORM(t)
	ZEND_PARSE_PARAMETERS_END();
	if (!mindbrix_finite_each(2, t, 6)) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		[(RAScene *) THIS_ID addImage:(RAPaint *) MINDBRIX_ID(image) ctm:MINDBRIX_TRANSFORM(t)];
	MINDBRIX_END
}

ZEND_METHOD(RAScene, addFillCtmColorEvenOddClipClipPathBlendMode)
{
	zend_object *path, *color, *clipPath = NULL, *blendMode;
	double t[6], r[4];
	bool evenOdd;

	ZEND_PARSE_PARAMETERS_START(15, 15)
		Z_PARAM_OBJ_OF_CLASS(path, mindbrix_ce_RAPath)
		MINDBRIX_PARAM_TRANSFORM(t)
		Z_PARAM_OBJ_OF_CLASS(color, mindbrix_ce_RAPaint)
		Z_PARAM_BOOL(evenOdd)
		MINDBRIX_PARAM_RECT(r)
		Z_PARAM_OBJ_OF_CLASS_OR_NULL(clipPath, mindbrix_ce_RAPath)
		Z_PARAM_OBJ_OF_CLASS(blendMode, mindbrix_ce_RABlendMode)
	ZEND_PARSE_PARAMETERS_END();
	if (!mindbrix_finite_each(2, t, 6)) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		[(RAScene *) THIS_ID addFill:(RAPath *) MINDBRIX_ID(path)
			ctm:MINDBRIX_TRANSFORM(t)
			color:(RAPaint *) MINDBRIX_ID(color)
			evenOdd:evenOdd
			clip:MINDBRIX_RECT(r)
			clipPath:clipPath != NULL ? (RAPath *) MINDBRIX_ID(clipPath) : nil
			blendMode:(RABlendMode) mindbrix_enum_value(blendMode)];
	MINDBRIX_END
}

ZEND_METHOD(RAScene, addStrokeCtmColorWidthCapStyleJoinStyleClipClipPathBlendMode)
{
	zend_object *path, *color, *capStyle, *joinStyle, *clipPath = NULL, *blendMode;
	double t[6], r[4], width;

	ZEND_PARSE_PARAMETERS_START(17, 17)
		Z_PARAM_OBJ_OF_CLASS(path, mindbrix_ce_RAPath)
		MINDBRIX_PARAM_TRANSFORM(t)
		Z_PARAM_OBJ_OF_CLASS(color, mindbrix_ce_RAPaint)
		Z_PARAM_DOUBLE(width)
		Z_PARAM_OBJ_OF_CLASS(capStyle, mindbrix_ce_RACapStyle)
		Z_PARAM_OBJ_OF_CLASS(joinStyle, mindbrix_ce_RAJoinStyle)
		MINDBRIX_PARAM_RECT(r)
		Z_PARAM_OBJ_OF_CLASS_OR_NULL(clipPath, mindbrix_ce_RAPath)
		Z_PARAM_OBJ_OF_CLASS(blendMode, mindbrix_ce_RABlendMode)
	ZEND_PARSE_PARAMETERS_END();
	if (!mindbrix_finite_each(2, t, 6) || !mindbrix_finite(9, width)) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		[(RAScene *) THIS_ID addStroke:(RAPath *) MINDBRIX_ID(path)
			ctm:MINDBRIX_TRANSFORM(t)
			color:(RAPaint *) MINDBRIX_ID(color)
			width:width
			capStyle:(RACapStyle) mindbrix_enum_value(capStyle)
			joinStyle:(RAJoinStyle) mindbrix_enum_value(joinStyle)
			clip:MINDBRIX_RECT(r)
			clipPath:clipPath != NULL ? (RAPath *) MINDBRIX_ID(clipPath) : nil
			blendMode:(RABlendMode) mindbrix_enum_value(blendMode)];
	MINDBRIX_END
}

ZEND_METHOD(RAScene, addTextInRectCtmClip)
{
	zend_long address;
	double rect[4], t[6], clip[4];

	ZEND_PARSE_PARAMETERS_START(15, 15)
		Z_PARAM_LONG(address)
		MINDBRIX_PARAM_RECT(rect)
		MINDBRIX_PARAM_TRANSFORM(t)
		MINDBRIX_PARAM_RECT(clip)
	ZEND_PARSE_PARAMETERS_END();
	if (!mindbrix_finite_each(2, rect, 4) || !mindbrix_finite_each(6, t, 6)) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		NSAttributedString *string = mindbrix_objc_from_address(address, [NSAttributedString class], 1);
		if (string == nil) {
			RETURN_THROWS();
		}
		mindbrix_return_rect(return_value, [(RAScene *) THIS_ID addText:string inRect:MINDBRIX_RECT(rect) ctm:MINDBRIX_TRANSFORM(t) clip:MINDBRIX_RECT(clip)]);
	MINDBRIX_END
}

ZEND_METHOD(RAScene, pdfPageCountFromUrl)
{
	zend_string *url;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_STR(url)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		NSURL *made = mindbrix_url_from(url, 1);
		if (made == nil) {
			RETURN_THROWS();
		}
		RETVAL_LONG((zend_long) [RAScene pdfPageCountFromUrl:made]);
	MINDBRIX_END
}

ZEND_METHOD(RAScene, addPdfFromUrlPageIndex)
{
	zend_string *url;
	zend_long pageIndex;

	ZEND_PARSE_PARAMETERS_START(2, 2)
		Z_PARAM_STR(url)
		Z_PARAM_LONG(pageIndex)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		NSURL *made = mindbrix_url_from(url, 1);
		if (made == nil) {
			RETURN_THROWS();
		}
		mindbrix_return_transform(return_value, [(RAScene *) THIS_ID addPdfFromUrl:made pageIndex:(NSInteger) pageIndex]);
	MINDBRIX_END
}

ZEND_METHOD(RAScene, addSvgFromUrl)
{
	zend_string *url;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_STR(url)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		NSURL *made = mindbrix_url_from(url, 1);
		if (made == nil) {
			RETURN_THROWS();
		}
		mindbrix_return_transform(return_value, [(RAScene *) THIS_ID addSvgFromUrl:made]);
	MINDBRIX_END
}

ZEND_METHOD(RAScene, updateDrawsInRangeUsingBlock)
{
	zend_long location, length;
	zend_fcall_info fci;
	zend_fcall_info_cache fcc;

	ZEND_PARSE_PARAMETERS_START(3, 3)
		Z_PARAM_LONG(location)
		Z_PARAM_LONG(length)
		Z_PARAM_FUNC(fci, fcc)
	ZEND_PARSE_PARAMETERS_END();
	if (location < 0) {
		zend_argument_value_error(1, "must not be negative");
		RETURN_THROWS();
	}
	if (length < 0) {
		zend_argument_value_error(2, "must not be negative");
		RETURN_THROWS();
	}

	NSRange r = NSMakeRange((NSUInteger) location, (NSUInteger) length);

	/*
	 * The block is NS_NOESCAPE: Rasterizer calls it inline, on this thread, before this returns.
	 * Once PHP has an exception pending (thrown by the callable, or by a binding it called) no
	 * further PHP is entered: the remaining draws answer NO, unchanged. A bailout (exit(), a fatal
	 * error) is caught inside the block so it does not unwind through Rasterizer's frames, and is
	 * resumed once Rasterizer has returned and closed its update.
	 */
	__block bool bailed = false;

	MINDBRIX_BEGIN
		[(RAScene *) THIS_ID updateDrawsInRange:r usingBlock:^BOOL(NSInteger index, RADraw *draw) {
			if (bailed || EG(exception) != NULL) {
				return NO;
			}

			zval args[2], retval;
			bool changed = false;

			ZVAL_LONG(&args[0], (zend_long) index);
			mindbrix_box(&args[1], draw, mindbrix_ce_RADraw);
			ZVAL_UNDEF(&retval);

			zend_fcall_info call = fci;
			zend_fcall_info_cache cache = fcc;

			zend_try {
				call.retval = &retval;
				call.params = args;
				call.param_count = 2;
				call.named_params = NULL;
				if (zend_call_function(&call, &cache) == SUCCESS && EG(exception) == NULL) {
					changed = zend_is_true(&retval);
				}
			} zend_catch {
				bailed = true;
			} zend_end_try();

			zval_ptr_dtor(&retval);
			zval_ptr_dtor(&args[1]);
			return changed ? YES : NO;
		}];
	MINDBRIX_END

	if (bailed) {
		zend_bailout();
	}
}

/* ---- RASceneList ----------------------------------------------------------------------- */

ZEND_METHOD(RASceneList, __construct)
{
	ZEND_PARSE_PARAMETERS_NONE();
}

ZEND_METHOD(RASceneList, pointer)
{
	mindbrix_pointer(INTERNAL_FUNCTION_PARAM_PASSTHRU);
}

ZEND_METHOD(RASceneList, fromPointer)
{
	mindbrix_from_pointer(INTERNAL_FUNCTION_PARAM_PASSTHRU);
}

ZEND_METHOD(RASceneList, init)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		mindbrix_box_owned(return_value, [[RASceneList alloc] init], zend_get_called_scope(execute_data));
	MINDBRIX_END
}

ZEND_METHOD(RASceneList, initWithScene)
{
	zend_object *scene;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_OBJ_OF_CLASS(scene, mindbrix_ce_RAScene)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		mindbrix_box_owned(return_value, [[RASceneList alloc] initWithScene:(RAScene *) MINDBRIX_ID(scene)], zend_get_called_scope(execute_data));
	MINDBRIX_END
}

ZEND_METHOD(RASceneList, bounds)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		mindbrix_return_rect(return_value, [(RASceneList *) THIS_ID bounds]);
	MINDBRIX_END
}

ZEND_METHOD(RASceneList, ctm)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		mindbrix_return_transform(return_value, [(RASceneList *) THIS_ID ctm]);
	MINDBRIX_END
}

ZEND_METHOD(RASceneList, setCtm)
{
	double t[6];

	ZEND_PARSE_PARAMETERS_START(6, 6)
		MINDBRIX_PARAM_TRANSFORM(t)
	ZEND_PARSE_PARAMETERS_END();
	if (!mindbrix_finite_each(1, t, 6)) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		[(RASceneList *) THIS_ID setCtm:MINDBRIX_TRANSFORM(t)];
	MINDBRIX_END
}

ZEND_METHOD(RASceneList, clearColor)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		mindbrix_box(return_value, [(RASceneList *) THIS_ID clearColor], mindbrix_ce_RAPaint);
	MINDBRIX_END
}

ZEND_METHOD(RASceneList, setClearColor)
{
	zend_object *clearColor;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_OBJ_OF_CLASS(clearColor, mindbrix_ce_RAPaint)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		[(RASceneList *) THIS_ID setClearColor:(RAPaint *) MINDBRIX_ID(clearColor)];
	MINDBRIX_END
}

ZEND_METHOD(RASceneList, useClips)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		RETVAL_BOOL([(RASceneList *) THIS_ID useClips]);
	MINDBRIX_END
}

ZEND_METHOD(RASceneList, setUseClips)
{
	bool useClips;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_BOOL(useClips)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		[(RASceneList *) THIS_ID setUseClips:useClips];
	MINDBRIX_END
}

ZEND_METHOD(RASceneList, useCurves)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		RETVAL_BOOL([(RASceneList *) THIS_ID useCurves]);
	MINDBRIX_END
}

ZEND_METHOD(RASceneList, setUseCurves)
{
	bool useCurves;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_BOOL(useCurves)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		[(RASceneList *) THIS_ID setUseCurves:useCurves];
	MINDBRIX_END
}

ZEND_METHOD(RASceneList, showOpaques)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		RETVAL_BOOL([(RASceneList *) THIS_ID showOpaques]);
	MINDBRIX_END
}

ZEND_METHOD(RASceneList, setShowOpaques)
{
	bool showOpaques;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_BOOL(showOpaques)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		[(RASceneList *) THIS_ID setShowOpaques:showOpaques];
	MINDBRIX_END
}

ZEND_METHOD(RASceneList, showOutlines)
{
	ZEND_PARSE_PARAMETERS_NONE();

	MINDBRIX_BEGIN
		RETVAL_BOOL([(RASceneList *) THIS_ID showOutlines]);
	MINDBRIX_END
}

ZEND_METHOD(RASceneList, setShowOutlines)
{
	bool showOutlines;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_BOOL(showOutlines)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		[(RASceneList *) THIS_ID setShowOutlines:showOutlines];
	MINDBRIX_END
}

ZEND_METHOD(RASceneList, addList)
{
	zend_object *list;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_OBJ_OF_CLASS(list, mindbrix_ce_RASceneList)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		[(RASceneList *) THIS_ID addList:(RASceneList *) MINDBRIX_ID(list)];
	MINDBRIX_END
}

ZEND_METHOD(RASceneList, addScene)
{
	zend_object *scene;

	ZEND_PARSE_PARAMETERS_START(1, 1)
		Z_PARAM_OBJ_OF_CLASS(scene, mindbrix_ce_RAScene)
	ZEND_PARSE_PARAMETERS_END();

	MINDBRIX_BEGIN
		[(RASceneList *) THIS_ID addScene:(RAScene *) MINDBRIX_ID(scene)];
	MINDBRIX_END
}

ZEND_METHOD(RASceneList, addSceneCtmClip)
{
	zend_object *scene;
	double t[6], r[4];

	ZEND_PARSE_PARAMETERS_START(11, 11)
		Z_PARAM_OBJ_OF_CLASS(scene, mindbrix_ce_RAScene)
		MINDBRIX_PARAM_TRANSFORM(t)
		MINDBRIX_PARAM_RECT(r)
	ZEND_PARSE_PARAMETERS_END();
	if (!mindbrix_finite_each(2, t, 6)) {
		RETURN_THROWS();
	}

	MINDBRIX_BEGIN
		[(RASceneList *) THIS_ID addScene:(RAScene *) MINDBRIX_ID(scene) ctm:MINDBRIX_TRANSFORM(t) clip:MINDBRIX_RECT(r)];
	MINDBRIX_END
}
