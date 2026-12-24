# Capsules fly forward (2026-12-24, at the owner's request)

`capsule-throw.patch`: `Client.Battle.CapsulePresentation` and `Client.Controllers.BattleScreen`.

- Sending a pet out: the capsule used to land on the trainer's side of the pet, at the trainer's feet. It now lands on the pet's own
  mark (6.7 studs ahead in the test) and the pet comes out there.
- Catching and switching: the throw started in the middle of the arena. It now starts at the trainer (catch: about 4 -> 14.8 studs).
- Same timing, sounds, camera and capture result. Switching uses the same helper but was not played in the test.
