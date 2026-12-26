<?php

declare(strict_types=1);

// Run by cells.sh with php -n and only mindbrix loaded: a path fills a scene with no other extension.
$path = RAPath::initWithRect(0, 0, 10, 10);
$scene = RAScene::init();
$scene->addFillCtmColorEvenOddClipClipPathBlendMode($path, 1, 0, 0, 1, 0, 0, RAPaint::initWithGrayAlpha(0, 1), false, INF, INF, 0, 0, null, RABlendMode::NORMAL);

exit(! extension_loaded('appkit') && $scene->count() === 1 && $path->bounds() == [0, 0, 10, 10] ? 0 : 1);
