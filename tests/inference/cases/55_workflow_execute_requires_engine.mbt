// expect: error 4018 HasWorkflowEngine

///|
fn missing_engine(
  wf : @Workflow.Workflow[String, Int32, @Effect.NoError],
) -> @Effect.Effect[Int32, E1, @Effect.NoEnv] {
  wf.execute_infallible("order-1")
}
