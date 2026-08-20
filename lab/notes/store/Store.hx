package store;

// Atomic store — nanostores pattern, re-derived in Haxe.
// One value, many subscribers, no framework. A store is the smallest
// unit of reactive state: get() reads, set() writes, subscribe() listens.
class Store<T> {
  var value:T;
  var listeners:Array<T -> Void> = [];

  public function new(initial:T) {
    value = initial;
  }

  public function get():T {
    return value;
  }

  public function set(next:T):Void {
    if (next == value) return;
    value = next;
    for (fn in listeners) fn(next);
  }

  // Update via transform function. Avoids stale reads in async chains.
  public function update(fn:T -> T):Void {
    set(fn(value));
  }

  // Subscribe returns an unsubscribe function. No manual bookkeeping.
  public function subscribe(fn:T -> Void):Void -> Void {
    listeners.push(fn);
    fn(value); // immediate push of current value
    return () -> {
      var idx = listeners.indexOf(fn);
      if (idx >= 0) listeners.splice(idx, 1);
    };
  }

  public function size():Int {
    return listeners.length;
  }
}

// Derived store — computes a value from one or more source stores.
// Recomputes only when a source changes. Subscribers see only the result.
class Derived<S, R> {
  var source:Store<S>;
  var transform:S -> R;
  var derived:Store<R>;
  var unsub:Void -> Void;

  public function new(source:Store<S>, transform:S -> R) {
    this.source = source;
    this.transform = transform;
    derived = new Store<R>(transform(source.get()));
    unsub = source.subscribe((val) -> derived.set(transform(val)));
  }

  public function get():R return derived.get();
  public function subscribe(fn:R -> Void):Void -> Void return derived.subscribe(fn);
  public function destroy():Void unsub();
}
