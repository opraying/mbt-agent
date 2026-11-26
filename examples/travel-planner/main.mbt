///|
/// Phase 1 of the Yielded travel planner, offline.
///
/// The TypeScript fixture (`@yielded/agent-testing` `fixtures/travel-planner`)
/// asks for one review-only London trip, searches flights, lodging, and
/// activities in a single tool batch, then returns a `TravelPlan`. This
/// example is that run: MoonBit schemas and handlers, a scripted model, no
/// provider credentials.
struct TripRequest {
  request : String
  origin : String
  destination : String
  depart_on : String
  nights : Int32
  travelers : Int32
  budget_cents : Int32
  currency : String
}

///|
struct FlightQuery {
  origin : String
  destination : String
  depart_on : String
  travelers : Int32
}

///|
struct LodgingQuery {
  destination : String
  depart_on : String
  nights : Int32
  travelers : Int32
}

///|
struct ActivityQuery {
  destination : String
  depart_on : String
  nights : Int32
  travelers : Int32
}

///|
struct FlightOption {
  quote_id : String
  flight : String
  estimated_cents : Int32
  currency : String
}

///|
struct LodgingOption {
  lodging : String
  estimated_cents : Int32
  currency : String
}

///|
struct ActivitySearchResult {
  activities : Array[String]
}

///|
struct Itinerary {
  title : String
  route : String
  dates : String
  flight : String
  lodging : String
  activities : Array[String]
  estimated_total_cents : Int32
  currency : String
  quote_id : String
  assumptions : Array[String]
  unresolved_constraints : Array[String]
  next_action : String
}

///|
struct TravelPlan {
  itineraries : Array[Itinerary]
}

///|
fn join_strings(xs : Array[String]) -> String {
  let mut out = ""
  let mut first = true
  for x in xs {
    if first {
      first = false
    } else {
      out = out + ", "
    }
    out = out + x
  }
  out
}

///|
fn trip_schema() -> @Schema.Schema[TripRequest, @Schema.Wire] {
  @Schema.struct8(
    fn(
      request,
      origin,
      destination,
      depart_on,
      nights,
      travelers,
      budget_cents,
      currency,
    ) {
      {
        request,
        origin,
        destination,
        depart_on,
        nights,
        travelers,
        budget_cents,
        currency,
      }
    },
    @Schema.field("request", @Schema.string(), fn(x) { x.request }),
    @Schema.field("origin", @Schema.string(), fn(x) { x.origin }),
    @Schema.field("destination", @Schema.string(), fn(x) { x.destination }),
    @Schema.field("departOn", @Schema.string(), fn(x) { x.depart_on }),
    @Schema.field("nights", @Schema.int(), fn(x) { x.nights }),
    @Schema.field("travelers", @Schema.int(), fn(x) { x.travelers }),
    @Schema.field("budgetCents", @Schema.int(), fn(x) { x.budget_cents }),
    @Schema.field("currency", @Schema.literal("USD"), fn(x) { x.currency }),
  )
}

///|
fn flight_query_schema() -> @Schema.Schema[FlightQuery, @Schema.Wire] {
  @Schema.struct4(
    fn(origin, destination, depart_on, travelers) {
      { origin, destination, depart_on, travelers, }
    },
    @Schema.field("origin", @Schema.string(), fn(x) { x.origin }),
    @Schema.field("destination", @Schema.string(), fn(x) { x.destination }),
    @Schema.field("departOn", @Schema.string(), fn(x) { x.depart_on }),
    @Schema.field("travelers", @Schema.int(), fn(x) { x.travelers }),
  )
}

///|
fn lodging_query_schema() -> @Schema.Schema[LodgingQuery, @Schema.Wire] {
  @Schema.struct4(
    fn(destination, depart_on, nights, travelers) {
      { destination, depart_on, nights, travelers, }
    },
    @Schema.field("destination", @Schema.string(), fn(x) { x.destination }),
    @Schema.field("departOn", @Schema.string(), fn(x) { x.depart_on }),
    @Schema.field("nights", @Schema.int(), fn(x) { x.nights }),
    @Schema.field("travelers", @Schema.int(), fn(x) { x.travelers }),
  )
}

///|
fn activity_query_schema() -> @Schema.Schema[ActivityQuery, @Schema.Wire] {
  @Schema.struct4(
    fn(destination, depart_on, nights, travelers) {
      { destination, depart_on, nights, travelers, }
    },
    @Schema.field("destination", @Schema.string(), fn(x) { x.destination }),
    @Schema.field("departOn", @Schema.string(), fn(x) { x.depart_on }),
    @Schema.field("nights", @Schema.int(), fn(x) { x.nights }),
    @Schema.field("travelers", @Schema.int(), fn(x) { x.travelers }),
  )
}

