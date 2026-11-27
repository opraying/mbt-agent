///|
#warnings("-struct_never_constructed")
struct ConformanceThreadAndCrypto {
  thread : @AgentStorageMemory.MemoryThreadStoreProvided
  crypto : @Crypto.CryptoServices
}

///|
impl @Crypto.HasSecureRandom for ConformanceThreadAndCrypto with fn secure_random_cap(
  self,
) {
  @Crypto.HasSecureRandom::secure_random_cap(self.crypto)
}

///|
#warnings("-struct_never_constructed")
struct ConformanceMemoryEnv {
  ledger : @AgentStorageMemory.MemorySubmissionLedgerProvided
  thread : @AgentStorageMemory.MemoryThreadStoreProvided
  crypto : @Crypto.CryptoServices
}

///|
impl @Crypto.HasDigest for ConformanceMemoryEnv with fn digest_cap(self) {
  @Crypto.HasDigest::digest_cap(self.crypto)
}

///|
impl @Agent.HasSettlementPublisher for ConformanceMemoryEnv with fn settlement_publisher_cap(
  self,
) {
  @Agent.HasSettlementPublisher::settlement_publisher_cap(self.ledger)
}

///|
impl @Agent.HasStorageOwner for ConformanceMemoryEnv with fn storage_owner_cap(
  self,
) {
  @Agent.HasStorageOwner::storage_owner_cap(self.thread)
}

///|
impl @Agent.HasSubmissionLedger for ConformanceMemoryEnv with fn submission_ledger_cap(
  self,
) {
  @Agent.HasSubmissionLedger::submission_ledger_cap(self.ledger)
}

///|
impl @Agent.HasThreadStore for ConformanceMemoryEnv with fn thread_store_cap(
  self,
) {
  @Agent.HasThreadStore::thread_store_cap(self.thread)
}

///|
async fn[A] await_no_err(
  eff : @Effect.Effect[A, @Effect.NoError, @Effect.NoEnv],
) -> A {
  @Async.wait(eff)
}

///|
async test "docs_researcher_toolkit and travel_planner_travel_coordinator_toolkit expose expected tools" {
  let docs_tk = await_no_err(@AgentTesting.docs_researcher_toolkit())
  assert_true(docs_tk.tools().contains("delegate_document_summary"))
  let travel_tk = await_no_err(
    @AgentTesting.travel_planner_travel_coordinator_toolkit(),
  )
  assert_true(travel_tk.tools().contains("delegate_destination_research"))
}

///|
async test "travel_planner_make_phase6_travel_planner_bindings resolves one binding" {
  let bindings = await_no_err(
    @AgentTesting.travel_planner_make_phase6_travel_planner_bindings(),
  )
  assert_eq(bindings.length(), 1)
}

///|
async test "durable_coordinator_conformance passes against AgentStorageMemory adapter layers" {
  let thread_and_crypto : @Effect.Layer[
    ConformanceThreadAndCrypto,
    Error,
    @Effect.NoEnv,
  ] = @Effect.Layer::provide_merge(
    @AgentStorageMemory.memory_thread_store_live(),
    @Crypto.web_crypto_layer_async(),
    fn(thread, crypto) { { thread, crypto, } },
  )
  let env : @Effect.Layer[ConformanceMemoryEnv, Error, @Effect.NoEnv] = @Effect.Layer::provide_merge(
    @AgentStorageMemory.memory_submission_ledger_live(),
    thread_and_crypto,
    fn(ledger, tc) { { ledger, thread: tc.thread, crypto: tc.crypto, } },
  )
  let outcome = try {
    @Async.wait(
      @AgentTesting.durable_coordinator_conformance().provide_layer(env),
    )
    "ok"
  } catch {
    @AgentTesting.DurableCoordinatorConformanceViolation(case_name~, ..) =>
      "violation:\{case_name}"
    @Agent.ThreadStoreError(operation~, ..) => "thread_store:\{operation}"
    e => "other:\{e}"
  }
  assert_eq(outcome, "ok")
}
