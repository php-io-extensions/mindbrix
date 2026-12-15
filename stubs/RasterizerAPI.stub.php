<?php

/** @generate-class-entries */

/** An NSException Rasterizer or AppKit raised during a call: the message is "name: reason". */
final class MindbrixException extends RuntimeException {}

/** RACapStyle: kCapButt, kCapSquare, kCapRound. */
enum RACapStyle: int
{
    case BUTT = 0;
    case SQUARE = 1;
    case ROUND = 2;
}

/** RAJoinStyle: kJoinMiter, kJoinRound, kJoinBevel. */
enum RAJoinStyle: int
{
    case MITER = 0;
    case ROUND = 1;
    case BEVEL = 2;
}

/** RABlendMode: CGBlendMode's separable and non-separable modes, kRABlendNormal … kRABlendLuminosity. */
enum RABlendMode: int
{
    case NORMAL = 0;
    case MULTIPLY = 1;
    case SCREEN = 2;
    case OVERLAY = 3;
    case DARKEN = 4;
    case LIGHTEN = 5;
    case COLOR_DODGE = 6;
    case COLOR_BURN = 7;
    case SOFT_LIGHT = 8;
    case HARD_LIGHT = 9;
    case DIFFERENCE = 10;
    case EXCLUSION = 11;
    case HUE = 12;
    case SATURATION = 13;
    case COLOR = 14;
    case LUMINOSITY = 15;
}

/**
 * A struct crosses as its fields: a CGRect as x, y, width, height, a CGPoint as x, y, a
 * CGAffineTransform as a, b, c, d, tx, ty. One returned is a list of those floats in that order.
 * An Apple object another extension holds (a CGColor, a CGImage, a CGPath, an NSAttributedString)
 * crosses as its address, that extension's pointer().
 *
 * @not-serializable
 */
class RAPaint
{
    private function __construct() {}

    /** The object's address, for handing it to another extension. */
    public function pointer(): int {}

    /** The RAPaint at $pointer (another extension's pointer()), trusted to be one; 0 is null. */
    public static function fromPointer(int $pointer): ?static {}

    public static function init(): static {}

    public static function initWithGrayAlpha(float $gray, float $alpha): static {}

    public static function initWithHueSaturationValueAlpha(float $hue, float $saturation, float $value, float $alpha): static {}

    public static function initWithRedGreenBlueAlpha(float $red, float $green, float $blue, float $alpha): static {}

    /** $cgColor is a CGColorRef's address; 0 is a ValueError, another CF type a TypeError. */
    public static function initWithCGColor(int $cgColor): static {}

    /**
     * @param array $colors RAPaint objects
     * @param array $locations ints or floats, one per colour
     */
    public static function initLinearLocationsStartEnd(array $colors, array $locations, float $startX, float $startY, float $endX, float $endY): static {}

    /**
     * @param array $colors RAPaint objects
     * @param array $locations ints or floats, one per colour
     */
    public static function initRadialLocationsCenterRadius(array $colors, array $locations, float $centerX, float $centerY, float $radius): static {}

    /** $cgImage is a CGImageRef's address; 0 is a ValueError, another CF type a TypeError. */
    public static function initWithCGImage(int $cgImage): static {}
}

/**
 * @not-serializable
 */
class RAPath
{
    private function __construct() {}

    /** The object's address, for handing it to another extension. */
    public function pointer(): int {}

    /** The RAPath at $pointer (another extension's pointer()), trusted to be one; 0 is null. */
    public static function fromPointer(int $pointer): ?static {}

    public static function init(): static {}

    /** @return array{0: float, 1: float, 2: float, 3: float} x, y, width, height */
    public function bounds(): array {}

    /** $cgPath is a CGPathRef's address; 0 is a ValueError, another CF type a TypeError. */
    public static function initWithCGPath(int $cgPath): static {}

    public static function initWithRect(float $x, float $y, float $width, float $height): static {}

    public static function initWithEllipse(float $x, float $y, float $width, float $height): static {}

    public static function initWithRoundedRectCornerWidthCornerHeight(float $x, float $y, float $width, float $height, float $cornerWidth, float $cornerHeight): static {}

