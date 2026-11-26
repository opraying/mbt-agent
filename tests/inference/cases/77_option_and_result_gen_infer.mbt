// expect: ok
// option_gen, result_gen, and bind_option / bind_result inside @Effect.gen infer without annotations.

///|
fn case_option_and_result_gen(
  a : Int?,
  b : Int?,
  r : Result[Int, E1],
) -> @Effect.Effect[Int, E1, @Effect.NoEnv] {
  let opt_sum = @Effect.option_gen(g => g[a] + (b |> @Effect.bind_opt(g)))
  let res_sum : Result[Int, E1] = @Effect.result_gen(g => {
    let x = r |> @Effect.bind_res(g)
    let y = g.bind_option(opt_sum, () => A1)
    x + y
  })
  @Effect.gen(g => {
    let z = res_sum |> @Effect.bind_result(g)
    let w = opt_sum |> @Effect.bind_option(g, () => A1)
    z + w
  })
}