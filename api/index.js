// Vercel serverless wrapper for the compiled product module.
//
// The Haxe kernel (compiled to /api/index-haxe.js) exposes four bridges
// — handleGenerate, handleServe, handleEdit, handleSites — over ONE
// module-level store. This file routes the Vercel HTTP protocol to them.
//
// A single function is deliberate: the in-memory store cannot span
// function instances, and the whole loop (generate → live URL → edit)
// happens inside one warm instance.

const {handleGenerate, handleServe, handleEdit, handleSites} = require('./index-haxe.js');

module.exports = function handler(req, res) {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type');
  if (req.method === 'OPTIONS') {
    res.status(200).end();
    return;
  }

  var parts = req.url.split('/').filter(function(p) { return p.length > 0; });

  try {
    if (req.method === 'POST' && parts[0] === 'api') {
      var body;
      try {
        body = typeof req.body === 'string' ? req.body : JSON.stringify(req.body);
      } catch (e) {
        res.status(400).json({ok: false, msg: 'invalid body'});
        return;
      }
      var generated = JSON.parse(handleGenerate(body));
      res.status(generated.ok ? 200 : 400).json(generated);
      return;
    }

    if (req.method !== 'GET' || parts.length < 2) {
      res.status(404).send('Not found');
      return;
    }

    if (parts[0] === 'api' && parts[1] === 'sites') {
      res.status(200).json(JSON.parse(handleSites()));
      return;
    }

    if (parts[0] === 'c' || parts[0] === 'edit') {
      var result = JSON.parse(parts[0] === 'edit' ? handleEdit(parts[1]) : handleServe(parts[1]));
      if (result.ok) {
        res.setHeader('Content-Type', 'text/html; charset=utf-8');
        res.status(200).send(result.html);
      } else {
        res.status(404).send(result.msg || 'Not found');
      }
      return;
    }

    res.status(404).send('Not found');
  } catch (e) {
    res.status(500).send('Error: ' + e.message);
  }
};