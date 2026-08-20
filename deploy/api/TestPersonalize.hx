package;

// Focused test for the free-tier personalization logic — the load-bearing
// unlock that turns a generic archetype into "your" page. Minimal: only the
// new logic, red-first where it proves something.

class TestPersonalize {
  static function main() {
    var pass = 0, fail = 0;
    function eq(name: String, got: Dynamic, want: Dynamic) {
      if (got == want) { pass++; trace('PASS $name'); }
      else { fail++; trace('FAIL $name — got $got, want $want'); }
    }

    // extractName — the core extraction
    eq('called', Generate.extractName('A ramen bar called Noodle Nirvana in Brooklyn'), 'Noodle Nirvana');
    eq('named', Generate.extractName('A studio named Root Flow'), 'Root Flow');
    eq('called-no-loc', Generate.extractName('A comic shop called Planet Comics'), 'Planet Comics');
    eq('name-is', Generate.extractName('A bakery name is Flour Power on Main St'), 'Flour Power');
    eq('no-name', Generate.extractName('A nice restaurant in Austin'), null);
    eq('empty', Generate.extractName(''), null);

    // personalize — replaces the archetype name EVERYWHERE (headline + body)
    var doc = '{"id":"name","k":"text","content":"Sol y Luna","role":"head"},'
      + '{"id":"ab","k":"text","content":"We opened Sol y Luna in 2019."}';
    var out = Generate.personalize(doc, 'A ramen bar called Noodle Nirvana in Brooklyn');
    eq('personalize-headline', out.indexOf('"content":"Noodle Nirvana"') >= 0, true);
    eq('personalize-body', out.indexOf('We opened Noodle Nirvana in 2019.') >= 0, true);
    eq('personalize-no-placeholder', out.indexOf('Sol y Luna') < 0, true);
    // no name in prompt → archetype stands
    eq('personalize-noop', Generate.personalize(doc, 'something generic'), doc);
    // archetypeName extraction
    eq('archetypeName', Generate.archetypeName(doc), 'Sol y Luna');

    trace('\nRESULT: $pass pass, $fail fail');
    if (fail > 0) throw 'FAIL';
  }
}
