<?php

declare(strict_types=1);

describe('the object model', function () {
    it('declares only Rasterizer\'s classes, on no other extension\'s', function () {
        foreach (['RAPaint', 'RAPath', 'RADraw', 'RAScene', 'RASceneList', 'RasterizerView'] as $class) {
            $reflection = new ReflectionClass($class);

            expect($reflection->getExtensionName())->toBe('mindbrix')
                ->and($reflection->getParentClass())->toBeFalse();
        }
    });

    it('answers one PHP object per native object, and finds it again by address', function () {
        $path = RAPath::initWithRect(0, 0, 10, 10);

        expect(RAPath::fromPointer($path->pointer()))->toBe($path)
            ->and(RAPath::fromPointer(0))->toBeNull();
    });

    it('cannot be constructed with new', function () {
        expect(fn () => new RAPath())->toThrow(Error::class);
    });
});

describe('transforms', function () {
    it('cross as six floats, taken and answered in a, b, c, d, tx, ty order', function () {
        $draw = RADraw::initWithPathCtmColor(RAPath::init(), 1, 2, 3, 4, 5, 6, red());

        expect($draw->ctm())->toBe([1.0, 2.0, 3.0, 4.0, 5.0, 6.0]);
    });
});

describe('RAPaint', function () {
    it('makes every kind of paint', function () {
        $stops = [red(), RAPaint::initWithGrayAlpha(0, 1)];
        $green = NSColor::colorWithRedGreenBlueAlpha(0, 1, 0, 1)->CGColor();

        expect(RAPaint::init())->toBeInstanceOf(RAPaint::class)
            ->and(RAPaint::initWithGrayAlpha(0.5, 1))->toBeInstanceOf(RAPaint::class)
            ->and(RAPaint::initWithHueSaturationValueAlpha(0.3, 1, 1, 1))->toBeInstanceOf(RAPaint::class)
            ->and(RAPaint::initWithCGColor($green->pointer()))->toBeInstanceOf(RAPaint::class)
            ->and(RAPaint::initLinearLocationsStartEnd($stops, [0, 1.0], 0, 0, 10, 0))->toBeInstanceOf(RAPaint::class)
            ->and(RAPaint::initRadialLocationsCenterRadius($stops, [0, 1], 5, 5, 5))->toBeInstanceOf(RAPaint::class);
    });

    it('type-checks the gradient arrays', function () {
        expect(fn () => RAPaint::initLinearLocationsStartEnd([red(), 'blue'], [0, 1], 0, 0, 1, 0))
            ->toThrow(TypeError::class, 'must contain only RAPaint objects')
            ->and(fn () => RAPaint::initRadialLocationsCenterRadius([red(), red()], [0, '1'], 0, 0, 1))
            ->toThrow(TypeError::class, 'must contain only int or float values');
    });

    it('takes a CGImage by address, which addImageCtm draws at the image size', function () {
        $w = 3;
        $h = 2;
        $bytes = str_repeat("\xff\x00\x00\xff", $w * $h);
        $image = CGImage::create($w, $h, 8, 32, $w * 4, CGColorSpace::createWithName(kCGColorSpaceSRGB),
            kCGImageAlphaPremultipliedLast, CGDataProvider::createWithCFData(CFData::create(null, $bytes, strlen($bytes))), null, false, 0);

        $scene = RAScene::init();
        $scene->addImageCtm(RAPaint::initWithCGImage($image->pointer()), 1, 0, 0, 1, 10, 20);

        expect($scene->count())->toBe(1)
            ->and($scene->bounds())->toBe([10.0, 20.0, 3.0, 2.0]);
    });

    it('refuses a null address and an address of another CF type', function () {
        $allocator = CFAllocator::getDefault()->pointer();

        expect(fn () => RAPaint::initWithCGColor(0))->toThrow(ValueError::class, 'must not be a null address')
            ->and(fn () => RAPaint::initWithCGColor($allocator))->toThrow(TypeError::class, 'must be the address of a CGColorRef')
            ->and(fn () => RAPaint::initWithCGImage($allocator))->toThrow(TypeError::class, 'must be the address of a CGImageRef');
    });

    it('ignores a non-image paint in addImageCtm, as Rasterizer does', function () {
        $scene = RAScene::init();
        $scene->addImageCtm(red(), ...IDENTITY);

        expect($scene->count())->toBe(0);
    });
});

