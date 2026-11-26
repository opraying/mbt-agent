// expect: error 4018 HasWorkflowEngine

///|
fn missing_engine(
  wf : @Workflow.Workflow[String, Int, @Effect.NoError],
) -> @Effect.Effect[Int, E1, @Effect.NoEnv] {
  wf.execute_infallible("order-1")
}
