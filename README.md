# ext-mindbrix

1:1 PHP bindings of [mindbrix/Rasterizer](https://github.com/mindbrix/Rasterizer), a GPU vector renderer for macOS built on Metal. Paths, paints, gradients, images, text, SVG and PDF go into scenes; a `RasterizerView` draws a list of scenes each display frame.

The extension is named `mindbrix` so it is not confused with other rasterizers. Rasterizer is compiled in from `lib/Rasterizer` (commit `58ffc36`, the `fixes` branch, with one local fix for a curve-subdivision hang, offered upstream); nothing else needs installing. mindbrix depends on no other extension: it declares only Rasterizer's own classes, takes Core Graphics structs as their fields and Apple objects by address, so it loads beside ext-appkit without either knowing the other.

## Basic usage

```php
<?php

$scene = RAScene::init();
$scene->addFillCtmColorEvenOddClipClipPathBlendMode(
    RAPath::initWithRoundedRectCornerWidthCornerHeight(20, 20, 160, 80, 12, 12),
    1, 0, 0, 1, 0, 0,                // the CGAffineTransform's a, b, c, d, tx, ty
    RAPaint::initLinearLocationsStartEnd(
        [RAPaint::initWithRedGreenBlueAlpha(1, 0.4, 0, 1), RAPaint::initWithRedGreenBlueAlpha(0.6, 0, 1, 1)],
        [0, 1],
        20, 0,
        180, 0,
    ),
    false,
    INF, INF, 0, 0,                  // CGRectNull: no clip
    null,
    RABlendMode::NORMAL,
);

$list = RASceneList::initWithScene($scene);
$list->setClearColor(RAPaint::initWithGrayAlpha(1, 1));

// The view asks its delegate for a list each frame and holds the delegate weakly: keep $delegate.
// Here the delegate is ext-appkit's ObjCDelegate, handed over by address; it answers the list
// boxed by appkit, and $list keeps the list alive while its address crosses.
$delegate = new ObjCDelegate('RASceneListDelegate');
$delegate->on('shouldRedrawAtTime:scale:width:height:', fn () => false);
$delegate->on('getListAtTime:scale:width:height:', fn () => NSObject::fromPointer($list->pointer()));

$view = RasterizerView::initWithFrame(0, 0, 200, 120);
$view->setListDelegate($delegate->pointer());
// Put the view in a window through ext-appkit, which takes it by address; it draws while in a window.
echo NSView::fromPointer($view->pointer())->layer()->className(), "\n";   // RasterizerLayer
```

## Requirements

- macOS 14 or later with a Metal GPU. Rasterizer renders only through Metal; there is no Linux build.
- PHP 8.4 or later, NTS or ZTS.
- Xcode Command Line Tools (clang, the macOS SDK). Homebrew's PHP ships `phpize` and `php-config`. No offline Metal compiler is needed: the shaders are compiled at run time by macOS.

## Installation

### With PHP PIE (recommended)

```bash
pie install php-io-extensions/mindbrix
```

PIE installs into the PHP that is first on `PATH`. For another one, such as the thread-safe `php@8.4-zts`, put its `bin` first:

```bash
PATH="$(brew --prefix php@8.4-zts)/bin:$PATH" pie install php-io-extensions/mindbrix
```

### Manually (install script)

```bash
./install-macos.sh                      # Homebrew php@8.4 (NTS) and php@8.4-zts
./install-macos.sh /path/to/bin/php     # a specific PHP
```

It builds in a temporary copy, installs `mindbrix.so` into each PHP's `extension_dir`, signs it ad hoc and enables it with `30-mindbrix.ini`.

### Manually (phpize)

```bash
phpize
./configure --enable-mindbrix
make
sudo make install
echo 'extension=mindbrix' > "$(php -r 'echo PHP_CONFIG_FILE_SCAN_DIR;')/30-mindbrix.ini"
```

### Verify

```bash
php --ri mindbrix
```

```
mindbrix support => enabled
Version => 0.12.0
mindbrix/Rasterizer => 58ffc36 + curve-subdivision patch
```

## The vendored Rasterizer is modified on purpose

`lib/Rasterizer` is not this project's code. It is [mindbrix/Rasterizer](https://github.com/mindbrix/Rasterizer), copied in at commit `58ffc36` of its `fixes` branch and compiled into `mindbrix.so`, so the binding and the library it binds are always one build. This copy differs from upstream in two deliberate ways:

- **One source edit.** Seven lines in `lib/Rasterizer/Package/Sources/RasterizerCpp/include/Rasterizer.hpp` change `GeometryWriter::Cubic` and `GeometryWriter::Quadratic`. Upstream counts curve subdivisions in a float and loops until the count reaches zero; a non-finite count never does, so the process hangs and grows until it is killed. Here such a count becomes 1 and the curve is drawn as one piece. The fix has been offered upstream.
- **One call rewritten at compile time.** No file is edited for this. `src/prelude.h` is force-included into `RasterizerLayer.mm` and turns its `newDefaultLibrary` call into `newLibraryWithSource:` over the shader source in `src/shaders.inc`, because PHP has no app bundle holding a compiled Metal library.

### For agents that sync upstream into this repository

- **Never copy upstream's `Rasterizer.hpp` over this one.** It is the one file under `lib/Rasterizer` that must not be taken as upstream ships it.
- **Merge upstream's changes into it and keep the patch.** The rest of Rasterizer includes this header, so leaving it stale breaks the build once upstream changes it. The patch is the three places that name `kMaxCount`: its declaration in `GeometryWriter`, and one `if (!(count <= kMaxCount)) count = 1.f;` in each of `Quadratic` and `Cubic`.
- **If the patch no longer applies, stop and report.** Do not drop it and do not guess a new form.
- **Drop the patch only when upstream carries the fix itself**, and then update `PHP_MINDBRIX_RASTERIZER_COMMIT` in `php_mindbrix.h` so it no longer says `+ curve-subdivision patch`.
- **Every other file under `lib/Rasterizer` is taken from upstream unchanged.** After any sync, run `php tools/shaders.php` to regenerate `src/shaders.inc`; `tests/ShadersTest.php` fails while it is stale.

Nothing else in `lib/Rasterizer` is changed, and nothing else should be. `php --ri mindbrix` reports the commit and the patch together. Details are in [`.okf/architecture/safety.md`](.okf/architecture/safety.md) and [`.okf/architecture/shaders.md`](.okf/architecture/shaders.md).

## API

Every class, selector and enum in Rasterizer's public headers (`RasterizerAPI.h`, `RasterizerView.h`): `RAPaint`, `RAPath`, `RADraw`, `RAScene`, `RASceneList`, `RasterizerView`, `RACapStyle`, `RAJoinStyle`, `RABlendMode`. The C++ core is not public API and is not bound. See [`stubs/`](stubs) for every signature.

### Translations

- **Names.** One method per selector, its keywords joined in camelCase: `addStroke:ctm:color:width:capStyle:joinStyle:clip:clipPath:blendMode:` is `addStrokeCtmColorWidthCapStyleJoinStyleClipClipPathBlendMode()`, `moveTo:y:` is `moveToY()`. `init…` selectors are static and return the class they are called on; `init()` is the plain `-init` each class is made with. Properties are a getter named as the property and a `set…` setter.
- **Objects.** Every class is a root class on mindbrix's own object model: one PHP object per native object, retained while PHP holds it, with `pointer()` (its address, for handing it to another extension) and `fromPointer()` (the PHP object of an address, null for 0). `new` is refused; the `init…` methods make them.
- **Structs as their fields.** A `CGAffineTransform` is six floats in `a, b, c, d, tx, ty` order, a `CGRect` four (`x, y, width, height`), a `CGPoint` two and an `NSRange` two ints. A method answering one answers a list of its fields.
- **Apple objects by address.** A `CGColorRef`, `CGImageRef`, `CGPathRef`, `CGMutablePathRef` or `NSAttributedString *` is an int address, checked against its CF type ID or Objective-C class: 0 is a `ValueError`, another type a `TypeError`. The caller holds the object while its address crosses. An `NSURL` is a URL string. The list delegate is the address of an object conforming to `RASceneListDelegate`, 0 for none. `NSArray<RAPaint *>` is a PHP list of `RAPaint`; `NSArray<NSNumber *>` a list of ints and floats. A draw's `width` is 0 to fill, less than 0 for a device-space width, greater than 0 for a user-space width.
- **Enums** are int-backed PHP enums named after the Objective-C enum, cases upper case without the prefix: `kCapRound` is `RACapStyle::ROUND`, `kJoinBevel` is `RAJoinStyle::BEVEL`, `kRABlendColorDodge` is `RABlendMode::COLOR_DODGE`.
- **Clips.** `CGRectNull`, an empty rect or `CGRectInfinite` clips nothing; `INF, INF, 0, 0` is `CGRectNull`.
- **Bounds.** Rasterizer computes a path's bounds when a scene validates it, so `RAPath::bounds()` is an empty box until the path has been added to a scene.

### Callbacks

- **The list delegate.** `RasterizerView` asks an `RASceneListDelegate` for its list. `setListDelegate()` takes its address; any Objective-C object conforming to the protocol works, for example ext-appkit's `new ObjCDelegate('RASceneListDelegate')` with `on()` for `shouldRedrawAtTime:scale:width:height:` (return true to redraw on the next display frame) and `getListAtTime:scale:width:height:` (return the list, boxed by appkit with `NSObject::fromPointer($list->pointer())`). The view calls it on the main thread, from its display link while it is in a window, or from `displayIfNeeded()`. It holds the delegate weakly.
- **The update block.** `RAScene::updateDrawsInRangeUsingBlock()` calls `fn (int $index, RADraw $draw): bool` for each draw in the range, inline. The draw is the scene's own only during that call; return true when you changed it. Adding to the scene from inside raises `MindbrixException`. Once the callable throws, the remaining draws are left alone and the exception continues after the call.

### Errors

Geometry must be finite: an INF or NaN path coordinate, shape rect, corner size, transform field, stroke width or dash raises `ValueError` (clip rects still take `CGRectNull`). An Objective-C exception Rasterizer raises becomes `MindbrixException`. A URL with no path is a `ValueError`, since Rasterizer opens the URL's path. Arguments of the wrong type or with unset properties raise `TypeError` or `ValueError` before Rasterizer is called. `RasterizerView`'s methods are gated to the main thread, as AppKit views are.

## Running the test suite

```bash
composer install
php -d memory_limit=128M vendor/bin/pest
```

The suite is Pest 5 and needs ext-appkit 0.12 in the same PHP: the tests join a view and its delegate to AppKit by address. mindbrix itself loads without it.

Nothing appears on screen: views are drawn off-screen. `tests/NativeRenderTest.php` compiles a small program from the extension's own sources to read back the pixels of both render paths (Metal and Core Graphics), which PHP has no API for; it needs clang. `php tools/sweep.php` is the crash sweep: every method with edge-case arguments, each in its own process, followed by a render of what it touched.

## Security

See [SECURITY.md](SECURITY.md).

## License

MIT, see [LICENSE](LICENSE). Rasterizer is MIT, see [`lib/Rasterizer/LICENSE.txt`](lib/Rasterizer/LICENSE.txt).
