# Spec: Self-Verifying Render Pipeline

## ADDED Requirements

### Requirement: White Screen Detection
SHALL the system detect when the renderer produces zero visible pixels.

#### Scenario: Blank canvas detected
- GIVEN a canvas with IR containing 5 nodes
- WHEN `Verify.paint()` runs after render
- THEN `countNonBackgroundPixels() == 0` triggers `FAIL("WHITE SCREEN")`

#### Scenario: Non-blank canvas passes
- GIVEN a canvas with painted content
- WHEN `Verify.paint()` runs after render
- THEN check 1 passes silently

### Requirement: Node Count Verification
SHALL the system verify that the number of painted regions matches the IR node count.

#### Scenario: Missing element detected
- GIVEN IR with 7 nodes but canvas shows 4 painted regions
- WHEN check 2 runs
- THEN `FAIL("COUNT: expect 7, got 4")` is returned

#### Scenario: Correct count passes
- GIVEN IR with 5 nodes and canvas shows 5 painted regions
- WHEN check 2 runs
- THEN check 2 passes silently

### Requirement: Region Match Verification
SHALL the system verify that each IR node has painted content at its expected bounds.

#### Scenario: Element at wrong position detected
- GIVEN a node `btn` with bounds `{x:100, y:200, w:80, h:32}`
- WHEN canvas has no painted content at `(100, 200, 80, 32)`
- THEN `FAIL("MISS: btn at {x:100,y:200,w:80,h:32}")` is returned

#### Scenario: All elements in correct positions
- GIVEN IR with 3 nodes, each with bounds matching painted regions
- WHEN check 3 runs
- THEN check 3 passes silently

### Requirement: Debug Overlay on Failure
SHALL the system render a visual diff when any check fails.

#### Scenario: Overlay shows expected wireframe
- GIVEN a verify failure for node `title`
- WHEN `Overlay.paint(canvas, ir, result)` runs
- THEN a red wireframe rectangle is drawn at `title.layout.bounds` with label `title`

#### Scenario: Overlay does not appear on pass
- GIVEN all checks pass
- WHEN `Verify.paint()` completes
- THEN no overlay is rendered

### Requirement: Zero Production Cost
SHALL the verify pipeline compile to zero overhead in production builds.

#### Scenario: Dev mode runs checks
- GIVEN `#if dev` is active
- WHEN `Verify.paint()` is called
- THEN all three checks execute

#### Scenario: Production mode skips checks
- GIVEN `#if dev` is NOT active (production build)
- WHEN `Verify.paint()` is called
- THEN only `renderFn()` executes; checks are compiled out

### Requirement: Kernel IR as Sole Contract
SHALL the verifier derive all expectations from the kernel IR with no separate contract definition.

#### Scenario: No duplicate spec
- GIVEN any IR document
- WHEN `Verify.paint()` runs
- THEN expected node count, regions, and bounds come exclusively from `ir.nodes`

#### Scenario: IR change automatically updates contract
- GIVEN an IR with 3 nodes, then a 4th node is added
- WHEN `Verify.paint()` runs on the updated IR
- THEN expected count is now 4 without any contract file change

### Requirement: Sanity Diagnostic
SHALL a minimal diagnostic function detect white-screen conditions at the render entry point.

#### Scenario: Sanity reports white screen
- GIVEN a canvas with zero painted pixels
- WHEN `sanity(canvas, ir)` is called
- THEN `hasPaint == false` and `errors` contains a white-screen message

#### Scenario: Sanity reports healthy render
- GIVEN a canvas with painted content matching IR node count
- WHEN `sanity(canvas, ir)` is called
- THEN `hasPaint == true` and `errors` is empty