describe('RAPath', function () {
    it('reports its bounds once a scene has validated it', function () {
        $path = RAPath::initWithRect(10, 20, 30, 40);
        sceneWithFill($path);

        expect($path->bounds())->toBe([10.0, 20.0, 30.0, 40.0]);
    });

    it('builds from segments', function () {
        $path = RAPath::init();
        $path->moveToY(0, 0);
        $path->lineToY(10, 0);
        $path->quadToY1X2Y2(20, 0, 20, 10);
        $path->cubicToY1X2Y2X3Y3(20, 20, 0, 20, 0, 10);
        $path->close();
        $path->addEllipse(40, 0, 10, 10);
        $path->addRoundedRectCornerWidthCornerHeight(0, 30, 10, 10, 2, 2);
        $path->addRect(60, 60, 5, 5);
        sceneWithFill($path);

        expect($path->bounds())->toBe([0.0, 0.0, 65.0, 65.0]);
    });

    it('makes ellipse and rounded rect paths', function () {
        $ellipse = RAPath::initWithEllipse(0, 0, 20, 10);
        $rounded = RAPath::initWithRoundedRectCornerWidthCornerHeight(5, 5, 10, 10, 3, 3);
        sceneWithFill($ellipse);
        sceneWithFill($rounded);

        expect($ellipse->bounds())->toBe([0.0, 0.0, 20.0, 10.0])
            ->and($rounded->bounds())->toBe([5.0, 5.0, 10.0, 10.0]);
    });

    it('makes a dashed copy, or answers itself for fewer than two lengths', function () {
        $line = RAPath::init();
        $line->moveToY(0, 0);
        $line->lineToY(100, 0);

        $dashed = $line->dashedCopyWithPhaseLengths(0, [10, 10]);

        expect($dashed)->not->toBe($line)
            ->and($line->dashedCopyWithPhaseLengths(0, [10]))->toBe($line);
    });

    it('reads and writes a CGPath by address', function () {
        $cg = CGPath::createMutable();
        $cg->moveToPoint(null, 1, 2);
        $cg->addLineToPoint(null, 4, 2);
        $cg->addLineToPoint(null, 4, 6);
        $cg->closeSubpath();

        $path = RAPath::initWithCGPath($cg->pointer());
        sceneWithFill($path);

        $out = CGPath::createMutable();
        $path->writeToCGPath($out->pointer());
        $back = RAPath::initWithCGPath($out->pointer());
        sceneWithFill($back);

        expect($path->bounds())->toBe([1.0, 2.0, 3.0, 4.0])
            ->and($back->bounds())->toBe([1.0, 2.0, 3.0, 4.0]);
    });

    it('takes only the address of a CGPathRef', function () {
        $allocator = CFAllocator::getDefault()->pointer();

        expect(fn () => RAPath::initWithCGPath($allocator))->toThrow(TypeError::class, 'must be the address of a CGPathRef')
            ->and(fn () => RAPath::init()->addCGPath($allocator))->toThrow(TypeError::class, 'must be the address of a CGPathRef')
            ->and(fn () => RAPath::init()->writeToCGPath($allocator))->toThrow(TypeError::class, 'must be the address of a CGMutablePathRef')
            ->and(fn () => RAPath::init()->addCGPath(0))->toThrow(ValueError::class, 'must not be a null address');
    });
});

