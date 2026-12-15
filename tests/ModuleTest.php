<?php

declare(strict_types=1);

it('loads at the framework version line, depending on no other extension', function () {
    expect(phpversion('mindbrix'))->toBe('0.11.0')
        ->and((new ReflectionExtension('mindbrix'))->getDependencies())->toBe([]);
});

it('loads and draws in a PHP with no other extension enabled', function () {
    $script = '$p = RAPath::initWithRect(0, 0, 10, 10); $s = RAScene::init();'
        .' $s->addFillCtmColorEvenOddClipClipPathBlendMode($p, 1, 0, 0, 1, 0, 0, RAPaint::initWithGrayAlpha(0, 1), false, INF, INF, 0, 0, null, RABlendMode::NORMAL);'
        .' echo json_encode([extension_loaded("appkit"), $s->count(), $p->bounds()]);';
    $out = shell_exec(implode(' ', array_map('escapeshellarg', [
        PHP_BINARY, '-n', '-d', 'extension_dir='.ini_get('extension_dir'), '-d', 'extension=mindbrix', '-r', $script,
    ])));

    expect(json_decode((string) $out, true))->toBe([false, 1, [0, 0, 10, 10]]);
});
