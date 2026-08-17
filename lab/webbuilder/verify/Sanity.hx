package verify;

typedef SanityReport = {
  var hasPaint: Bool;
  var expectedNodes: Int;
  var actualNodes: Int;
  var errors: Array<String>;
}

class Sanity {
  public static function check(surface: Surface, expectedCount: Int): SanityReport {
    var actual = surface.countNodes();
    var errors: Array<String> = [];

    if (actual == 0)
      errors.push("WHITE SCREEN: zero nodes rendered");
    if (actual != expectedCount)
      errors.push('COUNT MISMATCH: expect ${expectedCount}, got ${actual}');

    return {
      hasPaint: actual > 0,
      expectedNodes: expectedCount,
      actualNodes: actual,
      errors: errors
    };
  }
}