    public function moveToY(float $x, float $y): void {}

    public function lineToY(float $x, float $y): void {}

    public function quadToY1X2Y2(float $x1, float $y1, float $x2, float $y2): void {}

    public function cubicToY1X2Y2X3Y3(float $x1, float $y1, float $x2, float $y2, float $x3, float $y3): void {}

    public function close(): void {}

    /** $path is a CGPathRef's address; 0 is a ValueError, another CF type a TypeError. */
    public function addCGPath(int $path): void {}

    /** $path is a CGMutablePathRef's address; 0 is a ValueError, another CF type a TypeError. */
    public function writeToCGPath(int $path): void {}

    public function addRect(float $x, float $y, float $width, float $height): void {}

    public function addEllipse(float $x, float $y, float $width, float $height): void {}

    public function addRoundedRectCornerWidthCornerHeight(float $x, float $y, float $width, float $height, float $cornerWidth, float $cornerHeight): void {}

    /** @param array $lengths ints or floats */
    public function dashedCopyWithPhaseLengths(float $phase, array $lengths): RAPath {}
}

/**
 * A draw: make one to add with RAScene::addDraw(), or edit a scene's draws in place with
 * RAScene::updateDrawsInRangeUsingBlock().
 *
 * @not-serializable
 */
class RADraw
{
    private function __construct() {}

    /** The object's address, for handing it to another extension. */
    public function pointer(): int {}

    /** The RADraw at $pointer (another extension's pointer()), trusted to be one; 0 is null. */
    public static function fromPointer(int $pointer): ?static {}

    public static function init(): static {}

    public static function initWithPathCtmColor(RAPath $path, float $a, float $b, float $c, float $d, float $tx, float $ty, RAPaint $color): static {}

    public function path(): RAPath {}

    public function setPath(RAPath $path): void {}

    /** @return array{0: float, 1: float, 2: float, 3: float, 4: float, 5: float} a, b, c, d, tx, ty */
    public function ctm(): array {}

    public function setCtm(float $a, float $b, float $c, float $d, float $tx, float $ty): void {}

    public function color(): RAPaint {}

    public function setColor(RAPaint $color): void {}

    /** 0 fills, < 0 device width, > 0 draw width. */
    public function width(): float {}

    public function setWidth(float $width): void {}

    public function evenOdd(): bool {}

    public function setEvenOdd(bool $evenOdd): void {}

    public function capStyle(): RACapStyle {}

    public function setCapStyle(RACapStyle $capStyle): void {}

    public function joinStyle(): RAJoinStyle {}

    public function setJoinStyle(RAJoinStyle $joinStyle): void {}

    /**
     * Empty, null or infinite clips nothing.
     *
     * @return array{0: float, 1: float, 2: float, 3: float} x, y, width, height
     */
    public function clip(): array {}

    public function setClip(float $x, float $y, float $width, float $height): void {}

    public function clipPath(): ?RAPath {}

    public function setClipPath(?RAPath $clipPath): void {}

    /** The clip path's fill rule, else non-zero. */
    public function clipEvenOdd(): bool {}

    public function setClipEvenOdd(bool $clipEvenOdd): void {}

    /** Hidden draws keep their index, but are not drawn. */
    public function hidden(): bool {}

    public function setHidden(bool $hidden): void {}

    public function blendMode(): RABlendMode {}

    public function setBlendMode(RABlendMode $blendMode): void {}
}

/**
 * @not-serializable
 */
class RAScene
{
    private function __construct() {}

    /** The object's address, for handing it to another extension. */
    public function pointer(): int {}

    /** The RAScene at $pointer (another extension's pointer()), trusted to be one; 0 is null. */
    public static function fromPointer(int $pointer): ?static {}

    public static function init(): static {}

    /** @return array{0: float, 1: float, 2: float, 3: float} x, y, width, height */
    public function bounds(): array {}

    public function count(): int {}

    public function addDraw(RADraw $draw): void {}

    public function addImageCtm(RAPaint $image, float $a, float $b, float $c, float $d, float $tx, float $ty): void {}