///|
fn flight_option_schema() -> @Schema.Schema[FlightOption, @Schema.Wire] {
  @Schema.struct4(
    fn(quote_id, flight, estimated_cents, currency) {
      { quote_id, flight, estimated_cents, currency, }
    },
    @Schema.field("quoteId", @Schema.string(), fn(x) { x.quote_id }),
    @Schema.field("flight", @Schema.string(), fn(x) { x.flight }),
    @Schema.field("estimatedCents", @Schema.int(), fn(x) { x.estimated_cents }),
    @Schema.field("currency", @Schema.literal("USD"), fn(x) { x.currency }),
  )
}

///|
fn lodging_option_schema() -> @Schema.Schema[LodgingOption, @Schema.Wire] {
  @Schema.struct3(
    fn(lodging, estimated_cents, currency) {
      { lodging, estimated_cents, currency, }
    },
    @Schema.field("lodging", @Schema.string(), fn(x) { x.lodging }),
    @Schema.field("estimatedCents", @Schema.int(), fn(x) { x.estimated_cents }),
    @Schema.field("currency", @Schema.literal("USD"), fn(x) { x.currency }),
  )
}

///|
fn activity_result_schema() -> @Schema.Schema[
  ActivitySearchResult,
  @Schema.Wire,
] {
  @Schema.struct1(
    fn(activities) { { activities, } },
    @Schema.field("activities", @Schema.array_of(@Schema.string()), fn(x) {
      x.activities
    }),
  )
}

///|
fn itinerary_schema() -> @Schema.Schema[Itinerary, @Schema.Wire] {
  @Schema.struct12(
    fn(
      title,
      route,
      dates,
      flight,
      lodging,
      activities,
      estimated_total_cents,
      currency,
      quote_id,
      assumptions,
      unresolved_constraints,
      next_action,
    ) {
      {
        title,
        route,
        dates,
        flight,
        lodging,
        activities,
        estimated_total_cents,
        currency,
        quote_id,
        assumptions,
        unresolved_constraints,
        next_action,
      }
    },
    @Schema.field("title", @Schema.string(), fn(x) { x.title }),
    @Schema.field("route", @Schema.string(), fn(x) { x.route }),
    @Schema.field("dates", @Schema.string(), fn(x) { x.dates }),
    @Schema.field("flight", @Schema.string(), fn(x) { x.flight }),
    @Schema.field("lodging", @Schema.string(), fn(x) { x.lodging }),
    @Schema.field("activities", @Schema.array_of(@Schema.string()), fn(x) {
      x.activities
    }),
    @Schema.field("estimatedTotalCents", @Schema.int(), fn(x) {
      x.estimated_total_cents
    }),
    @Schema.field("currency", @Schema.literal("USD"), fn(x) { x.currency }),
    @Schema.field("quoteId", @Schema.string(), fn(x) { x.quote_id }),
    @Schema.field("assumptions", @Schema.array_of(@Schema.string()), fn(x) {
      x.assumptions
    }),
    @Schema.field("unresolvedConstraints", @Schema.array_of(@Schema.string()), fn(
      x,
    ) {
      x.unresolved_constraints
    }),
    @Schema.field("nextAction", @Schema.literal("review"), fn(x) {
      x.next_action
    }),
  )
}

///|
fn plan_schema() -> @Schema.Schema[TravelPlan, @Schema.Wire] {
  let item = itinerary_schema()
  @Schema.struct1(
    fn(itineraries) { { itineraries, } },
    @Schema.field("itineraries", @Schema.array_of(item), fn(x) { x.itineraries }),
  )
}

///|
fn expected_plan_json() -> Json {
  {
    "itineraries": [
      {
        "title": "Westward light, eastbound overnight",
        "route": "San Francisco → London",
        "dates": "14–19 September 2026",
        "flight": "EA 218 · nonstop · SFO 18:40 → LHR 13:05+1",
        "lodging": "Bloomsbury House · refundable studio · 4 nights",
        "activities": ["British Museum timed entry", "Thames evening walk"],
        "estimatedTotalCents": 284000,
        "currency": "USD",
        "quoteId": "quote-sfo-lhr-001",
        "assumptions": [
          "Two travelers sharing one studio", "Quote is read-only availability, not a reservation",
        ],
        "unresolvedConstraints": [
          "Traveler names and accessibility requests are intentionally omitted",
        ],
        "nextAction": "review",
      },
    ],
  }
}

