# Technical Design — Self-Verifying Render Pipeline

## Architecture

```
verify/
  Verify.hx       # Core: three checks, ordered by cost
  Overlay.hx      # Debug overlay: expected vs actual wireframe
  sanity.hx       # Entry diagnostic: white-screen detector
```

The renderer calls `Verify.paint(canvas, ir, renderFn)`:
1. Runs `renderFn()` (the actual paint)
2. Runs checks against `canvas` and `ir`
3. On pass: silent (zero cost in prod)
4. On fail: `Overlay.paint(canvas, ir)` draws expected wireframe in red

## The Contract (Derived, Not Declared)

The kernel IR already describes what should be visible. No separate contract:

| IR field | Becomes |
|----------|---------|
| `ir.nodes.length` | expected element count |
| `node.layout.bounds` | expected painted region per node |
| `node.style.colors` | expected non-background pixels |

The verifier reads the IR. The kernel IS the contract. Duplicate specs are a defect.

## The Three Checks

Ordered by cost, cheapest first. Fail-fast on first violation.

### Check 1: Non-Empty (1 pixel readback)
```
count = canvas.countNonBackgroundPixels()
if count == 0: FAIL("WHITE SCREEN")
```
Catches: renderer crash, blank paint, silent exception, canvas context loss.

### Check 2: Node Count (IR nodes vs painted regions)
```
painted = canvas.paintedRegions()    # count of distinct painted areas
expected = ir.nodes.length
if painted != expected: FAIL("COUNT: expect {expected}, got {painted}")
```
Catches: missing elements, collapsed layout, elements painting over each other.

### Check 3: Region Match (bounds vs actual)
```
for node in ir.nodes:
    if !canvas.hasContentAt(node.bounds):
        FAIL("MISS: {node.id} at {node.bounds}")
```
Catches: wrong position, zero-size elements, off-screen render.

## Debug Overlay

On failure, `Overlay.paint(canvas, ir)`:
1. Captures current canvas state (the actual)
2. Draws each `node.layout.bounds` as a red wireframe rectangle
3. Labels each with `node.id`
4. Missing nodes flash; wrong-position nodes show expected + actual boxes

Result: instant visual diagnosis of the gap.

## Production Cost

```haxe
public static function paint(canvas:Canvas, ir:IR, renderFn:Void->Void):Void {
    renderFn();
    #if dev
    var result = check(canvas, ir);
    if (result.failed) Overlay.paint(canvas, ir, result);
    #end
}
```

In production builds (`#if !dev`): `paint()` compiles to just `renderFn()`. Zero overhead.

## Integration Point

Current render entry point (the one producing the white screen today):

```haxe
// Before (silent failure):
render(canvas, ir);

// After (self-verifying):
Verify.paint(canvas, ir, () -> render(canvas, ir));
```

One line change. The renderer now proves itself every frame or screams.

## White Screen Fix (Immediate)

`sanity.hx` — drop into the render entry point TODAY:

```haxe
public static function sanity(canvas:Canvas, ir:IR):Report {
    return {
        hasPaint: canvas.countNonBackgroundPixels() > 0,
        expectedNodes: ir.nodes.length,
        canvasSize: '${canvas.w}x${canvas.h}',
        errors: []
    };
}
```

If `hasPaint == false`, the renderer died silently. The report names the canvas size and expected node count — enough to localize the failure without the full verify pipeline.