    public function addFillCtmColorEvenOddClipClipPathBlendMode(
        RAPath $path,
        float $a, float $b, float $c, float $d, float $tx, float $ty,
        RAPaint $color,
        bool $evenOdd,
        float $clipX, float $clipY, float $clipWidth, float $clipHeight,
        ?RAPath $clipPath,
        RABlendMode $blendMode,
    ): void {}

    public function addStrokeCtmColorWidthCapStyleJoinStyleClipClipPathBlendMode(
        RAPath $path,
        float $a, float $b, float $c, float $d, float $tx, float $ty,
        RAPaint $color,
        float $width,
        RACapStyle $capStyle,
        RAJoinStyle $joinStyle,
        float $clipX, float $clipY, float $clipWidth, float $clipHeight,
        ?RAPath $clipPath,
        RABlendMode $blendMode,
    ): void {}

    /**
     * $string is an NSAttributedString's address; 0 is a ValueError, another class a TypeError. Core Text
     * lays it out in the rect; the rect the text took comes back.
     *
     * @return array{0: float, 1: float, 2: float, 3: float} x, y, width, height
     */
    public function addTextInRectCtmClip(
        int $string,
        float $x, float $y, float $width, float $height,
        float $a, float $b, float $c, float $d, float $tx, float $ty,
        float $clipX, float $clipY, float $clipWidth, float $clipHeight,
    ): array {}

    /** $url is a URL string ("file:///…"); one NSURL cannot read is a ValueError. */
    public static function pdfPageCountFromUrl(string $url): int {}

    /**
     * $url is a URL string ("file:///…"); one NSURL cannot read is a ValueError.
     *
     * @return array{0: float, 1: float, 2: float, 3: float, 4: float, 5: float} a, b, c, d, tx, ty
     */
    public function addPdfFromUrlPageIndex(string $url, int $pageIndex): array {}

    /**
     * $url is a URL string ("file:///…"); one NSURL cannot read is a ValueError.
     *
     * @return array{0: float, 1: float, 2: float, 3: float, 4: float, 5: float} a, b, c, d, tx, ty
     */
    public function addSvgFromUrl(string $url): array {}

    /**
     * Calls $block(int $index, RADraw $draw): bool for each draw from $location for $length draws,
     * clamped to count, to read or edit it; it returns true if it changed the draw. The RADraw is the
     * scene's draw only during that call. A negative location or length is a ValueError. Adding to
     * the scene from the block raises MindbrixException (NSInternalInconsistencyException).
     */
    public function updateDrawsInRangeUsingBlock(int $location, int $length, callable $block): void {}
}

/**
 * @not-serializable
 */
class RASceneList
{
    private function __construct() {}

    /** The object's address, for handing it to another extension. */
    public function pointer(): int {}

    /** The RASceneList at $pointer (another extension's pointer()), trusted to be one; 0 is null. */
    public static function fromPointer(int $pointer): ?static {}

    public static function init(): static {}

    public static function initWithScene(RAScene $scene): static {}

    /** @return array{0: float, 1: float, 2: float, 3: float} x, y, width, height */
    public function bounds(): array {}

    /** @return array{0: float, 1: float, 2: float, 3: float, 4: float, 5: float} a, b, c, d, tx, ty */
    public function ctm(): array {}

    public function setCtm(float $a, float $b, float $c, float $d, float $tx, float $ty): void {}

    public function clearColor(): RAPaint {}

    public function setClearColor(RAPaint $clearColor): void {}

    public function useClips(): bool {}

    public function setUseClips(bool $useClips): void {}

    public function useCurves(): bool {}

    public function setUseCurves(bool $useCurves): void {}

    public function showOpaques(): bool {}

    public function setShowOpaques(bool $showOpaques): void {}

    public function showOutlines(): bool {}

    public function setShowOutlines(bool $showOutlines): void {}

    public function addList(RASceneList $list): void {}

    public function addScene(RAScene $scene): void {}

    public function addSceneCtmClip(
        RAScene $scene,
        float $a, float $b, float $c, float $d, float $tx, float $ty,
        float $clipX, float $clipY, float $clipWidth, float $clipHeight,
    ): void {}
}