describe('RADraw', function () {
    it('starts as Rasterizer makes it', function () {
        $draw = RADraw::init();

        expect($draw->width())->toBe(0.0)
            ->and($draw->evenOdd())->toBeFalse()
            ->and($draw->capStyle())->toBe(RACapStyle::BUTT)
            ->and($draw->joinStyle())->toBe(RAJoinStyle::MITER)
            ->and($draw->blendMode())->toBe(RABlendMode::NORMAL)
            ->and($draw->clipPath())->toBeNull()
            ->and($draw->hidden())->toBeFalse();
    });

    it('round-trips every property', function () {
        $path = RAPath::initWithRect(0, 0, 10, 10);
        $draw = RADraw::initWithPathCtmColor($path, 2, 0, 0, 2, 3, 4, red());
        $clipPath = RAPath::initWithEllipse(0, 0, 5, 5);

        $draw->setWidth(3);
        $draw->setEvenOdd(true);
        $draw->setCapStyle(RACapStyle::ROUND);
        $draw->setJoinStyle(RAJoinStyle::BEVEL);
        $draw->setClip(1, 2, 30, 40);
        $draw->setClipPath($clipPath);
        $draw->setClipEvenOdd(true);
        $draw->setHidden(true);
        $draw->setBlendMode(RABlendMode::LUMINOSITY);
        $draw->setCtm(1, 0, 0, 1, 7, 8);

        expect($draw->width())->toBe(3.0)
            ->and($draw->evenOdd())->toBeTrue()
            ->and($draw->capStyle())->toBe(RACapStyle::ROUND)
            ->and($draw->joinStyle())->toBe(RAJoinStyle::BEVEL)
            ->and($draw->clip())->toBe([1.0, 2.0, 30.0, 40.0])
            ->and($draw->clipPath()->bounds())->toBe($clipPath->bounds())
            ->and($draw->clipEvenOdd())->toBeTrue()
            ->and($draw->hidden())->toBeTrue()
            ->and($draw->blendMode())->toBe(RABlendMode::LUMINOSITY)
            ->and($draw->ctm())->toBe([1.0, 0.0, 0.0, 1.0, 7.0, 8.0])
            ->and($draw->path()->bounds())->toBe($path->bounds())
            ->and($draw->color())->toBeInstanceOf(RAPaint::class);

        $draw->setClipPath(null);
        expect($draw->clipPath())->toBeNull();
    });

    it('reads a null clip back as CGRectInfinite', function () {
        $draw = RADraw::init();
        $draw->setClip(...NO_CLIP);

        expect($draw->clip()[2])->toBe(PHP_FLOAT_MAX);
    });

    it('round-trips every cap style, join style and blend mode', function () {
        $draw = RADraw::init();
        foreach (RACapStyle::cases() as $cap) {
            $draw->setCapStyle($cap);
            expect($draw->capStyle())->toBe($cap);
        }
        expect(RAJoinStyle::cases())->toBe([RAJoinStyle::MITER, RAJoinStyle::ROUND, RAJoinStyle::BEVEL]);
        foreach (RAJoinStyle::cases() as $join) {
            $draw->setJoinStyle($join);
            expect($draw->joinStyle())->toBe($join);
        }
        foreach (RABlendMode::cases() as $mode) {
            $draw->setBlendMode($mode);
            expect($draw->blendMode())->toBe($mode);
        }
    });

    it('stores a negative width, which Rasterizer draws at device width', function () {
        $draw = RADraw::init();
        $draw->setWidth(-1);

        expect($draw->width())->toBe(-1.0);
    });
});

