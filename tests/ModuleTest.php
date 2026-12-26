<?php

declare(strict_types=1);

it('loads at the framework version line, depending on no other extension', function () {
    expect(phpversion('mindbrix'))->toBe('0.12.1')
        ->and((new ReflectionExtension('mindbrix'))->getDependencies())->toBe([]);
});
