package verify;

typedef Report = {
  var passed: Bool;
  var errors: Array<String>;
}

class Verify {
  public static function check(surface: Surface, expectedCount: Int): Report {
    var errors: Array<String> = [];

    var actual = surface.countNodes();
    if (actual == 0) {
      errors.push("WHITE SCREEN: 0 nodes rendered");
      return {passed: false, errors: errors};
    }

    if (actual != expectedCount) {
      errors.push('COUNT: expect ${expectedCount}, got ${actual}');
    }

    return {passed: errors.length == 0, errors: errors};
  }

  public static function paint(surface: Surface, expectedCount: Int,
      renderFn: Void -> Void): Report {
    renderFn();
    #if dev
    var report = check(surface, expectedCount);
    if (!report.passed) {
      trace('[verify-render] FAIL: ${report.errors.join("; ")}');
    }
    return report;
    #else
    return {passed: true, errors: []};
    #end
  }
}
