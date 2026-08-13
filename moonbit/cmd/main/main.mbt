fn main {
  let app = @ir.demo_app()
  let js = @emit.to_js(app)
  let css = @emit.to_css(app)
  println("valoric core OK — emitted \{js.length()} chars JS, \{css.length()} chars CSS")
}
