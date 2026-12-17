-- | `ask` against a small server started for the test: success, a declared
-- | failure, an undeclared answer, a request never sent, no server, and a
-- | server slower than the time limit.
module Test.Main (main) where

import Prelude

import Data.Either (Either(..))
import Effect (Effect)
import Effect.Aff (Aff, launchAff_, makeAff, nonCanceler)
import Effect.Class (liftEffect)
import Effect.Class.Console (log)
import Effect.Exception (throw)
import Hawser.Fetch (Store, Trouble(..), ask, troubleText)
import Hawser.Http (Endpoint, Method(..), body, capture, endpoint, failure, json, literal, text)
import Hawser.Message (field, recordOf)
import Hawser.Value (Value, string)

type Note = { id :: String, text :: String }

note :: Value Note
note = recordOf "a note" $ { id: _, text: _ }
  <$> field "id" _.id string "what the note is called"
  <*> field "text" _.text string "what it says"

type Problem = { error :: String }

problem :: Value Problem
problem = recordOf "a problem" $
  { error: _ } <$> field "error" _.error string "what was wrong, for a person"

health :: Endpoint {} Unit
health = endpoint "health" "Whether the server is up." Get
  ({} <$ literal "health")
  (text "ok")
  []

getNote :: Endpoint { id :: String } Note
getNote = endpoint "getNote" "One note, by its id." Get
  ({ id: _ } <$> (literal "note" *> capture "id" _.id "the note's id"))
  (json note)
  [ failure 404 "no note has that id" problem ]

putNote :: Endpoint Note Note
putNote = endpoint "putNote" "Keep a note; the server answers with it." Post
  (literal "note" *> body identity note)
  (json note)
  []

odd :: Endpoint {} Unit
odd = endpoint "odd" "Declares only success." Get
  ({} <$ literal "odd")
  (text "ok")
  []

slow :: Endpoint {} Unit
slow = endpoint "slow" "Answers, eventually." Get
  ({} <$ literal "slow")
  (text "ok")
  []

type Served = { base :: String, close :: Effect Unit }

foreign import serveImpl :: (Served -> Effect Unit) -> Effect Unit

serve :: Aff Served
serve = makeAff \done -> serveImpl (done <<< Right) $> nonCanceler

main :: Effect Unit
main = launchAff_ do
  served <- serve
  let store = { base: served.base, timeoutMs: 5000 } :: Store
  up <- ask store health {}
  got <- ask store getNote { id: "a/b é" }
  missing <- ask store getNote { id: "missing" }
  unsent <- ask store getNote { id: "" }
  kept <- ask store putNote { id: "n", text: "said \"so\"" }
  undeclared <- ask store odd {}
  late <- ask (store { timeoutMs = 200 }) slow {}
  nowhere <- ask (store { base = "http://127.0.0.1:9" }) health {}
  liftEffect served.close
  check "success" (up == Right unit)
  check "a capture that needs escaping comes back as sent" (got == Right { id: "a/b é", text: "kept" })
  check "a declared failure" (isFailed 404 missing)
  check "a request that breaks its own rule is not sent" (unsent == Left (NotSent "empty-id"))
  check "a body goes and comes back" (kept == Right { id: "n", text: "said \"so\"" })
  check "an answer the operation does not declare" (undeclared == Left (Undeclared 418 "teapot"))
  check "slower than the limit is no answer" (isUnreachable late)
  check "no server is no answer" (isUnreachable nowhere)
  check "troubleText" (troubleText (Failed 404 "{}") == "answered 404: {}")
  log "hawser-fetch: all checks hold"
  where
  check label holds = unless holds $ liftEffect $ throw ("does not hold: " <> label)

  isFailed :: forall a. Int -> Either Trouble a -> Boolean
  isFailed expected = case _ of
    Left (Failed status _) -> status == expected
    _ -> false

  isUnreachable :: forall a. Either Trouble a -> Boolean
  isUnreachable = case _ of
    Left (Unreachable _) -> true
    _ -> false
