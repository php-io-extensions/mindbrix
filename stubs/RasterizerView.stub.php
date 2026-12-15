<?php

/** @generate-class-entries */

/**
 * An NSView drawing an RASceneList with Metal (or Core Graphics when useCG is true) each display
 * frame while it is in a window. Every method runs on the main thread only. To place it in a window,
 * or to read its layer, hand pointer() to the extension that binds NSView. Its list delegate is an
 * object conforming to RASceneListDelegate, given by address and held weakly: keep it alive.
 *
 * @not-serializable
 */
class RasterizerView
{
    private function __construct() {}

    /** The view's address, for handing it to another extension. */
    public function pointer(): int {}

    /** The RasterizerView at $pointer (another extension's pointer()), trusted to be one; 0 is null. */
    public static function fromPointer(int $pointer): ?static {}

    /** NSView's initWithFrame:, which RasterizerView overrides to make its layer. */
    public static function initWithFrame(float $x, float $y, float $width, float $height): static {}

    /** The delegate's address, 0 when there is none or it was freed. */
    public function listDelegate(): int {}

    /** $listDelegate is the address of an object conforming to RASceneListDelegate, or 0 for none. */
    public function setListDelegate(int $listDelegate): void {}

    public function useCG(): bool {}

    public function setUseCG(bool $useCG): void {}
}
