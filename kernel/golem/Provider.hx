package kernel.golem;

// Closed. A provider is one branch and the compiler enumerates every switch
// that must answer for a new one, so no call site outside this file names a
// provider by string and none is special-cased in control flow.
enum ProviderKind { Cerebras; Groq; }

// Endpoint, pinned model, and the two request limits. The model id is pinned
// rather than tracking "latest" so a proposal stays reproducible against a
// recorded transcript.
@:structInit class Provider {
  public var kind: ProviderKind;
  public var url: String;
  public var model: String;
  public var cap: Int;   // response tokens
  public var wait: Int;  // ms before the request is a timeout
  // How much of `cap` the model may spend reasoning before its first output
  // byte. A reasoning model asked for a page-sized document spends the whole
  // allowance thinking and the answer arrives truncated mid-JSON — measured
  // 2026-08-01: 6 of 8 business asks refused at gate 1 with "unexpected end of
  // input" until this was pinned low. Empty means the field is not sent.
  public var think: String = "";
}

class Reg {
  public static function of(k: ProviderKind): Provider {
    return switch k {
      // The ceiling covers reasoning plus the document: a reasoning model
      // spends part of its budget before the first output byte. Observed in the
      // Nim predecessor — 8192 truncated larger apps mid-JSON, 16384 truncated
      // a reshape. The model id is the one the 10/10 scorecard was measured on.
      case Cerebras: {
        kind: Cerebras,
        url: "https://api.cerebras.ai/v1/chat/completions",
        model: "gpt-oss-120b",
        cap: 32768,
        wait: 90000,
        think: "low"
      };
      case Groq: {
        kind: Groq,
        url: "https://api.groq.com/openai/v1/chat/completions",
        model: "llama-3.3-70b-versatile",
        cap: 32768,
        wait: 30000
      };
    };
  }

  // The order a caller walks when it has not been told which provider to use:
  // first row first. The fallback lives here rather than at a call site, so
  // "which provider answers" is one read of this file.
  public static function order(): Array<ProviderKind> {
    return [Cerebras, Groq];
  }

  // The provider the product speaks to. A caller that needs "the provider"
  // rather than a chosen one names this, so the registry stays the only file
  // that knows which kind that is.
  public static function pinned(): Provider {
    return of(order()[0]);
  }

  public static function name(k: ProviderKind): String {
    return switch k {
      case Cerebras: "cerebras";
      case Groq: "groq";
    };
  }

  // The environment variable a provider's key is read from, derived from the
  // one name rather than declared beside it: a row cannot name a variable no
  // caller looks for, and a refusal can list what it looked for by walking
  // `order`.
  public static function env(k: ProviderKind): String {
    return name(k).toUpperCase() + "_API_KEY";
  }

  // Pick the first provider whose key is present in the environment, walking
  // `order`. `read` is a map of env-name -> value; a missing/empty value means
  // the key is unset. Returns null when no provider has a key — the caller
  // renders the PNone refusal naming every variable in `order`.
  public static function pick(read: Map<String, String>): Null<Provider> {
    for (k in order()) {
      var v = read.get(env(k));
      if (v != null && v != "") return of(k);
    }
    return null;
  }
}
