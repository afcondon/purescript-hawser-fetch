# Changelog

## 0.1.0 (unreleased)

The first version meant for the registry. Moved, with its history, out of
the Hawser repository, where it was a workspace member taking Hawser by
path; it now takes `hawser` from the registry (`>=0.1.0 <0.2.0`).

- `ask :: Store -> Endpoint request reply -> request -> Aff (Either Trouble reply)`:
  the request and the reading of the answer come from the `Endpoint`; this
  adds the sending, a time limit and cancellation.
- `Trouble`: `NotSent`, `Unreachable`, `Failed`, `Undeclared`; and
  `troubleText`.
- A test against a server started for it (`spago test`): success, a
  declared failure, an undeclared answer, a request never sent, a body sent
  and read back, no server, and a server slower than the time limit.