///|
fn planner(calls : Array[String]) -> @Agent.Agent[TripRequest, TravelPlan] {
  let flights = @Agent.AgentTool::new(
    @Ai.Tool::make(
      "search_flights",
      description="Read one deterministic flight quote. Do not book it.",
      parameters=flight_query_schema(),
      success=flight_option_schema(),
    ),
    fn(q) {
      calls.push("search_flights")
      if q.origin == q.destination {
        abort("origin and destination must differ")
      }
      @Effect.succeed({
        quote_id: "quote-sfo-lhr-001",
        flight: "EA 218 · nonstop · SFO 18:40 → LHR 13:05+1",
        estimated_cents: 180000,
        currency: "USD",
      })
    },
  )
  let lodging = @Agent.AgentTool::new(
    @Ai.Tool::make(
      "search_lodging",
      description="Read one deterministic lodging quote. Do not book it.",
      parameters=lodging_query_schema(),
      success=lodging_option_schema(),
    ),
    fn(q) {
      calls.push("search_lodging")
      if q.nights < 1 {
        abort("at least one night is required")
      }
      @Effect.succeed({
        lodging: "Bloomsbury House · refundable studio · 4 nights",
        estimated_cents: 104000,
        currency: "USD",
      })
    },
  )
  let activities = @Agent.AgentTool::new(
    @Ai.Tool::make(
      "search_activities",
      description="Read deterministic activities. An empty list is a successful search.",
      parameters=activity_query_schema(),
      success=activity_result_schema(),
    ),
    fn(_q) {
      calls.push("search_activities")
      @Effect.succeed({
        activities: ["British Museum timed entry", "Thames evening walk"],
      })
    },
  )
  @Agent.Agent::new(
    "travel-planner",
    input=trip_schema(),
    output=plan_schema(),
    instructions="You are the travel planner. Call search_flights, search_lodging, and search_activities once in one tool batch. Then return only the JSON itinerary. Use tool results verbatim. This is read-only planning.",
    description="Build one review-only itinerary from bounded parallel deterministic searches.",
    tools=[flights, lodging, activities],
  )
}

///|
async fn main {
  let calls : Array[String] = []
  let trip : TripRequest = {
    request: "Plan a review-only London trip using the deterministic flight, lodging, and activity searches.",
    origin: "SFO",
    destination: "LHR",
    depart_on: "2026-09-14",
    nights: 4,
    travelers: 2,
    budget_cents: 350000,
    currency: "USD",
  }
  let env : @Effect.Layer[@AgentTesting.ScriptedAgentEnv, Error, @Effect.NoEnv] = @AgentTesting.scripted_layer([
      @AgentTesting.ScriptedTurn::ToolBatch([
        @AgentTesting.ScriptedToolCall::new("flight-call-1", "search_flights", {
          "origin": "SFO",
          "destination": "LHR",
          "departOn": "2026-09-14",
          "travelers": 2,
        }),
        @AgentTesting.ScriptedToolCall::new(
          "lodging-call-1",
          "search_lodging",
          {
            "destination": "LHR",
            "departOn": "2026-09-14",
            "nights": 4,
            "travelers": 2,
          },
        ),
        @AgentTesting.ScriptedToolCall::new(
          "activity-call-1",
          "search_activities",
          {
            "destination": "LHR",
            "departOn": "2026-09-14",
            "nights": 4,
            "travelers": 2,
          },
        ),
      ]),
      @AgentTesting.ScriptedTurn::Output(expected_plan_json()),
    ],
  )
  let result = planner(calls)
    .run(trip, turn_allowance=2, tool_call_allowance=3)
    .provide_layer(env)
    |> @Async.wait
  let item = match result.output.itineraries {
    [item] => item
    _ => abort("expected one itinerary")
  }
  println("planner: title=\{item.title}")
  println("route=\{item.route}")
  println("dates=\{item.dates}")
  println("flight=\{item.flight}")
  println("lodging=\{item.lodging}")
  println("activities=\{join_strings(item.activities)}")
  println(
    "total_cents=\{item.estimated_total_cents} currency=\{item.currency} quote=\{item.quote_id} next=\{item.next_action}",
  )
  println(
    "turns=\{result.turns} tools=\{join_strings(calls)} assumptions=\{item.assumptions.length()} unresolved=\{item.unresolved_constraints.length()}",
  )
}
