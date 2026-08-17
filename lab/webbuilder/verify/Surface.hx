package verify;

typedef Bounds = {
  var x: Float;
  var y: Float;
  var w: Float;
  var h: Float;
}

class Surface {
  public function new() {}

  public function countNodes():Int return 0;

  public function boundsAt(i:Int):Null<Bounds> return null;

  public function hasContentAt(b:Bounds):Bool return false;
}
