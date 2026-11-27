/// - **Overlay**: builder-values — fixture toolkits, phase-6 travel-planner bindings, and
/// durable coordinator conformance suite over `@yielded/agent-testing`.

///|
/// A failed coordinator recovery or failpoint coverage check. Upstream failure `_tag: "DurableCoordinatorConformanceViolation"`; `raw` keeps the original error.
///
/// - **Upstream**: `@yielded/agent-testing/durable-coordinator-conformance.DurableCoordinatorConformanceViolation`
pub(all) suberror DurableCoordinatorConformanceViolation {
  DurableCoordinatorConformanceViolation(
    case_name~ : String,
    message~ : String,
    raw~ : @Effect.RawError,
  )
}

///|
/// Decode a raw upstream `DurableCoordinatorConformanceViolation` failure into `DurableCoordinatorConformanceViolation`.
///
/// - **Extension**: Overlay `suberror` decoder over `@Effect.RawError`.
pub fn DurableCoordinatorConformanceViolation::from_raw(
  raw : @Effect.RawError,
) -> DurableCoordinatorConformanceViolation {
  DurableCoordinatorConformanceViolation(
    case_name=match raw.get("caseName") {
      Some(String(s)) => s
      _ => ""
    },
    message=raw.message(),
    raw~,
  )
}

///|
pub impl Show for DurableCoordinatorConformanceViolation with fn output(
  self,
  logger,
) {
  let DurableCoordinatorConformanceViolation(message~, ..) = self
  if message == "" {
    logger.write_string("DurableCoordinatorConformanceViolation")
  } else {
    logger.write_string("DurableCoordinatorConformanceViolation: " + message)
  }
}

///|
fn decode_durable_coordinator_conformance_error(
  raw : @Effect.RawError,
) -> Error? {
  let e : Error = match raw.tag() {
    "DurableCoordinatorConformanceViolation" =>
      DurableCoordinatorConformanceViolation::from_raw(raw)
    "ThreadStoreError" => @Agent.ThreadStoreError::from_raw(raw)
    _ => return None
  }
  Some(e)
}

///|
/// Load the `DocsResearcher` toolkit (`DocsResearcherToolkit`) lazily.
///
/// - **Upstream**: `@yielded/agent-testing/docs-researcher.DocsResearcherToolkit`
pub fn[E, R] docs_researcher_toolkit() -> @Effect.Effect[@Ai.Toolkit, E, R] {
  @Effect.unsafe_from_js(@ffi.ffi_promise(ffi_docs_researcher_toolkit))
}

///|
/// Run the durable coordinator recovery and failpoint conformance suite against the adapter layer in `R`.
///
/// - **Upstream**: `@yielded/agent-testing/durable-coordinator-conformance.durableCoordinatorConformance`
pub fn[
  R : @Crypto.HasDigest + @Agent.HasSettlementPublisher + @Agent.HasStorageOwner + @Agent.HasSubmissionLedger + @Agent.HasThreadStore,
] durable_coordinator_conformance() -> @Effect.Effect[Unit, Error, R] {
  let _cap_digest : (R) -> @Effect.Provided[@Crypto.Digest] = @Crypto.HasDigest::digest_cap
  let _cap_publisher : (R) -> @Effect.Provided[@Agent.SettlementPublisher] = @Agent.HasSettlementPublisher::settlement_publisher_cap
  let _cap_owner : (R) -> @Effect.Provided[@Agent.StorageOwner] = @Agent.HasStorageOwner::storage_owner_cap
  let _cap_ledger : (R) -> @Effect.Provided[@Agent.SubmissionLedger] = @Agent.HasSubmissionLedger::submission_ledger_cap
  let _cap_store : (R) -> @Effect.Provided[@Agent.ThreadStore] = @Agent.HasThreadStore::thread_store_cap
  ignore((_cap_digest, _cap_publisher, _cap_owner, _cap_ledger, _cap_store))
  @Effect.Effect::decode_error_or_upstream_raw(
    @Effect.unsafe_from_js(
      @ffi.ffi_flat_map(@ffi.ffi_promise(ffi_durable_coordinator_conformance), fn(
        eff,
      ) {
        eff
      }),
    ),
    decode_durable_coordinator_conformance_error,
  )
}

///|
/// Capture the planner registration bindings used by persisted-runtime restart scenarios.
///
/// - **Upstream**: `@yielded/agent-testing/travel-planner.makePhase6TravelPlannerBindings`
pub fn[E, R] travel_planner_make_phase6_travel_planner_bindings() -> @Effect.Effect[
  Array[@Agent.ResolvedBinding],
  E,
  R,
] {
  @Effect.unsafe_from_js(
    @ffi.ffi_map(
      @ffi.ffi_flat_map(
        @ffi.ffi_promise(ffi_travel_planner_make_phase6_travel_planner_bindings),
        fn(eff) { eff },
      ),
      fn(ev) {
        let arr : FixedArray[@Agent.ResolvedBinding] = ev.cast()
        @ffi.js(Array::from_fixed_array(arr))
      },
    ),
  )
}

///|
/// Load the `TravelCoordinator` delegation toolkit (`TravelCoordinatorToolkit`) lazily.
///
/// - **Upstream**: `@yielded/agent-testing/travel-planner.TravelCoordinatorToolkit`
pub fn[E, R] travel_planner_travel_coordinator_toolkit() -> @Effect.Effect[
  @Ai.Toolkit,
  E,
  R,
] {
  @Effect.unsafe_from_js(
    @ffi.ffi_promise(ffi_travel_planner_travel_coordinator_toolkit),
  )
}
