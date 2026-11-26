// expect: error 4014 Mismatch
// The write type of a derived atom is `ReadOnly`, which has no values: `Registry::set` on it does not type-check.

///|
fn case(registry : @Atom.Registry) -> Unit {
  let count = @Atom.state(1)
  let double = @Atom.derived(get => get.get(count) * 2)
  registry.set(count, 2)
  registry.set(double, 4)
}