describe('RAScene', function () {
    it('counts and bounds its fills and strokes', function () {
        $scene = sceneWithFill(RAPath::initWithRect(0, 0, 10, 10));
        $line = RAPath::init();
        $line->moveToY(20, 20);
        $line->lineToY(40, 20);
        $scene->addStrokeCtmColorWidthCapStyleJoinStyleClipClipPathBlendMode(
            $line, 1, 0, 0, 1, 0, 0, red(), 2, RACapStyle::BUTT, RAJoinStyle::MITER, INF, INF, 0, 0, null, RABlendMode::NORMAL,
        );
        $scene->addDraw(RADraw::initWithPathCtmColor(RAPath::initWithRect(50, 50, 5, 5), ...[...IDENTITY, red()]));

        expect($scene->count())->toBe(3)
            ->and($scene->bounds())->toBe([0.0, 0.0, 55.0, 55.0]);
    });

    it('lays out an NSAttributedString given by address', function () {
        $string = NSAttributedString::initWithStringAttributes('Hello', [NSFontAttributeName => NSFont::systemFontOfSizeWeight(20, 0)]);
        $scene = RAScene::init();

        $used = $scene->addTextInRectCtmClip($string->pointer(), 0, 0, 200, 50, ...[...IDENTITY, ...NO_CLIP]);

        expect($scene->count())->toBeGreaterThan(0)
            ->and($used[2])->toBeGreaterThan(0.0)
            ->and($used[3])->toBeGreaterThan(0.0);
    });

    it('refuses text at an address that is no NSAttributedString', function () {
        $scene = RAScene::init();
        $other = NSColor::colorWithRedGreenBlueAlpha(0, 0, 0, 1)->pointer();

        expect(fn () => $scene->addTextInRectCtmClip($other, 0, 0, 10, 10, ...[...IDENTITY, ...NO_CLIP]))
            ->toThrow(TypeError::class, 'must be the address of an NSAttributedString')
            ->and(fn () => $scene->addTextInRectCtmClip(0, 0, 0, 10, 10, ...[...IDENTITY, ...NO_CLIP]))
            ->toThrow(ValueError::class, 'must not be a null address');
    });

    it('imports an SVG', function () {
        $svg = tempFile('.svg', '<svg xmlns="http://www.w3.org/2000/svg" width="40" height="30"><rect x="5" y="5" width="20" height="10" fill="red"/></svg>');
        $scene = RAScene::init();

        $scene->addSvgFromUrl('file://'.$svg);

        expect($scene->count())->toBe(1);
    });

    it('counts and imports PDF pages', function () {
        $pdf = 'file://'.pdfFile(2);
        $scene = RAScene::init();

        expect(RAScene::pdfPageCountFromUrl($pdf))->toBe(2);
        $scene->addPdfFromUrlPageIndex($pdf, 1);
        expect($scene->count())->toBeGreaterThan(0);
    });

    it('refuses a string NSURL cannot read', function () {
        expect(fn () => RAScene::pdfPageCountFromUrl(''))->toThrow(ValueError::class, 'must be a URL NSURL can read');
    });

    it('updates draws in a clamped range through the block', function () {
        $scene = sceneWithFill(RAPath::initWithRect(0, 0, 10, 10));
        $scene->addDraw(RADraw::initWithPathCtmColor(RAPath::initWithRect(0, 0, 5, 5), ...[...IDENTITY, red()]));
        $seen = [];

        $scene->updateDrawsInRangeUsingBlock(0, 100, function (int $index, RADraw $draw) use (&$seen) {
            $seen[] = $index;
            $draw->setHidden($index === 1);

            return $index === 1;
        });

        $hidden = [];
        $scene->updateDrawsInRangeUsingBlock(0, 2, function (int $index, RADraw $draw) use (&$hidden) {
            $hidden[$index] = $draw->hidden();

            return false;
        });
        expect($seen)->toBe([0, 1])->and($hidden)->toBe([false, true]);
    });

    it('refuses a negative location or length', function () {
        $scene = RAScene::init();

        expect(fn () => $scene->updateDrawsInRangeUsingBlock(-1, 1, fn () => false))->toThrow(ValueError::class, 'must not be negative')
            ->and(fn () => $scene->updateDrawsInRangeUsingBlock(0, -1, fn () => false))->toThrow(ValueError::class, 'must not be negative');
    });

    it('detaches a draw kept past the block from the scene', function () {
        $scene = sceneWithFill(RAPath::initWithRect(0, 0, 10, 10));
        $kept = null;
        $scene->updateDrawsInRangeUsingBlock(0, 1, function (int $index, RADraw $draw) use (&$kept) {
            $kept = $draw;

            return false;
        });

        $kept->setWidth(9);
        $width = null;
        $scene->updateDrawsInRangeUsingBlock(0, 1, function (int $index, RADraw $draw) use (&$width) {
            $width = $draw->width();

            return false;
        });

        expect($kept->width())->toBe(9.0)->and($width)->toBe(0.0);
    });

    it('raises MindbrixException when the block adds to the scene', function () {
        $scene = sceneWithFill(RAPath::initWithRect(0, 0, 10, 10));

        expect(fn () => $scene->updateDrawsInRangeUsingBlock(0, 1, fn (int $i, RADraw $d) => $scene->addDraw(RADraw::init())))
            ->toThrow(MindbrixException::class, 'NSInternalInconsistencyException');
        $scene->addDraw(RADraw::init());
        expect($scene->count())->toBe(2);
    });

    it('stops calling the block once it throws', function () {
        $scene = sceneWithFill(RAPath::initWithRect(0, 0, 10, 10));
        $scene->addDraw(RADraw::init());
        $calls = 0;

        expect(function () use ($scene, &$calls) {
            $scene->updateDrawsInRangeUsingBlock(0, 2, function () use (&$calls) {
                $calls++;
                throw new RuntimeException('stop');
            });
        })->toThrow(RuntimeException::class, 'stop');
        expect($calls)->toBe(1);
    });
});

describe('RASceneList', function () {
    it('round-trips its properties and holds scenes', function () {
        $scene = sceneWithFill(RAPath::initWithRect(0, 0, 10, 10));
        $list = RASceneList::initWithScene($scene);
        $list->setCtm(1, 0, 0, 1, 3, 4);
        $list->setClearColor(RAPaint::initWithGrayAlpha(1, 1));
        $list->setUseClips(false);
        $list->setUseCurves(true);
        $list->setShowOpaques(true);
        $list->setShowOutlines(true);

        $inner = RASceneList::init();
        $inner->addScene($scene);
        $inner->addSceneCtmClip($scene, 1, 0, 0, 1, 100, 0, ...NO_CLIP);
        $list->addList($inner);

        expect($list->ctm()[4])->toBe(3.0)
            ->and($list->clearColor())->toBeInstanceOf(RAPaint::class)
            ->and($list->useClips())->toBeFalse()
            ->and($list->useCurves())->toBeTrue()
            ->and($list->showOpaques())->toBeTrue()
            ->and($list->showOutlines())->toBeTrue()
            ->and($inner->bounds())->toBe([0.0, 0.0, 110.0, 10.0]);
    });
});
