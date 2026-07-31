package kernel.golem;

// Closed. A provider is one branch and the compiler enumerates every switch
// that must answer for a new one, so no call site outside this file names a
// provider by string and none is special-cased in control flow.
enum ProviderKind { Cerebras; }

// Endpoint, pinned model, and the two request limits. The model id is pinned
// rather than tracking "latest" so a proposal stays reproducible against a
// recorded transcript.
@:structInit class Provider {
  public var kind: ProviderKind;
  public var url: String;
  public var model: String;
  public var cap: Int;   // response tokens
  public var wait: Int;  // ms before the request is a timeout
}

class Reg {
  public static function of(k: ProviderKind): Provider {
    return switch k {
      case Cerebras: {
        kind: Cerebras,
        url: "https://api.cerebras.ai/v1/chat/completions",
        model: "llama-3.3-70b",
        cap: 4096,
        wait: 30000
      };
    };
  }

  // The provider the product speaks to. A caller that needs "the provider"
  // rather than a chosen one names this, so the registry stays the only file
  // that knows which kind that is.
  public static function pinned(): Provider {
    return of(Cerebras);
  }

  public static function name(k: ProviderKind): String {
    return switch k {
      case Cerebras: "cerebras";
    };
  }
}
