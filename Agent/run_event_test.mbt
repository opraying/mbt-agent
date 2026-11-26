///|
test "RunEvent::from_json decodes modelled tags and keeps the rest as Other" {
  assert_eq(
    @Agent.RunEvent::from_json({ "_tag": "TextDelta", "text": "hi" }),
    TextDelta("hi"),
  )
  assert_eq(
    @Agent.RunEvent::from_json({
      "_tag": "BudgetWarning",
      "limit": "turns",
      "consumed": 4,
      "limitValue": 5,
    }),
    BudgetWarning(limit="turns", consumed=4, limit_value=5),
  )
  assert_eq(
    @Agent.RunEvent::from_json({
      "_tag": "SubagentProgress",
      "targetAgentId": "researcher",
      "childThreadId": "t-2",
      "childRunId": "r-2",
      "summary": "halfway",
    }),
    Subagent(
      kind="Progress",
      target_agent_id="researcher",
      child_thread_id="t-2",
      child_run_id="r-2",
      detail="halfway",
    ),
  )
  let restarted : Json = { "_tag": "ModelRestarted", "turn": 2 }
  assert_eq(
    @Agent.RunEvent::from_json(restarted),
    Other(tag="ModelRestarted", event=restarted),
  )
  assert_eq(
    @Agent.RunEvent::from_json(Json::null()),
    Other(tag="", event=Json::null()),
  )
}
