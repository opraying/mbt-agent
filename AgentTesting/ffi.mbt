///|
extern "js" fn ffi_docs_researcher_toolkit() -> @ffi.Js =
  #| () => import("@yielded/agent-testing/docs-researcher").then((m) => m.DocsResearcherToolkit)

///|
extern "js" fn ffi_durable_coordinator_conformance() -> @ffi.Js =
  #| () => import("@yielded/agent-testing/durable-coordinator-conformance").then((m) => m.durableCoordinatorConformance)

///|
extern "js" fn ffi_travel_planner_make_phase6_travel_planner_bindings() -> @ffi.Js =
  #| () => import("@yielded/agent-testing/travel-planner").then((m) => m.makePhase6TravelPlannerBindings)

///|
extern "js" fn ffi_travel_planner_travel_coordinator_toolkit() -> @ffi.Js =
  #| () => import("@yielded/agent-testing/travel-planner").then((m) => m.TravelCoordinatorToolkit)
