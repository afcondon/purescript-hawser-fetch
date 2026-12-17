# purescript-hawser-fetch

Ask a server an HTTP operation described with
[Hawser](https://github.com/afcondon/purescript-hawser), using the
platform's `fetch`: a browser, or Node 18 and later.

In Hawser an operation over HTTP (`Hawser.Http.Endpoint`) is a value: its
method, its path, its query parameters, its body, its reply and the
failures it declares. The same value gives the server's routing, the
client's request, an OpenAPI document and the test cases. This package is
the client half for JavaScript: it sends what the description says to
send, with a time limit, and reads the answer as the description says to
read it. It writes no path or body of its own.

## Installation

```bash
spago install hawser-fetch
```

## Example

An operation, described once (this one is taken from a content store's
API):

```purescript
import Hawser.Http (Endpoint, Method(..), capture, endpoint, failure, json, literal)

getContent :: Endpoint { hash :: String } Content
getContent = endpoint "getContent" "One piece of content, by its hash." Get
  ({ hash: _ } <$> (literal "content" *> capture "hash" _.hash "the content's hash"))
  (json content)
  [ failure 404 "no content has that hash" problem ]
```

and asked:

```purescript
import Hawser.Fetch (Store, Trouble(..), ask, troubleText)

store :: Store
store = { base: "http://localhost:3024", timeoutMs: 5000 }

load :: String -> Aff (Either Trouble Content)
load hash = ask store getContent { hash }
```

The request goes to `GET http://localhost:3024/content/<hash>`, with the
hash percent-encoded. A `200` whose body reads as `content` is
`Right content`; anything else is one `Trouble`:

| `Trouble` | When |
|---|---|
| `NotSent tag` | The request breaks a rule of its own description (here, an empty hash: `NotSent "empty-hash"`). Nothing is sent. |
| `Unreachable why` | No answer: the server is down, or slower than `timeoutMs`. |
| `Failed status body` | A failure the operation declares (here, the `404`). |
| `Undeclared status body` | An answer the operation does not declare, including a `200` whose body does not read. |

`troubleText` gives a sentence for each, for a person.

A body, when the operation has one, is sent as JSON with
`Content-Type: application/json`. Cancelling the `Aff` aborts the request.

## Why a package of its own

Hawser builds on JavaScript and on the BEAM. This package calls the
JavaScript `fetch`, so it is JavaScript only, and it is kept apart so that
Hawser itself stays free of JavaScript-only code.

## Licence

MIT. See `LICENSE`.
