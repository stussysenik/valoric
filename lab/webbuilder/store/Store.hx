package store;

class Store<T> {
  var value:T;
  var listeners:Array<T -> Void> = [];

  public function new(initial:T) {
    value = initial;
  }

  public function get():T return value;

  public function set(next:T):Void {
    value = next;
    for (fn in listeners) fn(value);
  }

  public function update(fn:T -> T):Void set(fn(value));

  public function subscribe(fn:T -> Void):Void -> Void {
    listeners.push(fn);
    return () -> {
      var idx = listeners.indexOf(fn);
      if (idx >= 0) listeners.splice(idx, 1);
    };
  }
}
