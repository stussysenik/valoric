package golem;

import golem.Golem;
import kernel.golem.Provider;

// The generation scorecard: N prompts through create + bounded repair, one line
// each, then a pass rate. This is the only honest answer to "is generation
// reliable" — a number produced by the same parser that judges a hand-typed
// document, over prompts nobody tuned the grammar against.
//
// Skips with exit 0 when no key is set, so the subsystem still verifies offline.
class Score {
  // Kept deliberately ordinary: the apps a person would actually ask for, not
  // the apps this algebra happens to be good at. A prompt is not removed
  // because it fails — a failing prompt is the measurement.
  static final PROMPTS = [
    "A shopping list with an item field, an add button and a drop button per row.",
    "A counter with an increase button and a reset button.",
    "A guest list for a party: add a name, tick who replied.",
    "A reading list where I add a book title and mark it finished.",
    "A tip calculator: a bill amount, buttons for 10, 15 and 20 percent, and the tip shown.",
    "A grid of six colour swatches, each one labelled.",
    "A two-player score keeper with a plus button for each player.",
    "A stopwatch showing elapsed time with start and reset.",
    "A recipe view: a title, an ingredient list and a method paragraph.",
    "A password strength meter that reacts as I type."
  ];

  // The few-shot documents. Held here as well as passed to the golem so a
  // proposal identical to an example can be named for what it is.
  static final SHOTS = ["kernel/corpus/todos.json", "kernel/corpus/tracker.json"];

  // The bar. The Nim predecessor scored 7/10 on a larger, looser algebra; the
  // same bar over a closed one is the comparable number.
  static inline var BAR = 7;

  static function main() {
    var p: Provider;
    var k: String;
    switch Golem.pick() {
      case PNone(why): Sys.println('SKIP: $why — the scorecard needs a provider.'); Sys.exit(0); return;
      case PGot(got, gotKey): p = got; k = gotKey;
    }
    var shot = Golem.shots(SHOTS);
    // Canonical bytes of every example, so a proposal that merely returns one
    // is caught by string equality rather than by reading the output. Retrieval
    // dressed as generation is the failure this subsystem is most exposed to:
    // the examples are in the prompt, and the prompts resemble them.
    var copies = [for (s in SHOTS) StringTools.trim(sys.io.File.getContent(s))];

    Sys.println('provider ${Reg.name(p.kind)}  model ${p.model}  cap ${p.cap}');
    Sys.println('${PROMPTS.length} prompts, create + at most 2 repairs each\n');

    var pass = 0;
    var copied = 0;
    var ms = 0.0;
    for (i in 0...PROMPTS.length) {
      var t0 = haxe.Timer.stamp();
      var made = Golem.make(p, k, PROMPTS[i], shot);
      var took = Std.int((haxe.Timer.stamp() - t0) * 1000);
      ms += took;
      var n = i + 1;
      switch made {
        case MApp(bytes, _) if (copies.indexOf(bytes) >= 0):
          copied++;
          Sys.println('$n. COPY  ${took}ms  returned an example verbatim  ${PROMPTS[i]}');
        case MApp(bytes, tries):
          pass++;
          Sys.println('$n. PASS  repairs=$tries  ${took}ms  ${bytes.length}B  ${PROMPTS[i]}');
        case MTrail(trail):
          Sys.println('$n. FAIL  ${took}ms  ${PROMPTS[i]}');
          for (r in trail) Sys.println('       refused: ${r.render()}');
        case MFail(why):
          Sys.println('$n. ERROR ${took}ms  $why');
      }
    }

    var avg = Std.int(ms / PROMPTS.length);
    Sys.println('\nscorecard $pass/${PROMPTS.length} valid  $copied copied  avg ${avg}ms  (${p.model})');
    if (copied > 0) {
      Sys.println('FAIL: $copied proposal(s) returned an example verbatim');
      Sys.exit(1);
    }
    if (pass >= BAR) {
      Sys.println('PASS: $pass/${PROMPTS.length} meets the $BAR/${PROMPTS.length} bar');
    } else {
      Sys.println('FAIL: $pass/${PROMPTS.length} is under the $BAR/${PROMPTS.length} bar');
      Sys.exit(1);
    }
  }
}
