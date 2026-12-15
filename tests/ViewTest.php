<?php

declare(strict_types=1);

/*
 * RasterizerView driven off-screen: it is never in a window, so nothing appears on screen.
 * displayIfNeeded() makes its layer display once, which asks the delegate for a list. The view's
 * NSView side (display, its layer) and the delegate are ext-appkit's, reached by address, as an app
 * joins the two extensions. Pixels are checked by tests/NativeRenderTest.php.
 */

/** @return array{RasterizerView, ObjCDelegate, ArrayObject} */
function squareView(bool $useCG): array
{
    $calls = new ArrayObject();
    $delegate = new ObjCDelegate('RASceneListDelegate');
    $delegate->on('shouldRedrawAtTime:scale:width:height:', fn () => true);
    $delegate->on('getListAtTime:scale:width:height:', function (float $time, float $scale, float $width, float $height) use ($calls) {
        $calls[] = [$scale, $width, $height];
        $list = RASceneList::initWithScene(sceneWithFill(RAPath::initWithRect(16, 16, 32, 32)));
        $list->setClearColor(RAPaint::initWithGrayAlpha(1, 1));

        return NSObject::fromPointer($list->pointer());
    });

    $view = RasterizerView::initWithFrame(0, 0, 64, 48);
    $view->setUseCG($useCG);
    $view->setListDelegate($delegate->pointer());

    return [$view, $delegate, $calls];
}

function displayOnce(RasterizerView $view): NSView
{
    $ns = NSView::fromPointer($view->pointer());
    $ns->setNeedsDisplay(true);
    $ns->displayIfNeeded();

    return $ns;
}

it('is made by initWithFrame, an NSView to ext-appkit, drawing with Metal by default', function () {
    $view = RasterizerView::initWithFrame(0, 0, 10, 10);
    $ns = NSView::fromPointer($view->pointer());

    expect($view->useCG())->toBeFalse()
        ->and($ns->className())->toBe('RasterizerView')
        ->and($ns->layer()->className())->toBe('RasterizerLayer')
        ->and($view->listDelegate())->toBe(0);
});

it('holds its delegate weakly and answers its address', function () {
    [$view, $delegate] = squareView(false);

    expect($view->listDelegate())->toBe($delegate->pointer());
    $view->setListDelegate(0);
    expect($view->listDelegate())->toBe(0);
});

it('asks the delegate for its list when the Metal layer displays', function () {
    [$view, $delegate, $calls] = squareView(false);

    displayOnce($view);

    expect($calls)->toHaveCount(1)
        ->and($calls[0][1])->toBe(64.0)
        ->and($calls[0][2])->toBe(48.0);
});

it('draws the delegate list into a CGImage with Core Graphics', function () {
    [$view, $delegate, $calls] = squareView(true);

    expect($view->useCG())->toBeTrue();
    $ns = displayOnce($view);

    $contents = $ns->layer()->contents();
    $scale = $calls[0][0];
    expect($ns->layer()->className())->toBe('CALayer')
        ->and($calls)->toHaveCount(1)
        ->and($contents)->toBeInstanceOf(CGImage::class)
        ->and($contents->getWidth())->toBe((int) ceil(64 * $scale))
        ->and($contents->getHeight())->toBe((int) ceil(48 * $scale));
});
