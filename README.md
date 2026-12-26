# Reaping-X

Luau source for the Roblox place **Development Place** (`placeId 75090379520052`). The place is in
Team Create; `src/` is synced into it with Rojo.

- [Getting set up](#getting-set-up)
- [What is NOT in this repository](#what-is-not-in-this-repository)
- [How the game boots](#how-the-game-boots)
- [Services and handlers](#services-and-handlers)
- [Controllers](#controllers)
- [Adding a handler](#adding-a-handler)
- [Adding a component](#adding-a-component)
- [Adding a service](#adding-a-service)
- [Adding a weapon](#adding-a-weapon)
- [Mobs](#mobs)
- [Adding a mob](#adding-a-mob)
- [Morphs](#morphs)
- [Adding a morph](#adding-a-morph)
- [Combat](#combat)
- [Effects](#effects)
- [The console](#the-console)
- [Known rough edges](#known-rough-edges)

---

## Getting set up

Tools are pinned in `aftman.toml`. Install [Aftman](https://github.com/LPGhatguy/aftman), then:

```
aftman install
rojo serve
```

Connect the Rojo plugin from inside Studio with the place open.

**`rojo serve` reads `default.project.json` once, at startup.** Adding a new top-level branch to that
file does not reach the place until you restart the server. A live-synced Rojo showing none of a new
branch is almost always this, not a broken connection. Editing files under a branch it already knows
syncs normally without a restart.

To check what is actually being served:

```
GET http://127.0.0.1:34872/api/rojo   ->  projectName must read "Reaping-X"
```

The response is MessagePack, so read it as bytes rather than JSON. Port 34872 is also the Rojo
default for the other Roblox projects on this machine, and only one can hold it at a time.

---

## What is NOT in this repository

**A fresh clone plus `rojo build` does not produce a working game.** Several things live only in the
place file and are invisible to git. Know this before you go looking for something that is not there:

| Missing | Why it matters |
| --- | --- |
| `ReplicatedStorage.Storage` | Mapped `$className`-only. Rigs, weapon models, `Models.RigParts.Handle`, particles, animations and `UIFolder` all live here. |
| `Workspace` | Not mapped at all. The map, `World.Live` (where characters are parented) and the NPC placements are place-only. |
| `ServerStorage.Mobs` | Mob template models (e.g. `Wolf`). Mob spawn zones are Parts tagged `MobZone` in the Workspace. |
| `ServerStorage.Clothing` | Clothing set models (`Set1F`, `Set1M`, `Set2F`, `Set2M`, `Invigilator`, `Peacekeeper`), one limb model with a `Centre` per limb, that `ClothingService` dresses players in. |

Practical consequence: inspect the live place through Studio rather than reasoning from `src/`, and
do not assume something is absent just because grep found nothing.

---

## How the game boots

**Server** — `ServerScriptService/Core/init.server.luau`

```lua
collectServices(ServerScriptService.Server.Services)
JLoader.LoadServices(ServiceList)
JLoader.Load()
```

Every ModuleScript under `Server/Services` is registered as a service. The boot walks through Folders (the
same walk the client does for handlers) and stops at a ModuleScript, whose children are that service's
own parts. Services are grouped by area:

| Folder | Services |
| --- | --- |
| `Combat/` | `CombatService`, `BlockService`, `CorpseService`, `DummyService`, `KillService` |
| `Combat/Grapple/` | `PushService`, `TackleService`, `StruggleService` |
| `Combat/Ranged/` | `RangedService`, `QuiverService`, `LandingService` |
| `Mobs/` | `MobService`, `MobSpawnService`, `MorphService` |
| `World/` | `EnvironmentService`, `MapService`, `PickupService`, `DoorService`, `CollisionService`, `NoiseService` |
| `Player/` | `GameService`, `DataService`, `ClothingService`, `SheatheService`, `StealthService`, `BackpackService`, `AnimationPreloadService` |
| `System/` | `ChronoService`, `EffectService`, `KonsoleService`, `TestService` |

Services still find each other by name (`Jloader.GetService("MapService")`), so a move between folders
changes nothing for callers that use it.

**Client** — `StarterPlayer/StarterPlayerScripts/Core/init.client.luau`

Walks `ReplicatedStorage.Modules.Client` recursively **through Folders only**, collecting every
ModuleScript it finds as a handler, then appends `ReplicatedFirst.Modules.ClientEffects`.

- **`Net` is required first**, on its own line: it waits for the server's network values. Reached through `GlobalFunctions` instead, that wait runs inside a metamethod, where Luau can't yield ("thread is not yieldable"), and no handler loads. It only showed when a client started before its server had finished.

It never descends into a ModuleScript. That distinction is what keeps a handler's own children
private: `CombatHandler` is a directory-form ModuleScript, so its `Config` and `@Components` are not
picked up as handlers in their own right. Group handlers into as many nested folders as you like;
just do not expect anything inside a handler to be auto-registered by the bootstrap.

`JLoader` itself resolves per environment: on the client it **destroys `JLoader.Server`** and returns
the client module. Requiring JLoader from a tool that runs in the Edit data model will therefore
delete `JLoader.Server` out of the open place. Do not do it.

---

## Services and handlers

Server code is a **service**, client code is a **handler**. They are separate concepts —
`Server.CreateHandler`, `InitHandler` and `GetHandler` exist only as stubs and do nothing.

```lua
local Jloader = require(game.ReplicatedStorage.JLoader)

local MyHandler = Jloader.CreateHandler({
    Name = script.Name,
    Priority = 1,          --@ Higher loads first. Default 1
    Signals = { "Ready" },  --@ Each name becomes a Signal on the handler
})
```

```lua
local MyService = Jloader.CreateService({
    Name = script.Name,
    Priority = 1,
    Signals = { Basic = {...}, Remote = {...}, Hybrid = {...} },
    Shared = {},            --@ Functions here are callable by clients over RPC
})
```

### Lifecycle

Methods are optional; define only the ones you need.

| Method | When |
| --- | --- |
| `Init(self)` | Once, at load. Runs again only if `AllowReinit` is set, and `Clean` is called first. |
| `Load(self)` | Once, after every service/handler has been initialised. Spawned, so it may yield. |
| `InitPlayer(self, player, isLocal)` | Per player. |
| `InitCharacter(self, controller, isLocal)` | Per character spawn — **for every player, not just this one**. See below. |
| `Clean(self)` | Before a re-`Init`. |

Everything is sorted by `Priority` descending before `Load` runs.

**On the client, `InitCharacter` only fires for this player's own character.** Handlers that want
every character — footsteps, nameplates, anything cosmetic on other players — opt in:

```lua
local MyHandler = Jloader.CreateHandler({
    Name = script.Name,
    RemoteCharacters = true,
})
```

An opted-in handler is then handed a **raw `Character` Model** for remote characters, since
`controllerFactory` only builds a controller for the local one. Use the `isLocal` argument to tell
them apart:

```lua
function MyHandler:InitCharacter(controller, isLocal)
    local character = isLocal and controller.Character or controller
```

The server has no local character, so a service's `InitCharacter` always runs and always receives
the raw Character.

`Signals` on a service are more than local events. A `Remote` or `Hybrid` signal is keyed by the
channel string `ServiceName|Type|SignalName` and routed through the shared ByteNet namespace — there
is no per-signal RemoteEvent. The client recomputes the same string, which is how the two ends meet.
Only names declared in `Shared` are reachable by RPC.

---

## Controllers

A **controller** is the object a handler is handed for one character. It is the main thing to
understand, because nearly every gameplay call takes one.

|  | Client | Server |
| --- | --- | --- |
| Object | `ClientController` (singleton, local character only) | `CharacterProfile` (one per character) |
| Get it from | `InitCharacter(controller)` | `ServerController:GetProfile(character)` |

Both expose the same surface, deliberately:

```lua
controller.Character          --@ and .Humanoid, .HumanoidRootPart, .Player
controller:Get(key)           --@ and :Set, :Remove, :Update
controller.HitboxService      --@ any GlobalFunctions module, resolved lazily
controller.foo = value        --@ writes land in the controller's State table
```

That last line is the part that surprises people. Both controllers have a `__newindex` routing
writes into an internal `State` table, and an `__index` that resolves **methods, then State, then
`GlobalFunctions`**. So `controller.AttackService` is not a field anybody assigned — it is the
`GlobalFunctions` fallback finding `Combat/AttackService.luau` by name.

`GlobalFunctions` is a lazily-populated registry keyed by module name. It looks at its direct
children, then one folder down, so a module dropped into any category folder is reachable as
`controller.<ModuleName>` from both sides, with no registration step. Names must stay unique across
folders, and a module nested two folders deep is **not** found.

```
JLoader/Shared/GlobalFunctions/
  Controllers/   ClientController, ServerController, InputHandler
  Combat/        AttackService, HitboxService, KnockbackService, ProjectileService, PairSceneService,
                 RagdollService, CooldownService, TrajectoryService, AimLineService
  Character/     CharacterService, AnimatorService, StatusService, StatusResolver, GearService,
                 WeaponModelService
  Effects/       EffectService, ForgeVFX (vendored), CastVisualsService, SoundService, CameraShaker
  World/         PhysicsService, PositionService, RaycastService, PartCache, PickupRules, WorldConstants,
                 DestructionConstants, DayClock, Detail (fps-driven 0.25–1 quality scale for effects),
                 View (the camera's level view cone)
  Debug/         DebugService
  Utility/       Signal, Trove, Spring, Bezier, MathService, TableUtil, ValueObjectUtils, GetPath, Net,
                 MouseModule, Components
```

**Every profile has an id.** `profile.Id` is unique per profile instance and readable —
`Player_Sizzorsx_1`, `NPC_Dummy_4` — and is mirrored onto the character as a `ProfileId` attribute,
so it shows in the Explorer and can be read without the profile. Look one up with
`ServerController:GetProfileById(id)`.

It identifies a *profile*, not a person: a respawn is a new character and a new profile, so anything
keyed on one stops referring to the old character rather than silently following the new one. Use it
wherever you need a stable key for a character — do **not** reach for `GetDebugId`, which is a
plugin-only API and throws from a game thread.

**NPCs get a profile too.** Anything with a Humanoid parented into `workspace.World.Live` that is
not a player's character is adopted by `GameService` and given the same `CharacterProfile` a player
gets — so a console-spawned Dummy is a real controller, with `:Get`/`:Set`, the `GlobalFunctions`
fallback, its own `Scope` namespaces and a Trove that dies with it.

Adoption also calls `AnimatorService:EnsureAnimator`, because rig templates are not all authored
with an `Animator` and nothing animates without one. It has to happen **on the server**: an
`Animator` created on a client exists only on that client, so a rig would animate for one player and
stand still for everyone else. Animation-playing code should ask `AnimatorService:GetAnimator`
rather than reaching for the instance itself — the shared lookup warns once per rig when there is
none, which is the difference between a diagnosable bug and animations that silently never play.

> **Caveat, client side only.** `controllerFactory` returns the raw `Character` **Model** for a
> character that is not the local player's, so a client handler's `InitCharacter` receives a Model
> for remote players. A Model has no `:Set` and no `GlobalFunctions` fallback. In practice those
> handlers read `controller.Character` first and bail, but do not assume a controller on that path.
> NPC logic should use the server-side profile instead.

### Per-controller state

Do **not** hold per-character state in module-level locals. A handler module is required once, so two
characters in one data model share every `local` at the top of the file — one character's cleanup
tears down the other's. Use the controller instead:

```lua
local SCOPE = "MyThing"

local function doSomething(controller)
    local state = controller:Scope(SCOPE)
    state.track = track
end
```

`controller:Scope(namespace)` is namespaced scratch space on the controller itself, on both sides.
It is cleared with the character, so each life starts clean — call it at the point of use rather
than caching the table, or a closure will hold a scope from a previous life.

Two things are deliberately left at module scope, and are the exception rather than the pattern: a
pure lookup cache whose answer is the same for every character (`IdleComponent._animationExists`),
and `CameraHandler._influenceLevel`, since a client has exactly one camera.

### How the body moves

Walking, sprinting and crouching share four small systems in `Character/MovementHandler`. Each owns one thing, so none of them fight.

- **Pace** (`@Components/PaceComponent`) gives the body weight, and is the only thing on the client that writes `WalkSpeed`.
  - `PropertiesHandler` leaves the wanted speed in the controller key `GoalSpeed`; Pace builds up to it, brakes from it and bends the path. Top speeds are untouched (10 / 35 / crouch 5).
  - Measured: a walk is at full pace in 0.08 s and stops in 0.05 s; a sprint takes 0.3 s and stops in 0.15 s; turning a sprint right round takes 0.4 s.
  - **Attacks, blocks and stuns** (`Config.Snap`) take their speed at once, so spacing in a fight is as it was.
  - **It stands aside** for impulses, knockbacks and `Config.Yield` (swim, slide, roll, ragdoll, tackle, scenes), then picks up from the speed the body has left.
  - **`MoveWish`** is the direction the keys ask for. `MoveDirection` is now where the body is really going, so a move that must obey the keys at once reads `PaceComponent.Wish(controller)` (the dash and the tackle do).
- **Gait** (`Gait`) keeps one unhurried stride, whichever clip is drawing it.
  - **Rate:** every clip plays at its own set pace: walks and crouches at 1, the sprint at 1.25. It never speeds up with the body. Matching the clips to the ground was tried and dropped: the faster feet took the weight out of a survival game.
  - **Phase:** a clip that takes over starts on the foot the last one left off on.
  - **A new walk** needs its line in `Gait/Config.Clips`: the share of the clip where the left foot is furthest behind (`Phase`), and a `Rate` if it isn't 1.
- **Strafe** (`@Components/StrafeComponent`) plays the one walk clip the heading needs. `Config.Sets` picks the set by status, so a new stance is one more line.
  - **Diagonals** turn the body up to 45° toward where it is going instead of crabbing. Aiming, attacking, blocking and carrying (`Config.Square`) keep it square to the camera.
  - The default `Animate` script only plays the idle, jump and fall now; it used to play a second walk under this one.
- **Lean** (`@Components/LeanComponent`) tips the body on a spring: into a run, back against a stop, sideways into a turn.
  - **Other players lean too** (`Others`), within 70 studs, worked out on each client from how they move. Nothing is sent.
  - **Your own body** is read from the physics' own speed. Speed worked out from positions jumps on uneven frames, so the lean shook and shrank.
  - **It stands aside** while something else holds the root joint (`RootJointOwner`: the swim, the climb). Whoever takes the joint must let it go, or the run stays stiff until the next life.
- **Jump** (`@Components/JumpComponent`): a jump pressed up to 0.18 s early goes off as soon as it is allowed, and one up to 0.09 s after an edge still counts.
  - **A sprint or slide jump** swings the arms from 0.3 s in until the landing (`SWING_AT` in `Animate`).
- **Camera height** has one owner. A move asks with `CameraHandler:HoldHeight(name, studs?)`, a landing with `CameraHandler:Dip(studs)`. Crouch holds −0.65, the slide −1.3, and a landing dips up to 0.9 by how hard it was.
- **Moving the view** every frame: `CameraHandler:HoldOffset(name, studs?)`, in the camera's own axes. Offsets add up, and nil takes one off. It can only shift the view, never turn it.
- **After a sprint** the body eases back round to the camera instead of snapping. An attack, a block or an aim still snaps it.

### Running with weight

`Controllers/Camera/RunCameraHandler` lets a sprint be felt in the view: it gives a little as each foot lands.

- **One movement:** straight down and back, 0.06 studs (`Drop`), read off the sprint clip's own place in its stride. Camera and body never fall out of step.
- **Nothing else moves on a run** (Jae, 2026-12-24: the first version was "way too nauseating"). The horizon stays still.
  - **Taken out:** the roll, the nod, the sway over each foot, the bank into turns, and the camera being left behind.
  - **Before, at a full sprint:** 0.2 studs down, 0.18 across, 0.85° of roll, 1.6° of bank.
  - **Now, measured:** 0.06 studs down, no roll, no change in pitch.
- **The weight is in the body instead:** the lean, the clip's own pace, and the narrower view a sprint holds.
- **Gone when it should be:** in the air, against a wall, in a scripted camera, and for a player with Reduced Motion on.

### Sprint and crouch

`MovementHandler/Posture` keeps sprinting (Shift) and crouching (C) apart: only one is ever on.

- **Latest held wins:** pressing one while the other is on hands over to it. Letting go hands back to the other if it's still held, so holding Shift and tapping C crouches and then sprints again.
- **The handover** blends the outgoing clips into the incoming ones over `Posture/Config.Fade` (0.25 s). Starting or stopping on its own keeps each component's own fades.
- **Both keys are held inputs**, so a posture refused for a moment (blocking, aiming, stunned) starts once it's allowed, if its key is still down.
- **Each component also refuses while the other's status is on** (`IsSprinting` / `IsCrouching`), so nothing that calls them directly can stack them.
- **Sprint narrows the view:** `SprintComponent` holds −15° (`Config`) through `CameraHandler:HoldFov("Sprint", …)` while the body is running, and lets go when it stops, even with Shift still down. `CameraHandler` writes `FieldOfView` every frame from its springs, so a tween on the camera would be overwritten.
- **A new exclusive posture** is one more `Postures` entry naming its component, which takes `Activate(controller, fade?)` / `Deactivate(controller, fade?)`, plus its key in `MovementHandler`.

### Head look

Heads turn to follow where their player's camera looks (`Character/LookHandler`, `Player/LookService`).

- **On top of the animation:** each `PreSimulation`, after the Animator, `Torso.Neck`'s `Transform` is turned about the neck joint, in the torso's own frame, so a crouch or slide lean keeps its pose. It starts from the animated head's own turn, so the face lines up with the camera exactly.
- **Limits** (`LookHandler/Config`): 70° to each side, 40° up and 35° down from the torso. Past `BackYaw` (120°), when the camera looks at the face, the head goes back to the animation. While ragdolled, diving, swimming, dead or in a pair scene it eases back too.
- **Other players:** the owner's client sends its camera heading (yaw from the root, world pitch, whole degrees) through `LookService.Look`, at most every 0.1 s and only after a 3° change (or 0.4 s). The server rate-limits it and sets the character's `Look` attribute (Vector2). Every client turns other players' heads from it within 80 studs of the camera, down to 35% of that at the lowest `Detail` scale.
- **Shift lock** already turns the body to the camera, so with it on only the pitch shows.
- **A rig without `Torso.Neck`** (a morph) is skipped.

### Adrenaline heartbeat

A heartbeat under the music when danger is near or the player is badly hurt (`Character/AdrenalineHandler`, this client only). For now it stands alone, until the in-danger track that it will overlap exists.

- **The sound** is `Storage.Sounds.Player.AdrenalineHeartbeat` (place-only, looped), played 2D through `SoundService` as `Player.AdrenalineHeartbeat`. Its authored `Volume` (0.5) and `PlaybackSpeed` (0.5) are the base; everything below multiplies them.
- **Danger** (`Danger.Level`, every 0.1 s) joins threats and hurt so either one alone can start the beat: `1 − (1 − threat) × (1 − hurt)`.
  - **Threat:** every living mob in `World.Live` whose MobLibrary `tree` isn't calm (`CalmTrees`: Prey, Alarm; no `tree` means Hunter). A mob counts fully at `Near` (10 studs) and not at all at `Far`.
    - **Hunting you** (its `MobTarget` attribute is your `ProfileId`): counts out to `Far.Hunting` (70) at full weight.
    - **Not after you:** counts out to `Far.Unaware` (30), at `UnawareShare` (0.35).
    - Several threats stack: each one closes part of the remaining calm.
  - **Hurt:** health lost past `HurtStart` (20%), up to `HurtShare` (0.85) at no health.
- **The beat** starts at level `On` (0.06) and fades out under `Off` (0.03) over `StopFade` (1.5 s), or at once on death. The level climbs at `Rise` (2.5) and settles at `Fall` (0.5), so it lingers after a scare.
  - **Volume:** 0.3× to 1× the authored volume.
  - **Speed:** 1× to 2.2× the authored speed, so the pitch rises with it.
- **`MobTarget`** is set on the server by `MobService/Core/Mob` whenever a mob takes or drops a target (also when a target stops being valid). Its name lives in `AdrenalineHandler/Config` so both sides share it.
- **`AdrenalineHandler.Level()`** returns the current 0–1 level, ready for the in-danger track or screen effects.

### Tributes and the cannon

Every arena counts its living tributes, and each death fires one cannon that everyone in that arena hears (`Player/TributeService` on the server, `System/CannonHandler` on the client).

- **Who is a tribute:** a player whose `Arena` attribute names an arena. The attribute stays after they die, so the fallen still hear that arena's cannons.
  - Until rounds exist, every spawn joins the server's current arena (`JoinOnSpawn`), and an arena change moves everyone into it. Round flow should call `TributeService:Enter(player, arena)` and `:Leave(player)` instead.
- **The count:** kept per arena on the server (`Count`, `Tributes`, `IsAlive`, `ArenaOf`) and published as a workspace attribute per arena, e.g. `TributesForest`.
  - A death drops it the moment the `Humanoid` dies, then fires `Died(player, arena, count)` and the cannon.
  - A character removed while alive, or a player leaving, drops it quietly. `QuitFires` makes a quit fire a cannon too.
- **Signals for other systems:** `Entered(player, arena, character)` at the end of `Enter`, `Left(player, character)` in `Leave`, `Died(player, arena, count)` on a death. `BackpackService` hangs and drops the bag on these.
- **The cannon:** the `Cannon` remote goes only to players whose `Arena` matches. Each client plays `Storage.Sounds.Environment.TributeDeathSfx` (place-only, reverb baked in) flat, through `SoundService`.
  - **One at a time.** Deaths queue, and every one gets its own audible blast.
  - **The blast** is found by `PlaybackLoudness`: it counts as started once loudness passes `Blast` (60), and as passed once it stays under `Tail` (0.3) of its peak for `Settle` (0.15 s). The clip rumbles for 0.6 s, peaks near 480 at 0.7 s, and its boom has passed at about 1.6 s.
  - **With another queued,** the reverb fades over `Fade` (0.5 s), then the next starts. Close deaths land about 2.1 s apart. **With none queued,** it rings out in full (6 s).
  - **Fallbacks:** the blast counts as passed `Latest` (2 s) into the clip if it was never heard, and an announcement that never starts is dropped after `Stuck` (8 s).
- **Console:** `tributes` lists each arena's living tributes; `tributes cannon` fires a test cannon to the current arena.

### Crouch slide

Pressing C while sprinting at speed slides instead of crouching (`@Components/SlideComponent`, ported from MythFall's slide and scaled down to read physical).

- **Posture owns it:** `Posture/Config.Slide` turns a Sprint → Crouch handover into the `Slide` posture when `SlideComponent:CanActivate` passes (grounded, moving, ≥ `MinEntrySpeed`, off cooldown). While it runs it counts as the crouch, so letting go of Shift doesn't end it.
- **Endings:** standing up (speed or time), a ledge or a jump while the movement keys are still held **carries the sprint on** (`Slide.CarryOn`), whether or not C or Shift is held. The crouch only takes over once the player stops moving, and a fresh C press can slide again. Letting go of C ends it into whatever is held. A wall, water or any `CancelOn` status ends it on the spot.
- **Hand-back:** on standing up or letting go, the slide's speed eases into the walk or sprint over `BlendOut.Time` (0.25 s) instead of snapping to it.
- **Motion:** a horizontal `@impulse_velocity` (priority 1, below the dive) set every frame. Friction is scaled by the floor material; slopes pull both ways; the movement keys steer slowly and brake when held against it. `IsSliding` zeroes the walk speed. The camera sinks `CameraDrop` (1.3 studs, through `CameraHandler:HoldHeight`) with the body and rises back as the clips blend out.
- **Clips:** `SlideWindup` hands to `SlideLoop` as it ends (`Storage.Animations.Player.Movement`, Action2).
- **Weapon in hand:** if a `<weapon>SlideLoop` clip exists for the `EquippedWeapon`, the slide loops that instead (`Config.Held`), and the weapon's idle stands aside while sliding (`IdleComponent`).
  - `BowSlideLoop` (99659195965912) is `SlideLoop` with the bow held upright in the lead hand and the arrow along the slide.
  - Its source is in `ServerStorage.Archive."BowSlide clips source (built 2026-12-10)"`.
  - The windup has no bow version; the bow idle fades out over it.
- **Shooting mid-slide:** the bow's first stance is `IsSliding` (`WeaponsLibrary/Bow`). Draw, hold, fire and reload play `BowSlideAim`, `BowSlideAimIdle`, `BowSlideFire` and `BowSlideArrowEquip` over the slide.
  - These clips key only the arms, the bow and its string and arrow, so the slide keeps the body.
  - **Arms forward:** the draw, hold and fire are the crouch-walk aim's arms (`BowCrouchAimMoving`, `BowCrouchAimIdle`, `BowCrouchFireForward`), kept pointing the same way relative to the root and set on the slide's shoulders. The arrow points within 4° of straight ahead, so the bow is out in front like the crouched walking aim.
    - The left arm and bow keep their angle. The right arm is turned, and slid up to 0.5 studs into the shoulder, so the hand meets the string.
    - The crouch draw swings the bow in from 56° left; the slide draw holds it forward the whole way. The fire is turned 8° to start where the hold ends.
    - `stances[1].speeds.draw = 7 / 18` stretches the 0.58 s draw to the standing draw's 1.5 s, the same as the crouch.
  - **Reload:** the right arm follows the standing `BowArrowEquip` reach relative to the torso, so the hand still finds the quiver on the slide's leaned-back back. It eases in from the draw's start pose over 0.25 s and back to it after 0.83 s. The bow stays low and forward in the left hand.
  - **IDs (v2):** `BowSlideAim` 114269205133622, `BowSlideAimIdle` 87718295255944, `BowSlideFire` 134168029090466, `BowSlideArrowEquip` 76705430297478. The rebuild tools (`Poser`, `Builder`), the crouch sources and the v2 AnimSaves are in the source rig. The v1 clips (arms sideways) are in `ServerStorage.Archive."BowSlide clips v1, arms sideways (replaced 2026-12-10)"`.
  - **The server allows for the slide's speed:** a shot's start may be `OriginTolerance` (8) plus the shooter's speed × (ping + `OriginLead` 0.2 s) from the server's root (`RangedService.Settings`). A sliding archer's arrow started 8.0–8.7 studs off and was refused without a word: the client showed the arrow, but the server never spent or spawned it.
  - While sliding, the aim doesn't turn the body (`ProjectileAttackComponent/Config.Facing.Yield`). Turning the low slide pose swung the torso into the ground and the slide ended as `Air`. The arms still pitch to the aim, and the arrow flies to the aim point.
  - The slide's floor and wall checks look through `World.Visuals` and anything that doesn't collide (`SlideComponent/Motion.Params`). Before this, the bow's aim line ended the slide as a `Wall`.
  - A full draw takes 1.5 s and the slide about 2 s, so a draw started early fires mid-slide.
- **Jump:** Space mid-slide or just after it settles back to sprint before the humanoid leaves the ground, so it's the plain sprint jump (`RunJumpComponent`, `sprintjump`), C held or not. Nothing extra is added.
- **Length:** the drop adds `EntryBoost` 16 to the run (cap 60) and `Friction` is 17, so a 35 studs/s sprint on flat grass drops in at 50 and slides 2.35 s and 73 studs (Jae, 2026-12-20: slightly faster; 12 gave 57 studs). Slopes pull at 0.4 of gravity. A slide can't start again for `Cooldown` 2.5 s; C in that window just crouches.
- **Downhill** (`Config.Downhill`): a slope of 4° or more keeps the slide going for as long as it lasts, and speeds it up.
  - **Friction falls away** with the slope, down to 0.3 of itself by 14°. The most it reaches is 88 studs/s.
  - **Time stands still:** the slide's length isn't spent going downhill, and what was spent comes back. On the flat again it runs out as any slide does.
  - **It stays on the ground:** the slope's own downward speed is given to the body, so it doesn't skip off the hill.
  - **The view opens** (`Config.Rush`): up to 30° wider between 48 and 88 studs/s. It closes again slowly after.
  - **Measured** on a 20° hill 260 studs long: 49 to 88 studs/s in 2 s, the view from 55° to 92°, then 2.5 s of run-out on the flat.
- **Steering:** the movement keys bend the slide at `TurnRate` 150° a second, losing `TurnCost` 0.2 of the speed per 180° turned; a key held against the slide brakes instead. Under a turning camera a held key steers too, since it's camera-relative. At 60° a second it read as locked to one direction.
  - Measured with D held from a 45 studs/s drop (before the boost went to 16): a 90° turn in about 0.6 s.
- **Dust** (`Effects/Movement/SlideDust`, `Config.Dust`): the slide sends `{ Character, On }` through `AttackService:BroadcastVisual` as it starts and ends, so every client lays the dust under that body.
  - **Asset:** `Storage.Particles.MovementVFX.SlideDust` (place only), imported from Workspace 2026-12-20: a 4 × 1 × 2 part, four `Recolor` emitters, and a V wake of two beams from its `start` attachment. Its textures are uploaded by malnurp, like the Dodge and Footstep sets.
  - **Placed every frame:** the copy is anchored, hidden and non-colliding. The part sits under the root and the `start` attachment lands on the floor ahead, facing the way the body travels (below `Turn` 1 studs/s it keeps the last facing) and tilted to the slope. Over a ledge its emitters and beams pause.
  - **Recolour:** every `Recolor` emitter takes the floor's colour from `FootstepHandler/Surface/Ground` (the same look the footprints use), checked every `Repaint` 0.1 s.
  - **Not off a wet floor:** the dust pauses while the floor under it is under water.
  - **Ending:** the emitters stop with the slide and the copy goes after `Linger` 1.6 s, so its last particles play out. `Timeout` 30 s clears one whose stop never arrives.
  - Measured: the dust stayed under the body with its floor face at the floor, turned with the slide through the carve, took the grass colour, and was gone 1.6 s after the slide ended.
- **Tuning:** every number is in `SlideComponent/Config` and `SlideDust/Config`.

### Climbing

`Controllers/Character/ClimbHandler` hangs from ledges and climbs between holds. Ported from Untitled Forest Game's climb, with its own clips.

- **Controls:**
  - **Grab:** hold a key toward a ledge while in the air. Stepping off an edge while crouched catches that edge.
  - **Run up a wall:** Space into a tall wall, from a run, a walk or a standstill. A jump that meets one runs up it by itself.
  - **Climb:** the movement keys. Along a ledge is a shimmy, corners included; any other way is a hand to the hold there.
  - **Over the top:** up held for 0.3 s with nothing higher to reach for, or Space.
  - **Space** with a way held leaps there, and does nothing if there is no hold there.
  - **Let go** (Jae): C at once, or S pressed and held 0.15 s (`Sink`) on a hold with none below it.
    - S still held from climbing down doesn't count; press it again.
    - A ledge let go of isn't caught again without a key toward it, until the feet touch ground (`Released`).
- **Answering the keys:**
  - **Early Space is remembered** for 0.4 s (`Buffer`), with the way held then. It goes off the moment the hands are free.
  - **No dead wind-up:** a leap's clip is joined 0.07 s before the body sets off (`WindUp`). The rest was crouch, felt as a late key.
  - **A shimmy stops with the key,** between holds too (`Moves._rest`), and moves at 6 studs/s, between a crouch and a walk.
  - **A run carries over:** 70% of the speed at the wall is still there past a vault (`PullUp.Carry`).
- **The vault** (`Motion/Vault`): one clip, `ClimbPullUp`, is the way over everything. Don't add a second.
  - **By itself** (`Motion/Auto`, `Vault.Auto`), with only a movement key:
    - **Running** (14 studs/s or more) at a wall whose top is 2 to 6.4 studs up: over without breaking stride.
    - **Slower:** lean on the wall for 0.2 s, so standing beside one is still possible.
    - **In the air:** a ledge no higher than the chest, unless falling faster than 20 studs/s. Then the hands take the weight first.
  - **Never by itself** up stairs, while backing, sidling or crouched, or where the drop behind is past 16 studs (`FallLibrary.Safe`). Space still does those.
  - **With Space:** a low wall at once, or a taller ledge with no hang if it is still held as the hands reach it. A tap hangs instead.
  - **Heard** (Jae): cloth foley as the hands take the weight and again as the body comes over (`AnimationVisualsHandler/Config.Sounds.ClimbPullUp`). A clip joined part-way plays only the last cue it skipped.
  - **It needn't cover every wall** (Jae, 2026-12-24). Measured in the Forest: 127 of 160 low walls went over by themselves.
  - The clip is joined at the height the body is already at, and a key held past 0.7 s of it walks straight on.
  - **On the real edge:** the clip is pinned to the ledge, not to where the body stood, so the hand is always on the stone.
  - **One press, one move:** Space still held at the top does not jump. `JumpSpent` lasts until the key is let go, and `JumpComponent` keeps no press made under it.
  - A wall too thin to stand on is gone over, landing on the far side. There must be room to stand up either way.
- **The wall run** (`Motion/WallRun`, clip `WallRun`): straight up a wall too tall to vault, into whatever its top calls for.
  - **One height, however it is met** (Jae): 13 studs over the ground (`Rise.Most`), walked up to, sprinted at or jumped at.
    - What a jump had already risen counts toward it. A run always adds at least 3 (`Rise.Least`).
    - **Measured** (blank wall): 13.0 from a walk, a sprint, a walking jump, and sprint jumps from 8 and 11 studs out. 13.5 from 14 out.
  - **What comes next** is chosen on the way up:
    - A top within reach goes straight into the vault's clip.
    - A ledge further up, or to a side with that key held, is a leap off the foot that is on the wall.
    - Key still held at the ledge: over the top in one go. Let go: a hang.
    - Nothing to hold: the body drops off.
  - **One run for each time off the ground.** With the leap to the top it goes over a 26-stud wall.
  - **Sounds** (`FootstepHandler/Walls`), for every player, told by the clip: the first foot is a whole landing (`Lands`), each later one a step, with clothes between them.
- **Catching yourself** (`Grab._watch`): a jump that comes up short takes the edge and hangs from it.
  - **How far down:** up to 25 studs fallen (`Catch.Fallen`). A sprint jump reaches a ledge level with its take-off 10 down, and one 10 lower about 23 down.
  - **With no key held** the hands still go out once the body falls at 55 studs/s (`Bare`): the way it drifts, else the way it faces. A key held away means no.
  - **The weight comes first:** at that speed it is always a hang, never straight over.
  - **Every frame counts:** hands are level with a ledge for two or three frames, so falling fast it is read every frame, and a lip passed within one still counts.
  - **A due landing roll doesn't refuse it.** `IsLandRolling` is held while still in the air, so the climb asks `RollHandler:IsRolling()` instead.
- **The weight of a catch** (`Motion/Catch`, numbers in `Catch.Weight`), from 35 studs/s down:
  - **Reach:** the hands go out for the ledge up to 0.25 s before they are level with it (`ClimbReach`), so a flail turns into a grab.
  - **Stop:** the arms brake the body over about 0.1 s. It sinks past its hang, then is drawn back up under the hands.
  - **Under 9 studs fallen** both hands hold (`ClimbCatch`, 0.9 s): arms jerk straight, feet slam the wall, one slips and is put back.
  - **From 9 studs** one hand is torn off (`ClimbCatchLeft` / `Right`, 1.45 s): the body swings open on one arm, comes back and grips again.
  - **Keys wait** 0.5 s with both hands on, 1 s with one. Then any key cuts the rest short. A Space pressed too early goes off at that moment.
  - **Bumped first:** a body the wall stops up to 0.1 s before the hands have it still counts as falling (`Bump`).
  - **Sounds** are cued by the clip, so every player hears them: cloth on the jerk, thud and feet on the wall.
  - **The clips are made** by `tools/climb-catch.luau`. Its times and `Weight.Clips` must agree.
- **Room for the body** (`Graph/Room`): a hold, a way or a stand is offered only if the torso and head fit all along it. Rough rock used to snag or throw a climber.
  - **Rock doesn't push a climber.** On a ledge or in a move the body passes the rock, and these checks keep it out instead. Letting go in a tight spot puts it clear first (`Room.Free`).
  - **How it hangs:** 0.5, 0.85 or 1.2 studs off the face, the nearest that fits. A move swings out 0, 0.6 or 1.2 studs round what is between its holds.
  - **No jumps from place to place:** anything that would move the body faster than 60 studs/s is swung through (`Mover.Most`).
  - **Measured:** a test climber made 146 climbs on Forest rock, with 0 stuck and 0 teleports.
- **The graph** (`Graph`): no part is set up by hand.
  - `Scan` tiles a face into patches and casts rays for the lips on it. `Nodes` keeps each hold and what it reaches: a shimmy, a reach (4.5 studs) or a leap (9.5 across, 7.5 up, 9 down). `Corners` is the way round a corner.
  - **What can be held** (`Surface`) is judged by the part: anchored, solid, 3 studs or longer, in the map. Glass, leaves, water, doors, gates and anything the wind sways never can. Tag anything `NoClimb` to refuse it.
  - **On foot it costs one ray a frame** with a key held. Faces are read in the air with a key held, or on one, for 0.7 ms a frame (`Scan.Budget`); a patch that needs longer goes on in the next. Worst whole frame in the Forest: 2 ms.
  - **Ledges within arm's reach** are read at once (`Scan.Touch`), so a jump doesn't pass one before it is known.
- **The motion** (`Motion`): the body follows the path each clip was animated on (`Paths`, through `GlobalFunctions.RootMotion`), drawn in or out to land on the hold. Every clip plays at the pace it was animated to, never faster.
- **The look** (`Visuals`): the shoulders turn until each hand is on the hold, and the torso tips into a leap. That fine placement is the climber's own; other players see the clips.
- **Survival limits:**
  - A fall past 25 studs is too fast to catch.
  - Any damage, stun or ragdoll tears the climber off.
  - A hold that moves or breaks drops them, and the faces around it are read again.
  - `IsClimbing` is in `StatusLibrary.CombatLock`, so nobody fights from a wall.
- **Changed from the original:** the super dyno, carried speed, blind leaps and leaps over 9.5 studs are out.
- **Roblox's own ladder climb** takes any stack of thin ledges for a ladder. It is now on only in front of a `TrussPart` (`Config.Ladder`).
- **Clips:** `Storage.Animations.Player.Movement.Climbing` (place only), 26 of them, found by name.
- **Trying it:** `parkour` in the console puts up a course with a sign on each wall and gap, and takes you there. `course off` takes it away and puts you back.
- **A new leap** is one `Launches` entry in `Config.Dyno` with its angle, clip and `Paths` module.

### Falling

One rule says what a fall does to a body: `Libraries/CharacterLibrary/FallLibrary`. The server hurts by it, and each client lands by it.

| Studs fallen | Landing | Health lost | With a roll |
| --- | --- | --- | --- |
| up to 16 | on the feet | none | none |
| 16 to 40 | heavy: held in place for 1.13 s | 2% to 44%, growing evenly | 14 studs less, so free up to 30 |
| 40 to 70 | limp: the body hits as a ragdoll and lies there | 44% to almost all | nobody rolls out of it |
| 70 and up | limp | all of it | |

- **Counted from the highest point,** however the body left the ground. The numbers are `Safe`, `Rolled`, `Limp` and `Deadly`.
- **Judged on the server** (`Services/Player/FallService`). No client reports a fall, only its roll.
  - **How far:** in a free fall, height plus `v² / 2g` stays the same all the way down. So any one frame gives the start of the fall, and a late or skipped frame loses none of it.
  - **Landed** (`FallLibrary.Follow`): down to a quarter of its fastest speed within 0.6 s, with something solid within 5 studs under it.
  - **That floor is looked for** for 0.5 s after the stop (`Config.Look`), since a body can glance off an edge and come to rest beside it.
  - **Bumped, not landed:** a floor nearer than 1.8 studs under the root (`Config.Stood`) is an edge the chest is against, unless the body is limp.
  - **Moved, not fallen:** a teleport, or a body held in the air, costs nothing.
- **Never hurt by a fall:** mobs, morphs, anyone a scene is moving (`Config.Held`), and anyone who comes down in water 4.4 studs deep or more.
- **Going limp** (`FallService/Limp`): the body is let go just before the ground, so it never stands the landing first.
  - **When:** 0.15 s short of it. A player's is called 0.2 s and their ping sooner, because the server sees them late.
  - **How long it lies:** 1.6 s from 40 studs, up to 3 s just short of 70. It gets up as from any ragdoll. The dead stay down.
  - **It folds up where it lands** (`RagdollService.Soak`): for 0.4 s no limb may rise faster than 2 studs/s. Without that, its stiff legs sprang the body back up.
- **What each client adds:**
  - **On the feet:** `LandComponent` plays the heavy landing for any fall that hurts. It used to go by time in the air.
  - **Limp:** `FallHandler` follows every ragdolled body. On the frame it stops it sounds, pushes dust out round it, and shakes and dips the view of the one who fell.
- **A limp body lands in three layers** (Jae), all on the same frame:
  - **The ground:** the floor's own landing sound, as for a landing on the feet (`FootstepHandler/Sounds.Land`).
  - **The weight:** a short, heavy thud (`Movement.ThudSfx`).
  - **The clothes:** cloth foley (`Movement.ClothSfx`).
  - **Louder the further it fell,** up to 1.8 times. Dust and shake still need 16 studs.
  - **However it went limp:** thrown by a wolf, tackled, knocked down or fallen. It sounds from 10 studs/s down, at 0.4 of the volume, and in full from 40 (`Light`).
  - **One landing to a bounce:** the same body isn't heard again for 0.35 s (`Again`). A pair scene moving it is never a landing.
  - The last two are folders of Sound instances (place only), so takes and volumes are tuned in Studio. The files are from Pro Sound Effects.
- **On the way down** (`FallHandler/Rush`): clothes tearing in the wind, on every player's body.
  - **By speed:** from 58 studs/s down, about 8 studs of falling, and full at 130. An ordinary jump stays silent.
  - **It stops** on the frame the fall does. Swimming, climbing and scenes have none.
  - **The file** is `Storage.Sounds.Movement.ClothFreefall` (place only). It belongs to another group, so this game needs its owner's permission to play it live.
- **On the feet,** a fall that hurts also plays `Movement.Land.Heavy`, a stand-in.
- **For other systems:** `FallService.Landed(character, fallen, harm)` fires for every fall past `Safe`.
- **Trying it:** `fall 30`, `fall 45` or `fall 75` in the console.

---

## Adding a handler

1. Create `ReplicatedStorage/Modules/Client/Controllers/<Group>/MyHandler.luau`, or a directory with
   `init.luau` if it needs children.
2. `Jloader.CreateHandler({ Name = script.Name })`, define lifecycle methods, `return` it.

That is all — the bootstrap finds it. Groups are `Camera/`, `Character/` and `System/`; add a folder
if none fits.

---

## Adding a component

Components are ModuleScripts in an **`@Components` folder inside the handler**, loaded by that
handler rather than by the bootstrap:

```lua
MyHandler.components = Jloader.GlobalFunctions.Components.Load(script)
```

Drop the module in `@Components/` and it is loaded, keyed by its name. Anything else in the handler
— a `Config`, a helper — is left alone by virtue of not being in that folder. A module that fails to
require warns and is skipped rather than taking the handler down.

Combat components implement `CanActivate`, `Activate`, `Deactivate` and optionally `Init`, all taking
`(controller, combatState)`. `CombatHandler:BeginBranch` resolves them by name as
`<Branch>AttackComponent`.

Use `AttackService` rather than hand-rolling swing plumbing:

```lua
local AttackService = controller.AttackService

local track = AttackService:SwapTrack(controller, KEY, character, animationName, properties)
AttackService:ScheduleEaseOut(controller, KEY, track, timing)
AttackService:ScheduleHitbox(controller, KEY, character, timing, { weaponId = weaponId })
AttackService:ScheduleImpulse(controller, KEY, character, timing)
AttackService:CancelSwing(controller, KEY)   --@ cancels all of the above
```

`KEY` is one string per swing. The service namespaces its own sub-keys underneath it, so the three
schedules cannot cancel each other.

---

## Adding a service

Create `ServerScriptService/Server/Services/<Area>/MyService.luau` in the area folder it belongs to,
`Jloader.CreateService({...})`, and `return` it. Folders are walked, so any depth works. A new area gets a
new Folder. Service names must stay unique, because they're looked up by name.

A shared utility that both sides need is not a service. Put it in the matching
`JLoader/Shared/GlobalFunctions/<Category>/` folder and reach it as `controller.MyThing`.

---

## Adding a weapon

Three things must agree on one name — say `Sword`:

1. `ReplicatedStorage/Libraries/WeaponsLibrary/Sword.luau` — the config below.
2. The `Tool.Name` handed to the player.
3. The animation prefix: `SwordIdle`, `SwordAttack1` … `SwordAttack{N}`.

A `Tool` is only an identity marker. It carries an **invisible Handle** cloned from
`Storage.Models.RigParts.Handle`; the visible weapon is transplanted onto the character by
`ServerController:ApplyRig`, which fires on `Character.ChildAdded` and reads `Tool.Name`.
`RequiresHandle` defaults true, so a Tool without a Handle can never be equipped — and the rig path
only runs on equip, so it silently never runs at all.

`WeaponsLibrary` is resolved with `GetDescendants`, so weapons may be grouped into subfolders.

To show the weapon on the body while it's stowed, add a model named after it to
`Storage.Models.Sheathes` (see "Sheathes and worn gear"). Any weapon with a rig can already be a pickup (see "Pickups").
To make it throwable, see "Throwing weapons".

```lua
return {
    Rig = "SwordRig",              --@ Model under Storage.Rigs. nil = no geometry
    RigAttachments = { "Spin" },   --@ Rig attachments carried onto the character limb
    MaxCombo = 4,

    attack_speed = 1,              --@ Number, or a table keyed by combo index
    attack_cooldown = 0.5,
    attack_cooldown_final = 2,     --@ Used on the last combo instead
    attack_duration = { 0.733, 0.850, 0.750, 2 },

    ease_out = 0.1,                --@ Decelerate the tail of the swing
    ease_pause = 0.05,
    ease_fade = 0.25,

    hit_stop = 0.06,               --@ Freeze frame on a clean hit; 0 turns it off

    light_impulse = {
        speed = 8, duration = 0.8, falloff = 0.5,
        priority = 1,              --@ A live higher-priority impulse cannot be stomped
        influence = 0.65,          --@ Share of walk speed that stays live during the push
        impulse = { {...}, {...} },      --@ Optional per-combo override
        impulse_delay = { 0.45, 0.55, 0.383, 0.25 },
    },

    --@ The victim's shove. Omit it entirely and it mirrors the attacker's own step above.
    knockback = {
        speed = 8, duration = 0.8, falloff = 0.5,
        priority = 1,
        knockback = { [4] = { speed = 20, duration = 1.2 } },  --@ Per-combo, same as the others
    },

    hitbox = {
        shape = "Box",             --@ Box, Sphere or Cylinder
        size = Vector3.new(6, 5, 7),
        offset = Vector3.new(0, 0, -4),
        duration = 0.1,
        max_targets = -1,
        effect = "BladeHit",       --@ Impact particle under CombatVFX.Hit
        hitbox = {                 --@ Per-combo overrides, inheriting anything not restated
            [4] = { size = Vector3.new(9, 6, 9), hitbox_delay = 0.8 },
        },
    },
}
```

Notes that are not obvious:

- **`size` is one Vector3 whatever the shape.** `Box` and `Cylinder` read all of it (the cylinder
  takes radius from X and height from Y); `Sphere` uses X as the radius.
  `CombatConfig:BuildHitboxData` does the translation, so a weapon can change shape without changing
  which key it authors.
- **The hitbox fires on the impulse cue** unless the block sets its own `hitbox_delay` — a number or
  a table keyed by combo at the top level, or a number inside a per-combo entry, which wins for that
  hit.
- **Keep `offset.Z` at roughly half of `size.Z`** so the near edge stays on the character and reach
  reads off `size.Z` alone.
- **Timings are authored at 1x.** `attack_speed` divides `attack_duration`, the cooldowns, the
  `ease_*` values, `impulse_delay`, the impulse `duration`/`falloff` and the hitbox `duration`; it
  multiplies impulse `speed`; it does not touch `influence` or `priority`.
- **A clean hit freezes the swing for `hit_stop` seconds.**
  - The default is `Defaults.HitStop` (0.06) in the CombatHandler `Config`. Fists (`Melee`) and the `Bow` set 0.
  - It's a number or a table keyed by combo index, and `attack_speed` doesn't scale it.
  - Only the first clean hit of a swing freezes it. A guarded or immune target doesn't.
  - The victim's hit reaction holds for the same time: `Effects/Combat/Hit` resolves it from the hit's weapon and combo (`CombatConfig:ResolveHitStop`). Hits without a weapon config, like the push, don't freeze.
- **Every client plays the hit reaction itself, players included.**
  - A player victim's own copy replicates from their client a round trip late, so on everyone else's screen PvP hits used to react later than NPC hits.
  - `Hit.PlayReaction` now plays a local copy on any other player's character and stops the replicated one when it arrives. Only the victim's own copy replicates.
  - `AttackService:Freeze` pauses the attacker's track, which replicates to everyone, and holds the swing's ease-out back by the same time, so the frozen frames are added to the swing, not cut from its end.
  - It plays alongside the attacker's `HitDealt` shake (`ShakeLibrary`), which `Effects/Combat/Hit` already plays on every hit.
- **A typo'd key is silent.** `ResolveNumber` falls back to a default on an unknown or wrongly-typed
  value, so `attack_duraton` produces default timing and no warning. Check spelling against this list
  before assuming a weapon is misbehaving.

### Bow drawstring

- **Every bow tier shares one boned rig.**
  - `Bow.luau` names `Storage.Rigs.DrawstringBowRig`, built from the Iron authoring rig.
  - Tier models live at `Storage.Models.Weapons.Bow.<Tier>` (`Wooden`, `Stone`, `Diamond`).
  - Each one is a skinned `Bow` mesh with bones `HANDLE` › `TOPSTRING` / `MIDDLESTRING` / `BOTTOMSTRING`.
  - Each one also carries a nested `Arrow` on `ArrowMotor`, plus `ArrowIdle` and `ArrowAim` attachments.
- **A tier's `RigOffset` is `IronC1 * TierC1:Inverse()`.**
  - These are the `Left Arm.Bow` joint C1s from the authoring rigs.
  - The rig's joint then holds each tier exactly where its own authoring rig did (checked at 0 error per tier).
- **One aim set plays on every tier.**
  - It was uploaded once from the Iron rig to the owning group:

    | Animation | Clip | Asset id |
    |---|---|---|
    | `BowAim` | `ArrowStringAim` | 97598041602039 |
    | `BowAimIdle` | `ArrowStringAimIdle` | 89639294898084 |
    | `BowFire` | `ArrowStringFire` | 114872029209642 |

  - The IDs sit on the `Animation` instances under `Storage.Animations.Player.Combat.Bow`, which `projectile.animations` names.
  - The clips pose the bow, the arrow and the string bones; `MIDDLESTRING` pulls back about 2 studs at full draw.
  - `BowIdle` and `BowArrowEquip` are unchanged. The arrow's rest pose relative to `Left Arm` matches the old rig, so they still line up.
- **The release starts at the string's snap.**
  - `projectile.starts.fire = 5 / 60` skips the clip's opening over-pull. The arrow leaves at `release_at` 0, so the string now reaches rest 0.08 s after the shot instead of 0.17 s.
  - `starts` takes any clip key (`draw`, `hold`, `fire`, `reload`). `Cycle` and the observers' nock timing both subtract it from the clip length.
- **Arrows ignore blocks.**
  - `projectile.unblockable = true` makes `RangedService` land the hit through a guard and a counter: `LandHit` → `ApplyKnockback` → `CanHit`'s `unblockable`.
  - A blocked arrow costs no block health; it hits like an unguarded one. Leave the key out (or false) for a projectile a block should stop.
- **Names are load-bearing.**
  - Poses bind by part and bone name (`Bow`, `Arrow`, `HANDLE`, `MIDDLESTRING`), so a renamed one silently stops animating.
  - The arrow's motor must not be called `Arrow`. `Nock` looks the arrow up with `FindFirstChild("Arrow")`, and a Motor6D with that name would shadow it.
- **Authoring rigs and archives.**
  - The authoring rigs are `Workspace.UpdatedBows.Fixed<Wooden|Iron|Diamond>BowDrawstring`.
  - The Iron rig's AnimSaves carry the `AssetId`/`AnimKey` stamps.
  - The old rig and tier meshes are in `ServerStorage.Archive` (`IronBowRig_2026-11-14`, `BowTiers_2026-11-14`).
  - The replaced IDs were `BowAim` 72786093703458, `BowAimIdle` 95380297507336 and `BowFire` 125503774287908.

### Crouched bow (stances)

- **A stance swaps the clip set while a status holds.**
  - `projectile.stances` is a list. The first entry whose `status` the archer has wins; with none, `animations` plays as before.
  - Each entry can set `animations` (still clips), `moving` (clips by direction while walking), `under` and `speeds`.
  - `moving.<key>` is one name for every direction, or a `Forward`/`Backward`/`Left`/`Right` table. A key it leaves out falls back to the still clip, then to the standing one.
  - The direction is read from `MoveDirection` against the root. Within `Config.Stance.SideAngle` (25°) of the side axis the side clip plays; otherwise forward or back.
- **`under` keeps the hold clip playing beneath a phase.**
  - The crouched draw and fire leave the legs (or the legs' walk) to the held-draw loop, so they play at `OverPriority` (Action4) over it at Action3.
  - Standing clips have no `under`, so the standing cycle is unchanged.
- **Switching mid-phase** (crouching while drawn, turning while firing) waits `Config.Stance.Settle` (0.12 s), then swaps each playing clip at the same share of its length.
  - One-shot clips are re-timed so they end when the phase does. Loops keep their own speed.
  - In `ProjectileAttackComponent`, `Tracks` plays and swaps the clips, `Stance` picks them, and `Cycle` only runs the phases.
- **The bow's crouch set** came from `Workspace.testbowanimcrouch`, uploaded to group 724361513 (AnimSaves stamped with `AssetId`/`AnimKey`):

  | Animation | Clip | Asset id |
  |---|---|---|
  | `BowCrouchAim` | `CrouchAimTransition` | 122500877250159 |
  | `BowCrouchAimMoving` | `CrouchAimTransitionLegless` (stand-in) | 75867936784141 |
  | `BowCrouchAimIdle` | `CrouchAimIdle_1` | 127483269221789 |
  | `BowCrouchAimWalkForward` | `CrouchAimWalkForward` | 127549575127342 |
  | `BowCrouchAimWalkBackward` | `CrouchAimWalkBack` | 106925017119348 |
  | `BowCrouchAimWalkLeft` | `CrouchAimIWalkLeft` | 117269654189448 |
  | `BowCrouchAimWalkRight` | `CrouchAimWalkRight` | 72074975203100 |
  | `BowCrouchFire` | `CrouchAimIdleFire` | 83401324748695 |
  | `BowCrouchFireForward` | `CrouchAimIWalkForwardFire` | 77715963337481 |
  | `BowCrouchFireBackward` | `CrouchAimBackWalkFire` | 105202767940943 |
  | `BowCrouchFireLeft` | `CrouchAimWalkLeftFire` | 110060481055674 |
  | `BowCrouchFireRight` | `CrouchAimWalkRightFire` | 136086179505800 |
  | `BowCrouchArrowEquip` | `ServerStorage.BowCrouchStandIns.CrouchArrowEquipRetarget` (stand-in) | 137109686725295 |

  - The source dummy has since been removed from the place. Any clip can be fetched back by id with `KeyframeSequenceProvider:GetKeyframeSequenceAsync`.
  - Dead upload: 108555550737268, the first reload stand-in (the standing reload's arm angles over a crouched torso pushed the arms into the legs).
- **Two stand-ins until real clips exist:**
  - `BowCrouchArrowEquip` is `BowArrowEquip` retargeted onto `CrouchIdle`'s torso. Each frame's shoulder rotation keeps the standing arm's direction in world space, so the hand still reaches back over the shoulder. Root, torso, head and legs are at weight 0, so the crouch idle or crouch walk holds the body.
  - `BowCrouchAimMoving` is `BowCrouchAim` with its legs at weight 0. Drawing while walking then keeps the held walk's steps.
- **Crouching caps walk speed at 5** (`StatusLibrary` `IsCrouching` uses a `Min` modifier), so aiming's 8 no longer outranks it. Standing aim stays 8.
- **Not covered yet:** crouched with the bow out but not aiming plays `CrouchIdle`, which was made empty-handed, so the bow passes through the left leg.

### Arm pitch across the aim

- **`arm_pitch.axis = "Aim"`** (the Bow) turns both shoulders together about one line across the aim, through the midpoint between them (`Aim.PitchArms`).
  - The bow, the arrow and both hands then tilt as one piece, and the arrow's pitch follows the arm pitch one-for-one.
  - **Why:** in a bow stance the shoulder line runs almost along the arrow. Turning about it (the default, still used by throws) mostly swung the arrow sideways: 0–60° moved the arrow's pitch only 5–6°. The correction loop then wound up to its 60° cap and drove the right hand into the torso and right leg, worst while crouched, whose clips hold the arrow 13° higher.
  - Measured on the rig: a level crouched shot settles at −13°, −25° aim at −38°, and the right hand stays in front of the torso.
- **Why the crouch broke before:** the standing bow clips leave the legs unkeyed but key the `Torso` upright, so a crouched archer's torso popped up over crouched legs.
- **Timing:** `speeds.draw = 7 / 18` stretches the 0.58 s crouched draw to the standing draw's 1.5 s, so the charge sound and other players' nock timing stay in step. The crouched fire runs 0.75 s against the standing 0.67 s.

### Bow handling

What the archer can do while aiming, all in `ProjectileAttackComponent`.

- **Crouched shots fly flatter.** A stance's `flight` holds shares of the weapon's own `speed`, `gravity` and `drag` (`ProjectileService.NewShot`).
  - The bow's `IsCrouching` stance is `speed 1.2, gravity 0.4`: the arrow falls about a quarter as far as a standing shot.
  - The shot carries its stance name, so the server and every other client fly the same arrow.
- **Tired arms** (`Aiming/Shake`): at full draw the arms, bow and arrow start to tremble after 0.8 s, and are at their worst 4.5 s later.
  - **Only to look at** (Jae, 2026-12-25). `Aim.Steady` takes the tremble back out before the aim line, its dot and the shot are worked out.
  - `hold_shake` is the weapon's share of it; a stance's own replaces it (crouched 0.5). Other players see it too, and nothing is sent for it.
- **Leaning** (`Aiming/Peek`): hold Q or E while aiming a weapon with `lean = true`.
  - **Only the upper body tilts** (24° at the waist). `LeanComponent/Peek` undoes the tilt in the hips, so the legs stay as their clip has them.
  - **The camera** goes past the leaned head to that side (`Config.Peek.Camera`). A wall stops both it and the lean short.
  - **Q alone no longer rolls forward** while aiming. Q with A, S or D still dodges (`DiveComponent/Config.Peeking`).
  - **Item prompts are off** while aiming, since E leans.
  - Others get the lean from the server as the attribute `ProjectileLean`.
- **R loads an arrow** without drawing it (`Styles/Draw.Reload`). Pressed as an arrow is loosed, it loads the next one right after.
  - Clicking with no arrow on the string still loads and draws.
  - A style without `Reload` (throws) leaves the key to the heavy attack.

### Arrows and quivers

- **The arrow** is one mesh in three kinds of place: `Storage.Models.Projectiles.Arrow` (in flight and on the ground), under the rig's `Bow`, and under each bow tier. It runs along its Y axis with the head at -Y, so two attachments describe it and no code assumes its shape:
  - **`Tip`:** the arrowhead, X axis forward. Shots start there, flight follows it, and it's the end that sticks in (`ProjectileService.Tip` / `Place` / `Stuck`). Without one, the middle of the part's +X face is used.
  - **`Grip`:** the frame the clips and nock points place. It's `ArrowMotor`'s C1 and the reload weld's C1. It sits where the old arrow's centre was, so the nock end still meets the string and the clips play unchanged.
  - The old arrows are in `ServerStorage.Archive.Arrows_2026-11-29`. The authoring pieces are `Workspace.NEWARROWEXAMPLE` and `QUIVEREXAMPLE`.
- **A shot that starts inside something** begins just in front of it (`Shot`'s `clear`, `MuzzleSkin`). At full draw the arrow's tip is 4.7 studs from the root, so a point-blank shot would otherwise start behind its target.
- **Quivers** are Models in `Storage.Models.Quivers`; a weapon names one in `projectile.quiver`. A new quiver is a new model, no code:
  - It's a gear model (see "Sheathes and worn gear"). `Bag` sways with the arrows riding in it, and every other part (`Belt`) is fixed to the limb.
  - `Arrows` holds `Arrow1` to `ArrowN`. The number of slots is the capacity, and the highest filled slot is drawn first. `Quiver` has 12: Jae's 7 example arrows (slots 1-7) and 5 placed between them.
  - It opens over the right shoulder, the side of the hand that reloads. The version that opened on the left is `ServerStorage.Archive.Quiver_2026-11-29`.
- **`QuiverService`** (server) owns the count. `AmmoService` (shared) reads it from attributes on the character: `QuiverArrows`, `QuiverCapacity`, `QuiverDrawn` and `ProjectileNocked`.
  - **Worn** while the weapon is anywhere on the player, held or stowed. Taking the weapon away removes the quiver, and getting it back restores the same count. Morphs don't wear one.
  - **A life starts** with a full quiver and one arrow on the string. Only a death refills it.
  - **Shooting** spends the arrow on the string; the server refuses a shot without one.
  - **Reloading** moves one arrow from the quiver to the string, counted when the reload finishes. A cancelled reload costs nothing.
  - **Empty:** the bow won't start a reload.
  - A weapon without `projectile.quiver` never runs out, and its arrows can't be picked up.
- **In the hand** (`ProjectileAttackComponent/Arrow/Quiver`): the top arrow hides in the quiver on the frame the reload's arrow appears in the hand, on every client. It stays hidden until the server's count catches up (`QuiverCommit` at most), so it never flickers back.
- **Landing:** every counted shot leaves a real arrow where it lands (see "Where shots land"). Arrows lie in the world for `Lifetime` 300 s, and one that falls into the void is lost.
- **Picking up:** spent arrows are `PickupService`'s `Arrow` kind (see "Pickups"). Any living player wearing a quiver with room can take one, not only the one who shot it.

### Throwing weapons

The Spear, Trident, Dagger and Rock can be thrown. A thrown weapon leaves its owner's inventory, flies as itself, and becomes a pickup where it lands.

- **Controls** (`ProjectileAttackComponent/Styles/Throw`):
  - **Hold right click** to wind up, then hold the aim. Let go to cancel, and the weapon swings as usual. Pressed mid-swing or while stunned, it winds up once that's over, if it's still held.
  - **Left click** throws. Clicked mid-windup, it throws as the windup ends. After that click, letting go of right click doesn't cancel.
  - It has to be a new click, so a left click still held from swinging never throws.
  - Blocking, diving, a stun, a ragdoll or a pair scene cancels it, like the bow.
  - **Right click is also push:** with ShiftLock on, a tap under `Config.Throw.Tap` (0.15 s) still pushes or tackles. The windup waits that long first.
- **Aiming:** the throw goes where the cursor is. The camera is not forced into ShiftLock; with ShiftLock on, that is the middle of the screen.
  - Roblox freezes the cursor where it is for as long as right click is held, so without ShiftLock the throw goes to that frozen point as the camera turns.
  - `aim_lock = true` in a weapon's `throw` opts back into ShiftLock's view while aiming (`CameraHandler:HoldLock`); `UpdateCamera` re-centres the cursor after Roblox's camera freezes it.
- **Legs** (`pause_idle`): the throw clips leave the legs off so walking can move them. `<Weapon>Idle` has its legs on, so `IdleComponent` pauses it for the whole throw. Otherwise its legs show through.
  - Standing still, the feet still slide up to 0.17 studs, because R6 legs hang from the swaying torso. Roblox's rarer default idle (180435792, 1 in 10) also turns the legs by about 5°.
  - The source clip's own leg poses (off) cancel the sway: with them on, the feet don't move.
- **The throw:**
  - **It leaves the hand** `release_at` into the release clip (4/60 s by default; the Spear's is 7/60 and the Dagger's 5/60, where their clips let go). The thrower's own client hides it right away (`Hand`), and the server takes the Tool. If the server refuses, it shows again after `Config.Throw.Confirm`.
  - The rest of the clip plays out with the weapon gone (`Weapon.Keep`), unless another weapon is equipped.
  - **It starts from `from`**, a fixed point in front of the thrower that turns with the aim's pitch, not from the weapon's animated tip. At release, the tip moves about 4 studs a frame, so on a slow frame it could start past the server's `OriginTolerance` (8) and be refused.
  - **It flies** as its own mesh in its own tier, led by its `Tip`.
- **Damage** is `throw.damage` times the tier's multiplier. The shot carries the tier it was launched with, because the thrower's hands are empty when it lands. Arrows do too, so switching weapons mid-flight doesn't change their damage.
- **Throws ignore blocks** (`unblockable`), as arrows do.
- **Spears and tridents impale** (`throw.impale`; daggers just stick):
  - **Deeper:** the tip sinks `impale.depth` (2.6 spear, 2.8 trident) into a body, instead of `stick_depth`.
  - **Carry:** the hit ragdolls the victim for `ragdoll` seconds and carries them along the throw at `speed` (38 / 34) with `lift` (14) up. It goes through `CombatService:ApplyFinisher`, so mobs that bone-ragdoll or slide get the same. The weapon stays lodged in them.
  - **Measured:** a spear hit carried a player about 12 studs in 0.75 s, ragdolled; they got up normally after.
  - **Into a wall** (`RangedService/Pin`, `Settings.Pin`): the carry is looked along for `Look` (0.6 s) worth of travel. A wall there (a surface whose normal is under `Steep` 0.6 upward) pins the victim when they would reach it.
    - **Body:** the torso is stood upright, facing out along the wall's normal, `Gap` (0.05) off its face, and anchored; the head and limbs stay ragdolled. Pinned at its tumbling angle and sunk into the wall, the limbs ground against it and jittered (about 0.1 studs a frame); upright with the gap they settle to about 0.01–0.03.
    - **Weapon:** the real drop is stuck into the wall through the body (`LandingService:Pin`, at `impale.depth`); it stays until picked up, or falls after its `lodge_time` when more than 8 studs up.
    - **Release:** a living victim hangs for `Hold` (1.5 s, ragdoll held as long), then falls. A dead one stays pinned until the weapon falls or is picked up; the corpse clone made at respawn keeps the pin (`ImpalePinned` on its torso).
    - **Kills carry too:** a killing throw throws the body along the same path (`Pin.Throw`) and can pin it.
    - **Measured:** pinned 0.35 s after a hit 13 studs from a wall, with the spear through. A living victim fell after the hold, while the spear stayed in the wall. A dead one stayed pinned through respawn, and taking the spear released its corpse.
- **The quiver isn't touched** by a throw (`RangedService/Spend`).
- **Where it lands:** see "Where shots land". Thrown weapons are `Kept`, so they never despawn or get lost. `lodge_time` (3 s) is how long one stays in a body, or too high to reach, before it falls.

**Making a weapon throwable:**

1. **Clips:** three `Animation`s: `<Weapon>ThrowWindup`, `<Weapon>ThrowHold` and `<Weapon>ThrowRelease` (or name others in `throw.animations`).
   - They have to animate that weapon's own part (the spear's is `blade`, the trident's is `diamond trident`, the dagger's is `knife`), so each weapon needs its own set.
   - In the release clip, keep the weapon gripped after `release_at`. If the clip flies it away, other players can briefly see a second one.
2. **`Tip`:** an attachment on the weapon's point, X axis forward, on its rig mesh **and every tier's model**. The output warns if one's missing.
3. **`throw = {}`** in its `WeaponsLibrary` entry. Anything you leave out comes from `Defaults.Throw` (CombatHandler `Config`), with `%s` replaced by the weapon's name. The throwables only set `damage`, `speed` and `gravity`, plus `release_at` where the clip lets go later than frame 4.

| Weapon | Damage (Wooden / Stone / Diamond) | Speed | Gravity | Windup | Hold | Release |
|---|---|---|---|---|---|---|
| Spear | 18 / 27 / 36 | 140 | 0.4 | 114009802519215 | 98851504451653 | 121468657061103 |
| Trident | 22 / 33 / 44 | 120 | 0.5 | 122708308535262 | 84783072024983 | 95378681822892 |
| Dagger | 14 / 21 / 28 | 150 | 0.35 | 93272436037835 | 85821064795789 | 90822037943106 |
| Rock | 9 (no tiers) | 115 | 0.55 | the Dagger's | the Dagger's | the Dagger's |

- **A throw that bounces** (`throw.rebounds`, `ProjectileService/Config.Rebound`): the Rock sticks in nothing.
  - **Off the world:** up to 6 bounces, each keeping 0.3 of its speed into the surface and 0.6 along it. It then lies where it stops.
  - **Off a body:** it hurts once, falls back off them, and can't hurt anyone after that.
  - **Into water:** it sinks and lies on the bed.
  - **Heard** (Jae: nothing that rings like metal): a dull thud on a body (`Weapons.Rock.Hit`), and a dry knock on stone, dirt or wood (`Weapons.Rock.Impact`).
    - Each bounce is quieter: a look's `Impact.Quiet` and `Full` say how much of the loudness comes from the speed.
  - **The same everywhere:** the server and every client work out the same bounces and the same resting pose (`World/Lay`).

- **Source:**
  - **Trident:** `Workspace["SPEAR&TRIDENTTHROWEXAMPLE"]` (`ThrowWindup`, `ThrowHoldLoop`, `ThrowRelease`). Its release clip holds the weapon's frame-4 pose to the end (the original flies it 16 studs ahead).
  - **Spear:** `Workspace.SpearRigThrow` (`ThrowWindup_1`, `ThrowHoldLoop`, `ThrowFire`). The uploaded release is `ThrowFireHeld`, which holds `blade`'s frame-7 pose to the end.
  - **Dagger:** `Workspace.DaggerRigThrow` (`ThrowWindup`, `ThrowHoldLoop`, `ThrowFire`). The uploaded release is `ThrowFireHeld`, which holds `knife`'s frame-5 pose to the end.
- **A new way to launch something** is a new key in `CombatHandler/Config/Ranged`, its checks in `Schema`, and the style that key names in `ProjectileAttackComponent/Styles` (`Types.Style`). `projectile` uses `Draw` (the bow), and `throw` uses `Throw`.

### Cursor and hit markers

`Interface/CursorHandler` owns the mouse cursor for the whole game (new look 2026-12-25, chosen by Jae).

- **The look:** thin bright lines, worn metal that fades out, and a soft shadow.
  - No black outlines, bevels, chips, gold, glow or bounce: they read as "a wannabe simulator survival" (Jae).
  - Two colours (`Ink.Palette`): `Bone` for everything, and `Blood` only for a head shot, a kill, or no arrows.
- **Mouse** (`Head`): the worn head of an arrow, with its point on the exact spot. Shown while the camera is free.
  - It grows a little over a button or an item in reach, and shrinks while pressed.
  - It never draws under its real size (`Least`), on however small a screen: Roblox blurs its thin edges if it shrinks. The hit marks do the same.
  - Until its image has loaded, the system's own mouse stands in. Nothing shows for touch.
- **Shift lock** (`Scope`, `Sights/Lock`): one thin ring, solid at the bottom and worn away at the top, "almost like a half scope" (Jae).
  - It is drawn live, not an image. `Open` is how much of the top is gone, and `Config.Scope.Wear` dims it unevenly.
  - It closes a little over an item in reach. `CursorHandler:Over(true)` hides it, so it never covers a prompt's letter.
- **Bow** (`Sights/Bow`, 2026-12-25, after The Last of Us Part I): a dot in a small cup, with a line to each side.
  - **Built by the pull:** the shift lock's ring shrinks to the cup, the dot comes in, and the side lines (`Rail`) grow for as long as the string is pulled. The cup's gap closes at full draw: that means shoot.
  - **Let go** and it flies apart; cancel, and it runs back. Every part's share of the pull is in `Config.Sights.Bow`.
  - **Distance marks** under the dot were tried and taken out (Jae). A weapon with `drop_marks = { 50, 100, 150 }` still gets them.
- **Throwables** (`Sights/Throw`, through `Draw`): the shift lock's own ring. It opens as a draw starts, closes with the draw, and is whole at full draw. **A whole ring means shoot.**
  - It is thrown open for a moment as the shot goes, and is dim with nothing to shoot.
  - Crouching makes it smaller.
  - It also shows with the camera free, but only while drawing (`Config.Aiming`); the mouse returns after.
  - **Arrows left** (`Bow/Count`): a small worn arrow, of the same metal as the mouse (`Cursor_Arrow`), and a number beside it. Like the mouse, it never draws under its real size. It shows for a moment when the count changes, stays up at 2 or fewer, and is red at 0.
- **Every part must tell the player something** (Jae), and a first-time player should get it unaided. Show a state by moving what is already there.
- **Hit marks** (`Marks`): four worn slivers of the mouse's metal on the diagonals, points inward, on any hit the local player lands (`Effects/Combat/Hit.Dealt`). Melee marks at once; projectiles only when the server lands the hit.
  - **Hit** is white and brief. **Head shot** is red and held. **Kill** is red, longer, and held longest. A lesser mark never cuts off a greater one.
  - **`Headshot`** fades in small, thin and white under the cursor on a head shot, then fades out. The red mark carries it; the word stays quiet (Jae: big red capitals were "tacky & invasive"). When the hit kills, the kill line takes its place.
  - A head shot's damage is still doubled (`RangedService.Settings.HeadMultiplier`).
  - A throw's mark stays where it was aimed (`Expect`), since the weapon is gone.
- **Sounds:** `Interface.Headshot` and `Interface.Kill` play if Sounds with those names are put in `Storage.Sounds.Interface`. Silent until then.
- **A new sight** is a module in `Sights` plus its entry in `Config.Sights`; a drawn weapon's can reuse `Draw`. Its `Step` returns how the ring stands (`Radius`, `Open`, `Opacity`). Show it by calling `CursorHandler:Present({ Sight, Phase, Progress, ... })` every frame before `Config.Priority` (Camera + 4). Present nothing, and the plain shift lock is back.
- **Where it sits:** always at `UserInputService:GetMouseLocation()`, never on the aim line. When the camera locks, that is the middle of the screen, and the sight fades in there instead of travelling.
- **Images** (group owned): `Config.Head.Image` (`Cursor_Head`) and `Config.Marks.Image` (`Cursor_HitMark`).
- **Unused now:** the place-only template `Storage.UIFolder.RangedCursorUI` and the Open Notch images.

### Interaction prompts

Everything a player can use in the world looks the same: pickups, doors, fires, a bowing bird. Jae picked this look on 2026-12-25 ("Worn dial"), modelled on The Last of Us.

- **What a player sees:**
  - **Close by:** a small empty ring over the item. Only the nearest 4 show, never through a wall, and they make way for an open key.
  - **In reach:** the ring opens into a pale key with a dark letter.
  - **Words** ("Pick up Rock") show only while the mouse is within 120 px of the item. On gamepad and touch they always show.
  - **Held:** the key's ring is dim, and brightens round as it is held. The words read "Hold to light fire".
  - **Can't:** the key is dim and says why, such as "Pack full 5/5" with the count in red. It shows only when nothing usable is in reach.
  - **Gamepad and touch:** the key shows the pad's own button, or "Tap" / "Hold" with at least 44 px to press.
- **Who does what:**
  - **`Interface/Prompts`** (`GlobalFunctions`, shared) makes every prompt. `Prompts.new({ Action, Object?, Reach, Hold? })` returns a Roblox ProximityPrompt with no look of its own.
  - **`Prompts.Refuse(prompt, { Text, Count? })`** says why this player can't use one that is switched off. Nil takes it back.
  - **`Interface/PromptHandler`** (client) draws them. Roblox still decides what is in reach, which prompt has the key, and when it is used.
- **Adding one:** make it with `Prompts.new` and parent it to a part or an Attachment. Nothing on the client changes.
- **The empty ring** is Roblox's own prompt indicator (`MaxIndicatorDistance`), set 9 studs past the prompt's reach (`Prompts/Config.Beyond`).
- **Inside `PromptHandler`:** `View` is one prompt on screen, `Key` its ring and disc, `Caption` its words, `Face` what the key says, `Touch` its finger area. Sizes, times and distances are in `Config`.
- **The wear:** two white images, tinted (`Config.Key.Worn.Key` and `.Ring`). Until both have loaded, the same shapes are drawn clean. A wide key ("Hold", "Shift") slices them, so its ends stay round.
- **On a mouse** the key is pressed, never clicked, since left click attacks.

### Kills

- **Who gets it** (`Services/Combat/KillService`, server): the last player to hit someone, if the death comes within `Credit` (10 s), whatever finished it.
- **Who is told:** only the killer, by the `Slain` remote. Server code can listen to `KillService.Killed(killer, victim, notice)`; the notice also has the weapon, head shot and distance when that hit was the killing blow.
- **The line** (`Interface/KillHandler`): one small `KILLED <name>` that hangs under the mouse and moves with it, red word and white name (Jae, 2026-12-22).
  - A red block wipes across and leaves the words, over a hairline that runs on past the name. It holds 2.4 s, then fades.
  - Up to three stack. An older one moves a line further from the mouse and dims.
  - It stays on screen at the sides, and goes above the mouse when there is no room below. On touch it sits low in the middle.
- **Which deaths are named:** players and Dummies (`KillService/Config.Named`). A mob only strikes the red cross on the cursor.
- **Testing it:** `slain [name]` shows the line without killing anybody.

#### The bow and throws' sight

`ProjectileAttackComponent/Aiming/Cursor` presents the held weapon's sight from the aim render step. It only reads the real weapon state and never times anything itself.

- **Which sight:** `Cursor/Config.Styles.<Style>` names it: `Draw` shows `Bow`, `Throw` shows `Throw`.
- **Progress** follows the phase's own `phaseStart` / `phaseLength`, so tiers' draw speeds carry over.
- **Release:** `CursorHandler:Kick(sight)` plays it once per shot. After a throw the mouse or the plain shift lock returns, since the weapon is gone.
- **Aiming:** the sight follows the cursor; no weapon forces ShiftLock. Both locks remain opt-in per weapon: `aim_lock` aims from the middle of the screen with ShiftLock's view once a draw or windup starts, and `equip_lock` keeps that view the whole time the weapon is in hand (camera hold `Config.EquipKey`).
- **Drop** (`Aiming/Drop`, weapons with `drop_aim`; the bow): an arrow comes down straight under the dot.
  - **Why:** the camera sits 2 studs beside the archer. Aimed over a target at a far wall, an arrow used to pass it 1 to 2 studs to the side.
  - **How:** it looks along the arrow's fall under the dot, and sends the arrow to line up at the first thing there.
- **Facing:** while aiming, the held arrow is pointed straight down the aim line by its own `Tip` frame (position plus X axis, `Shot.Muzzle`), whatever angle the bow clips hold it at.
  - **Turn:** `Aim.Face` turns the archer by the angle that puts the aim point on the line along the arrow's axis.
  - **Pitch:** the arms (`Aim.ArrowPitch`) add the difference between the line's pitch to the aim point and the arrow's own pitch.
  - A throw has no held arrow, so it lines up its `from` point instead. Mid-reload (no arrow on the string) it falls back to the shoulder.
- **Crouched sight** (Jae, 2026-12-25): the same aim line as standing, with its landing dot. It replaced the straight `Sight` line, which had no dot. `Sight` is still in `AimLineService/Styles`, and any stance can ask for it with `aim_line`.
  - **Straight styles** (`Straight = true`) draw without gravity and trace a straight ray, ending early where it meets a surface. `Length` caps them in studs.
  - Measured while holding a draw: standing, the arc with its marker; pressing C, the straight line (start direction equal to the line's own, end fully faded) with no marker; letting go of C, the arc and marker again.

### Projectiles in flight

`ProjectileService` flies every shot (arrows, thrown weapons, whatever comes next). `Libraries/ProjectileLibrary` says how each one looks and what each surface does.

- **Style** (Jae: hardcore survival, not stylized): a trail is disturbed air, an impact is bits of the very thing that was struck. No neon and no magic.
- **Physics** (`ProjectileService/Path`):
  - **Drag:** air takes `drag` of a shot's speed each second (Bow 0.16, spear and trident 0.14, Dagger 0.3), so long shots fall off and flick downward. It is worked out, not simulated, so the shot, the aim line, the landing and the server all agree.
  - **Skipping:** a fast shot that meets stone or metal nearly flat glances along it (`Config.Skip`, and the surface's own `Skip` angle), up to twice, then falls sooner. A skipped arrow can still hit someone.
    - The server follows the same skips (`RangedService/Ricochet`). Measured: hops of about 14 and 6 studs, then client and server 0.22 studs apart.
  - **How deep it goes in** depends on the surface (`Depth`): shallow in stone and metal, deep in earth and sand.
- **Movement** (`Visual/Motion`): a shot turns about its own balance point. Arrows kick off the string, straighten and spin. Daggers tumble end over end, and always arrive point first.
- **Sticking:** the shaft shakes about the point it went in, and settles in about 0.2 s (`Quiver`). It ends exactly where the server's real drop will be, so the swap doesn't show.
- **Trail** (`Visual/Trail`): a thin clean line with wide, faint air behind it, so a target can read where a shot came from. It thins out where the shot stopped.
- **Impact** (`Visual/Impact`, `Visual/Chips`): chips in the surface's own material and colour that fall and bounce, dust, and a mark where that surface would keep one. A harder hit throws more.
- **Passing sound** (`Visual/Whiz`): Jae's `Environment.Projectiles.ArrowWhiz` takes play when a shot passes near your own head, loudest as it passes.
  - Each play gets a new pitch, kept away from the last one. Arrows are 0.86–1.22, spears and tridents lower, daggers higher.
  - The two takes are not equally loud (about 17 times apart), so `Config.Whiz.Takes` evens them out. A new take goes in the same folder; give it a line there if it is much quieter.
  - A close pass also nudges the camera (`ShakeLibrary` `ShotPass`).
  - Your own shots never whiz at you, nor does one that hits something before it reaches you.
- **Hearing it alone** (`archer`, `Services/Combat/Ranged/ArcherService`): a bow Dummy 60 studs ahead of you that shoots every 3.1 s.
  - **Plain `archer`** sends real arrows past your head without hurting you. The passes take turns: each side, overhead, near (3 studs) and far (11).
  - **`archer hit`** shoots at you, with damage. **`archer 3`** brings three. **`archer off`** clears them (`clearnpcs` too).
  - It follows you, leads your movement, and holds at full draw while something solid is in the way.
  - Passes and modes are data in `ArcherService/Config`. Any NPC can be made an archer with `ArcherService:Post(model, mode)`.
  - **`RangedService:Loose(archer, origin, direction, harmless?)`** is how anything on the server shoots a held weapon; clients see it as a player's shot.
  - Measured: 10 of 10 shots whizzed, both takes, pitch 0.89–1.19.
- **A new projectile:** a module in `ProjectileLibrary/Looks` with the weapon's or model's name (or `look = "<Name>"` in its settings). Anything left out comes from `Default`.
- **A new surface:** a module in `ProjectileLibrary/Surfaces`: the `Materials`, `Variants` or part `Names` it covers, its `Sound`, `Depth`, `Quiver`, `Skip`, `Chips` and `Puffs`. Anything unlisted counts as `Stone`.

### Fire

Arrows and torches are lit at a fire. Fire then spreads: to whoever is hit, to grass and bushes, and from body to body. One status, `IsBurning`, says somebody is on fire.

- **What counts as a fire** (`World/Fire`): any Part or Attachment tagged `Fire`. The placed campfire's flame and the City's 11 `Fiyah` barrels carry it; a lit torch's wick and burning plants get it while they burn.
  - **`FireKind`** on it names a `FireLibrary` look: the client then draws its flame from the pool. Without it, the fire brings its own effects, like the campfire.
  - A campfire that is still being carried, lying as a pickup or shown as a ghost has its fire taken off (`Fire.Strip`).
- **Torches** (`WeaponsLibrary/Torch`, `FireService/Held`): a weapon that comes unlit. The same prompt at a fire lights it ("Light torch").
  - **`flame = { seconds, wick }`** in a weapon's entry is all it takes to be a torch. `wick` is the attachment on its rig that burns. The torch burns 180 s, then can be lit again.
  - **Lit, it is a fire:** it lights arrows and other torches, relights a cold campfire ("Light fire"), sets alight whoever it hits (at most every 3 s each) and any grass it is swung through.
  - **Out** when put away, in water, after 8 s of rain, or under a carrier.
  - **`plain = true`:** it has no Wooden, Stone or Diamond tier (`WeaponModelService.Label`, `Tiers.Has`), and random weapon pickups skip it. It comes from the General Case or `give Torch`.
  - **Stand-ins:** its 8 attack and block clips are the Dagger's, and it has no idle (Jae, for now): with no `TorchIdle` clip the player stands as normal.
  - **Sounds:** swings are the fists' (`Weapons.Melee.Whiff`), played by `Weapons/TorchVisuals`; hits are the Staff's, pitched up. A visuals module with no `Assets` plays its sound and no slash.
- **Lighting an arrow:** three ways, all with a `flammable` weapon (the Bow):
  - **The prompt:** within 8 studs of a fire with an unlit arrow on the string, hold E (0.35 s).
  - **Dipping it:** while drawing or at full draw, hold the tip in the flame for 0.2 s (`Arrow/Ember`). Just standing by a fire doesn't light it.
  - **Shooting through a fire:** the arrow catches on the way past (`ProjectileService/Kindle`).
- **A lit arrow** burns on the string for 20 s, and its flame sinks over the last 5. Loosing it, putting the bow away or water ends it. It breaks grass stealth.
- **On fire** (`Services/Combat/FireService`): the part that was hit burns, not the whole body.
  - **By part** (`World/Fire/Parts`): a player or NPC burns by limb, a mob by the bone nearest the hit.
  - **It spreads once,** after 2 s, to the part beside it: a limb to the torso, the torso up to the head or an arm. Both go out together, so one arrow never burns more than two parts.
  - **Damage:** 1.25 every 0.5 s, and 0.5 more for each other part burning. One arrow left alone comes to 15.5 over 5 s (Config).
  - The same part hit again starts over; a different part burns as well.
  - **Taking hold** (`Config.Grip`): with 4 parts burning it no longer dies down by itself, and takes another part every 1.2 s.
  - **Engulfed** (`FireService/Engulf`, status `IsEngulfed`): with every part burning they fall, blacken, and burn to death in 4 s. Only water saves them.
  - **Putting it out:** each dive or landing roll puts out 2 parts, those with least time left first (`CombatService.Dived` and `Rolled`). Water puts out each part that is in it, and all of them waist deep. Rain shortens it.
  - **Outdoor water** is anything tagged `Water`, plus `Quench` for water that can't be swum in, like the City's (`Fire.Wet`).
  - It breaks grass stealth. A death by fire goes to whoever set it, through grass or another body too (`KillService:Credit`).
  - **No flinch at the burn:** each tick stamps the health it leaves (`SearedTo`, read by `Fire.IsSear`), so mobs and morphs flinch at real hits only, even while burning.
  - `FireService:Ignite(victim, at?, seconds?, by?)` sets anyone alight from any server code. `at` is a part's name or a point.
- **Body to body** (`FireService/Pass`): a burning part pressed against somebody for 0.25 s lights the part of them nearest to it.
  - **A push, grab or tackle** lights them at once. Pushing somebody who burns lights the arm that did it.
  - Someone just put out can't be lit by another body for 4 s, so two people don't relight each other for ever.
- **Grass and bushes** (`FireService/Brush`, `Shots`): a burning arrow lights the first plant it flies through the middle of, and the one it lands in. Plants within 9 studs of the bow are skipped, so shooting out of cover doesn't burn it.
  - **It spreads** once from each plant after 2 s, further downwind, up to 5 plants from the first and 40 alight at once. Grass burns 9 s, a bush 14.
  - **Burnt is burnt:** it shrinks to black stubble or a husk (`FireHandler/Char`), hides nobody, and comes back when the map is loaded again.
  - What burns is anything tagged `WindGrass`, and `WindFoliage` at least 5 studs high and 26 across at most, so flat flowers and hedges don't (`EnvironmentService:Plants`).
  - Standing still in grass while burning lights it. `FireService:Scorch(point, by?)` lights a plant from code.
- **Fires don't last** (`FireService/Hearths`):
  - **Fuel:** a placed campfire burns 240 s (`Fuel` in its `PlaceableLibrary` entry) and sinks over the last 45. Spent, it can't be lit again.
  - **Rain** puts one out in about 12 s under open sky, a storm in 6 (a weather's `Douses`: the share of a campfire it puts out each second).
  - **A carrier's wind** snuffs campfires, torches and grass under it at once (`Carrier.Gust`, the same wash its dust is drawn from).
  - Put out early, it keeps its fuel: a lit torch or a burning arrow through it lights it again. The map's own fires come back by themselves after 30 s of calm.
- **The smoke signal** (`FireHandler/Signals`, `FireLibrary/Signal`): a column of smoke over a lit campfire, so other players can see where the camp is.
  - **How tall:** about 230 studs, against a canopy of 100. It leans with the wind and passes through leaves and roofs.
  - **By day** it is dark, because pale smoke is lost against the clouds. **By night** the fire lights its foot orange, and past 120 studs it glows brighter to show through the haze (`Clear`, `Far`, `Glow`).
  - **How far:** clear at 120 and 400 studs by day. At night it is strong at 120 and faint at 400, because the arena's own night haze is thick.
  - **It follows the fire:** it thins over the last 45 s of fuel. When the fire is out, the last smoke drifts off in about 20 s.
  - **What has one:** a placeable with `Signal` (the campfire). A map's own fire can carry the `FireSignal` attribute, naming a `FireLibrary` look.
  - **Seen from anywhere:** a placeable with a signal is `Persistent`, so streaming never hides it. Everything else placed is `Atomic`.
  - **Cost:** about 48 big particles a fire, the nearest 8 fires at once. Low graphics levels cap particles, so more small ones would starve other effects.
- **Standing in a fire** (`FireService/Contact`): whatever is in the flames for 0.3 s catches, usually the feet first. Players, NPCs and mobs all burn.
  - Beside it is safe. Hit immunity skips the check, so a roll is meant to pass through unburnt.
  - Optional `FireTouch` on the tagged instance sets how far out it burns; 0 never burns anyone.
- **How it looks** (`Effects/Flames`, `Libraries/FireLibrary`): the same flames as Jae's campfire, cut to the part that burns.
  - **The flame is the timer:** it grows as a part catches and sinks as its time runs out. Put out, the part smokes for 2.5 s.
  - **Cost:** 4 emitters a part and one light a body. About 36 particles a second for an arm and 245 for a whole body, against about 410 for the `OnFire` rig.
  - Flames are built once from settings, pooled, and follow the limb or bone. Nothing is copied onto the character. At most 30 parts burn at once on screen, within 260 studs.
  - A new kind of fire is a new module in `FireLibrary`.
- **The arrow's flame** stands on the head and is locked to it, so a moving bow can't leave it behind.
  - **In flight:** a short hot streak, embers, and thin smoke that hangs 0.9 s along the path back to the archer.
  - Stuck in the world it burns 4 s, then smokes; in water it goes out.
  - An arrow's `Tip` past the end of its part is brought back to the end. The bows' arrows were scaled down to 3.8 studs and their `Tip` was left 0.43 past the point.
- **Sounds** (`SoundLibrary/Environment/Fire`): `Ignite`, `Light`, `Burn`, `Hearth` and `Out`, all from Roblox's Pro Sound Effects library. The nearest 3 fires within 60 studs crackle.
- **Trying it** (`fire`): a burning campfire ahead of you. `fire arrow` lights your arrow, `fire torch` lights your torch, `fire grass` burns the plant ahead, `fire me` sets your arm alight, `fire me left leg` or `fire me all` picks the part, `fire off` puts you out, and `archer fire` shoots burning arrows at you.

### Where shots land

`LandingService` (server) follows a shot to where it lands and leaves a real pickup there. Arrows and thrown weapons both use it.

- **A shot's `Drop`** names what it leaves: a `PickupService` `Kind`, its `Item` and `Details`. Optional: `Lifetime`, `LodgeTime` and `Kept`. `RangedService/Spend` picks it when the shot is launched.
- **In the world:** it sticks where it hit, `Settle` 0.5 s later, and is welded to anything that moves. If what it's in is removed, it falls.
  - Shots are followed past `max_range`, for up to `MaxFlight` 8 s.
- **In a body:** it stays there for its `LodgeTime` (10 s without one), or until `DeathDelay` 1.5 s after the victim dies, whichever is first. Then it drops flat beside them.
- **`Kept` drops are never lost:**
  - Stuck more than `MaxHeight` 8 studs up, one falls after its `LodgeTime`.
  - One that lands nowhere, or has no ground below it, falls where it was launched from.
- **No duplicates:** the real one is tagged `LandedShot` with the shot's id. When it reaches a client, that client's own stuck copy is removed (`LandedHandler`, `ProjectileService.Claim`).
- **Through decoration:** shots, the aim ray and the aim line pass through anything with `CanCollide` off (grass, flowers, leaves, water). Bodies under `World.Live` are the exception and are hit on every limb (`ProjectileService/Ray`: a world ray that respects CanCollide, plus `Ray/Bodies` against the living; dodges in `Ray/Dodge`).
- **A forgiving hitbox:** a shot whose settings give a `hit_radius` (the bow: 0.75) also sweeps a sphere of that radius along its path when the thin ray misses every body. A near miss sticks to the surface of the nearest limb it brushes, so the server's limb check still holds. `ProjectileService.Config.Bodies.Radius` (0) is the default; throws can opt in the same way.
  - **Measured:** shots 0.2–0.7 studs past an arm's outer edge, which the thin ray missed, stuck to the arm at its surface. One at 0.9 studs still missed.
- **Hit-immune bodies are passed through** (`StatusService:IsHitImmune`: ragdolled, i-frames, in a scene; getting up is melee-only, so shots land then). The world ray skips them like a dodger (`Ray/Bodies.Immune`), and the body casts leave them out. The server already refused those hits, but the client used to show the arrow stuck.
- **Into water:** a shot that crosses a `Water` part's top face goes in instead of sticking (`Ray/Water` finds the crossing, `Visual/Sink` plays it; `Config.Water`).
  - Each client plays a small entry: an `Entry` ripple at 0.3, `WaterSplash` at `Size` 0.3 and the `Shot` splash (`Splash.Kind`). The 3D `DiveSplash` droplets were removed (Jae, 2026-12-10), and the swim's entry and exit no longer throw them either (`SwimHandler` `DiveSplashEffect = ""`).
  - **Thrown weapons** take the same path: a spear glided about 4 studs (it is slower) and its drop floated at the surface after 2.5 s.
  - **It glides, then floats up** (`Sink.At`): it keeps `Keep` (0.15) of its speed, loses it to `Drag` (2.5) and is pulled up by `Rise` (5), at most 2 studs a second. It then lies flat on the surface, `Float` (0.1) under.
  - **Shared path:** the client's copy and the server's drop follow the same closed-form path (`ProjectileService.Surfacing`). The server lays its drop floating where the shot comes up (`Drops.Float`), and that replaces each client's copy.
  - **Measured:** a bow shot 35° down into the Forest's deep lake glided 14.6 studs, dipped 4 studs and came up after 3.2 s. The server's arrow appeared 3.4 s after the shot, floating 0.1 studs above the surface, within about 0.2 studs of the predicted spot. Before, it sank, faded, and its drop lay on the bed.
  - The aim also stops on the surface (`ProjectileService.Surface`), so pointing at a lake aims at the water, not the bed.

### Pickups

Anything lying in the world that a player can pick up: spent arrows, weapons, and whatever items come later. The arena centre will be filled with it.

- **Who does what:**
  - **`PickupService`** (server) places pickups, checks whoever triggers one, and hands it over once.
  - **`Kinds/<Kind>`** (in `PickupService`) build one kind's items and hand them over. Today: `Weapon` (any rigged weapon, in any tier), `Arrow`, `Placeable` (tents, campfires), `Case` (below) and `Supply` (sticks and rocks, see "Sticks and stones").
  - **`Libraries/PickupLibrary/<Kind>`** (shared, optional) is the kind's rule: who may take it. Without one, anyone can.
  - **`PickupRules`** (shared) reads those rules, so the server and every client use the same answer.
  - **`PickupHandler`** (client) turns off the prompts its player can't use, and passes on the reason when the rule has one. The server still checks every one.
- **The prompt** is Roblox's own ProximityPrompt (Jae, 2026-11-30), drawn our way (see "Interaction prompts").
  - **Saying why not:** a rule's `Refusal(player, offer)` returns `{ Text, Count? }`. Supplies say "Pack full 5/5" and arrows "Quiver full".
  - Its text, reach and hold time are `PickupRules/Config.Prompt`. A kind's rule can override them in its own `Prompt`.
  - Roblox shows one prompt per key, so a pile of items shows one at a time.
  - The kind, item and details are attributes on the prompt itself, so with streaming a client never has a prompt without them.
- **Taking one:** the player must be alive, not a morph, within reach (plus `Slack` 4 for lag), not stunned or held, and allowed by the rule.
  - Only one player can take it, even if two press at once. If handing it over fails or errors, it stays on the ground.
  - `PickupService.Taken` fires with the player and the offer, for sounds, announcements or stats.
- **Weapons:** taking one puts it in the backpack, so it shows on the body like any stowed weapon. You can't take a weapon and tier you already carry, but a different tier is fine (carry both).
- **Filling the arena (no code):** add a Part, tag it `PickupSpot`, and give it attributes:
  - `Kind` and `Item`, such as `Weapon` and `Sword`.
  - `Respawn` (optional): seconds after it's taken until it comes back. Without it, it doesn't.
  - Any other attribute goes to the kind as a detail, such as a weapon's `Tier` (Wooden without one).
  - **Placement:** the item lies on the part's bottom face with its longest side along the part's front. Tilt the part to tilt the item, such as for a rack. The part is hidden in play.
  - Spots fill when the game starts, or when they're added to Workspace. Cloning in a map works, but **moving** one from ServerStorage while the game runs doesn't. Removing a spot removes its item.
  - A wrong tier, or a missing `Kind` or `Item`, warns in the output.
- **From code:** `PickupService` has
  - `Place(kind, item, surface, details?, lifetime?)`: lays one on a surface (a CFrame whose up is the surface's normal).
  - `Drop(kind, item, near, details?, lifetime?)`: lays one on the ground near a point (dropped loot, for example).
  - `Offer(instance, offer)`: puts a prompt on something already in place, as landed arrows and thrown weapons do.
  - `Make(kind, item, details?)`, `Lay(instance, surface)` and `Still(instance)`: the steps inside `Place`, for anything that places an item itself (`LandingService`).
- **To try one:** `pickup <kind> <item> [tier]` in the console drops it in front of you, e.g. `pickup Weapon Sword Stone`.

**Adding a kind** (food, medicine, a backpack...) takes one server module in `PickupService/Kinds`. One kind can cover many items. Spots and the console find it by name:

```lua
local Types = require("../Types")

local Medicine = {}

function Medicine.Items(): { string }
	return { "Bandage" }
end

function Medicine.Make(item: string, details: Types.Details): Types.Made?
	local model = -- a copy of the item's Part or Model, or return nil if there's no such item

	return {
		Instance = model,
		Label = item,
		Give = function(player: Player, character: Model): boolean
			-- hand it over, and return whether they got it
			return true
		end,
	}
end

return Medicine
```

- `Items` is what the console lists. `Make` gets the spot's extra attributes in `details`; returning its own `Details` replaces the ones written on the prompt.
- **If not everyone can take it,** add `Libraries/PickupLibrary/Medicine` with `Allowed(player, offer)`.
  - It runs on both sides, so read only what both can see (attributes, tools).
  - List the character attributes it reads in `Watch`, so prompts update when one changes. They already update when tools change.
- **Cases** (`Kinds/Case`): Jae's General Case and Weapon Case lie in the world and give one random thing when taken.
  - **`Libraries/CaseLibrary/<Case>`** (shared) is one case: `Label`, `Model` (in `Storage.Models.Cases`, place-only, from Jae's `AdditionalAssets.GeneralCase` and `GeneralWeaponCase`) and `Contents`.
  - **A content** is a `Kind` from `PickupService/Kinds` and optionally one `Item`. Without an `Item` it can be any of that kind's items, sharing its `Weight`. `Details` are passed as they are, and `Roll` picks a detail by weight, such as a weapon's `Tier`.
  - **General:** Campfire 3, Torch 3, Basic Tent 2, Reinforced Tent 1 (my weights, not confirmed). Support items have no tiers (Jae). Bandages, water bottles and the like join as entries once they exist as kinds.
  - **Weapon:** any rigged weapon, tier rolled by `WeaponTiers.Tiers` weights (Wooden 70, Stone 25, Diamond 5).
  - **What the player can't take is rolled again:** each roll is checked against the kind's `PickupLibrary` rule (a weapon and tier already carried), and anything refused is dropped from the draw. If nothing is left, the case stays on the ground.
  - **Measured** (400 rolls each): General 196 / 151 / 53; Weapon tiers near 70/25/5, never the Wooden Bow the player already carried.
  - **A fixed case** gives one set thing instead of rolling: details `HoldsKind` and `HoldsItem` (`Config.Case.Holds`), plus that thing's own details such as `Tier`. Missing details are rolled the way the case's matching content would roll them, and the usual rule still applies (a weapon and tier already carried leaves the case on the ground). `spawn <weapon>` uses it; a `PickupSpot` can too (`Kind = Case`, `Item = Weapon`, `HoldsKind = Weapon`, `HoldsItem = Sword`).
  - **To try one:** `spawn general` or `spawn weapon` (Jae's preference over `pickup Case ...`), or a `PickupSpot` with `Kind = Case`, `Item = General`.
- **`spawn` drops things on the ground too** (Konsole, `spawnNpcServer`):
  - `spawn <case>` drops a case: `spawn general`, `spawn weapon`, `spawn weapon case`.
  - `spawn <weapon> [tier] [count]` drops a **Weapon Case holding that weapon** (Jae): `spawn sword stone 2`, `spawn bow diamond`. Without a tier, the tier is rolled by the Weapon Case's weights. The case setting is `KonsoleService.Settings.WeaponCase`.
  - Anything else is an NPC, as before: `spawn`, `spawn dummy`, `spawn dummy sword 3` (an NPC holding a weapon).
  - Names match by prefix across cases, weapons and NPCs; `spawn s` answers "could be Scythe, Spear, Staff, Sword". A trailing `case` forces a case.
  - `pickup <kind> <item>` still drops any pickup kind (placeables, arrows).
- **Not built yet:** an inventory for items that aren't weapons, dropping or swapping weapons, and refilling every spot for a new match.

### Sticks and stones

What lies about an arena to be collected. Players pick it up, hold it, and (the rock) throw it. Crafting will spend it later.

- **Carried as a stack:** one Tool for each kind, named `Rock x3`. Its count is the `Count` attribute, and `WeaponId` says what it is whatever the Tool is called.
  - **5 of each** at most (`SupplyLibrary/<Name>.Carry`). A player with no room sees "Pack full 5/5" instead of a key to press.
- **Held with no pose** (Jae): it hangs in the hand. `Animate` skips Roblox's straight tool arm for any Tool with a `WeaponId`.
  - **Swings and blocks** are still the fists' (`fists = true`).
- **Thrown one at a time:** the hand is empty for 0.45 s, then holds the next one (`SupplyService/Held`). The one thrown lies where it stops, to be picked up again.
- **Where they lie** (`SupplyService/Scatter`), from the arena's own `Supplies` (`EnvironmentLibrary/Arenas/Forest`):
  - **By what they come from:** rocks within 7 studs of the big stones, sticks within 12 of the trunks. A few lie anywhere.
  - **On the map's ground only,** never on a steep slope or under water.
  - **Only round the players:** the arena is a grid of 64-stud squares, laid out within 170 studs of someone and taken up past 230.
  - **Remembered:** one picked up doesn't come back that match.
- **Who does what:**
  - **`Libraries/SupplyLibrary/<Name>`** says how many one player carries, and an optional `Label`.
  - **`SupplyRules`** (shared) answers `Count`, `Room` and `Tool` for a player, the same on the server and every client.
  - **`SupplyService`** (server) is the only one to change a stack: `Give`, `Spend` and `Throw`. `Spend(player, name, amount)` takes all of it or nothing, which is what a recipe needs.
- **Assets** (place only):
  - **On the ground:** `Storage.Models.Supplies/<Name>`, any number of looks. Rocks are the Forest's three stones scaled down to under a stud. Sticks wear `StylizedWoodTwig`, the trunks' material at a twig's scale.
  - **In the hand:** `Storage.Rigs.RockRig` and `StickRig`.
- **Trying it:** `give Rock`, or `pickup Supply Stick`.

**Adding one:**

1. A `SupplyLibrary` module of its name.
2. A `WeaponsLibrary` entry of the same name with `plain = true`, `fists = true` and its `Rig`. Add `throw = {}` to make it throwable.
3. Its looks in `Storage.Models.Supplies/<Name>`.
4. A line in the `Supplies` of each arena it lies in.

### Sheathes and worn gear

- **Weapons a player carries but isn't holding** show on their body (`SheatheService`, server):
  - Drawing one takes it off the body, and putting it away hangs it back. Nothing else is rebuilt.
  - Each shows in its own tier's mesh. Nocked arrows and effects are left off.
  - Every weapon shows, flat against its limb. Overlapping clothing, the quiver or other weapons is fine.
  - Two of the same weapon show once: the one held last.
  - Morphs show none. A dead body keeps what it wore.
- **Sheathes** are Models in `Storage.Models.Sheathes`, named after their weapon. A new one is a new model, no code; a weapon without one isn't shown while stowed:
  - `Centre` stands exactly where the limb goes (`Limb` attribute, the torso without one).
  - `Weapon` is the weapon's rig mesh, placed where it's worn. Tiers line up with it as they do in the hand, so any tier's model can stand in for it. Move it to move the weapon.
  - An optional `Pivot` attachment on `Weapon` is the point it sways around (the hilt, on the leg weapons).
  - `Sway` attribute: how it moves (below). Without one it stays still.
  - `Slot` attribute (optional, unused so far): weapons naming the same one take turns, and the one held last shows.
- **Current places**, from Jae's `BACKSHEATHEEXAMPLE`, `BOWBACKSHEATHEEXAMPLE` and `LEGSHEATHEEXAMPLE`:
  - **Back:** Spear and Scythe at the example's pose. Staff and Trident are the same pose, 0.8 studs up the shaft, so their ends clear the ground.
  - **Bow:** the example's angle, moved up so its visible end matches. The example is the old 5.19-stud mesh; the real bow is 4.48.
  - **Left leg:** Dagger at the example's pose. Sword keeps the same hilt position but hangs flatter (60° from upright, not 47°), because at the dagger's angle its tip goes below the floor.
- **`WeaponModelService`** (shared) makes the copy of a weapon's mesh, in its own tier. Pickups and thrown weapons use it too, and `WeaponModelService/Tiers` picks which tier a weapon ends up as.
- **`GearService`** (shared) hangs quivers and sheathes alike:
  - `Hang` joins a part to a limb, or to another hung part: a fixed `Weld`, or with a `Sway`, a tagged `Motor6D` lined up with the limb.
  - `Carried.Follow` calls back whenever the tools any player has change; `Carried.Track` follows one player.
- **The shuffle** (`GearHandler`, client) moves only the player's own gear, on their own client. It writes `Motor6D.Transform`, which never replicates, so to other players the gear stays still.
  - **Steps:** each footfall (`FootstepHandler.Planted`) kicks every piece down and rocks it, alternating with the foot. It's stronger the faster you move (`Slow` 10 to `Fast` 22).
  - **Starts, stops, jumps and landings:** gear lags behind changes in velocity.
  - **Arrows** also rattle inside the bag.
  - **At rest:** a settled piece goes back to exactly where it was and isn't touched until something kicks it.
  - **Tuning:** `GearHandler/Config` has a profile per kind (`Quiver`, `Arrow`, `Back`, `Leg`); gear names one in `Sway`. For a stronger or weaker shuffle, change `Bounce`, `Rock` and `Scatter`. `MaxMove` and `MaxTurn` are the limits.

### Backpacks

- **Every tribute in an arena wears one** (`Player/BackpackService`, server):
  - **Wear** (`Wear`): on `TributeService.Entered`, once the body's limbs are in, a copy of the bag is hung on the torso through `GearService.Hang` (a `GearJoint` weld) in a `Backpack` model in the character. `Left` takes it off.
  - **The model** (place-only, Jae's): `ReplicatedStorage.Storage.Models.Backpacks.Backpack`, built from his `Workspace.Backpack` and `R6RigExample`. `Centre` is where the torso goes (a copy of the rig's torso) and `Bag` sits where it's worn; `Limb` = `Torso`. Jae scaled the bag so the quiver sits under it, and thinned and moved the quiver (`Storage.Models.Quivers.Quiver`, from his `QUIVEREXAMPLE`: bag 0.969 → 0.687 deep, 0.14 closer to the back, all of it 0.03 sideways) so it sits behind the bag, just clipping it. A new backpack is a new model in that folder, no code (`Config.Default` picks the one worn).
  - **Measured:** worn at exactly the rig's offset (torso space −0.018, 0.161, 1.010), over the quiver and bow.
- **On death it drops** (`Drop`, on `TributeService.Died`): the weld comes off, the bag becomes a loose collidable part in a `DroppedBackpack` model under `World.Visuals`, owned by the server, and is tossed back (`Toss` 6) and up (`Lift` 4) off the body with a little tumble (`Spin` 3).
  - **Collision group `Dropped`** (`CollisionService`): it rests on the ground but passes through players and mobs. The first try had no group and the ragdolling body flung it 65 studs into the lake.
  - **For the looting to come:** tagged `DroppedBackpack`, with `BackpackOwner` (UserId), `BackpackArena` and `BackpackDroppedAt` (server time) attributes.
  - **Measured** (Forest grass): it landed 4.3 studs from where the tribute died and was at rest within 1.2 s.
- **Not built yet — looting** (Jae's plan): a prompt on the dropped bag opens a list of what's in it, with a "loot all" button and taking single items. It will likely be a `PickupService` kind on the `DroppedBackpack` tag. The bag holds nothing yet. Dropped bags don't expire yet.

### Picking up: the swipe

A player taking a pickup swipes it with their right hand, the arm turned toward it (Jae, 2026-12-17).

- **Clip:**
  - **Source:** `Swipe` (`Storage.Animations.Player.Interaction.Swipe`, place-only) is asset **123103825978504** (`Player_HandSwipe`, group 724361513), uploaded from `Workspace.swipeanim.AnimSaves.HandSwipe` (1 s, right arm only).
  - **One-shot:** the export was looped; it was uploaded as a one-shot and played with `Loop` off.
  - **Priority `Action3`:** above the weapon idles (`Action`, the bow's `Action2`), block idle, sprint, land and slide; below attacks, rolls, recovery and pair scenes (`Action4`). At `Action` it was averaged with a weapon idle on the right arm (Jae: wrong while idle with a weapon). Over the bow idle it missed the item by up to 38° and held 1.6 studs off its pose; at `Action3` it was within 3–8° and 0.01 studs.
- **Who plays what** (`Character/SwipeHandler`):
  - **This player:** on `ProximityPromptService.PromptTriggered` for a pickup's prompt, the clip plays at once on their own body. It reaches everyone through their Animator.
  - **Everyone else:** when the server gives the item, `PickupService.Swiped` sends (character, where it lay) to the other clients. `Offers.Taken` now carries that point too.
- **The aim** (`Reach`; Jae: the limb oriented toward the object, the clip still intact): around the reach, after the clip poses the arm (`PreSimulation`), the clip's own `Right Shoulder` motion is turned by the rotation that takes its reach onto the item. It is let go as the hand pulls in, so the rest plays exactly as authored.
  - **The clip's shape:** the hand reaches forward and 22° down at 0.17 s (`Aim`, against the torso), pulls in to the chest by the left shoulder by 0.25 s, holds there to 0.5 s, and returns to rest by 0.9 s.
  - **Timing:** the turn comes in by `Full` (0.12 s), holds through the reach to `Hold` (0.17 s) and is let go by `Gone` (0.27 s), as the hand reaches the chest.
  - **Reaching across:** the right arm turns at most `Across` (45°) left of forward. Further left it would pass through the torso, so items there (or behind-left) are reached at 45°.
  - **Earlier versions, replaced:**
    - **Pulling the arm at the item** (85% from 0.28 to 0.5 s) flattened the pull-in (Jae: it didn't look like the whole clip played).
    - **Turning the whole clip** (held to 0.6 s) turned the pull-in too (Jae: still cut short at some angles). For items to the left, the chest hold ended behind the back or up to 0.47 studs inside the torso. For items to the right, the hand held out at the side and never came in.
  - **Why not IKControl:** rooted at the arm it pulled the arm off the body, and `LookAt` from the torso lifted it 1.5 studs.
- **Measured in play** (items 3–4 studs out, below the shoulder):
  - **Reach:** within 3.5° of the item in front, on the ground, 45° left, 70° right and 130° behind-right. At 80° left and 130° behind-left it stops at the 45° cap (28° and 69° off).
  - **Pull-in:** the chest hold lands at the authored pose (−0.99, 0.95, −0.90 against the torso) at every angle.
  - **Torso:** no part of the arm enters it at any angle. The full 1 s clip plays every time.
  - **Console:** no new errors.

### Placement

Tents, campfires and anything else a player carries and puts down in the world. They come from pickups (the arena centre, later) as Tools.

- **Who does what:**
  - **`Libraries/PlaceableLibrary/<Name>`** (shared) is one placeable: its hotbar `Label` and any of the tuning below. Today: `Campfire`, `BasicTent`, `ReinforcedTent`.
    - **`Sink`** sets it that many studs into the ground (the campfire 0.34, so nothing shows under its stones). **`Fuel`** is how many seconds its fire burns. **`Signal`** names the smoke its fire sends up (see Fire).
  - **`Storage.Models.Placeables.<Name>`** (place-only) is the model it puts down, copied from Jae's `Workspace.AdditionalAssets` models. A different model name goes in the entry's `Model`.
  - **`PlacementRules`** (shared, `GlobalFunctions/World`) decides where one fits, the same way on the server and the placing client.
  - **`PlacementHandler`** (client, `Interface`) shows the ghost and asks to put it down.
  - **`PlacementService`** (server, `World`) builds the Tools, checks every request again and puts the model down.
  - **`PickupService/Kinds/Placeable`** hands them out: `pickup Placeable Campfire` in the console drops one in front of you.
- **Holding one:** a Tool with no handle, marked `Item = "Placeable"` and `Placeable = <Name>`.
  - **`Item`** (`GearService.Config.Item`) marks any Tool that isn't a weapon. Weapon rigs, `ResolveEquippedWeapon` and the weapon listener skip it, so the player stays unarmed.
  - **`IsPlacing`** is set on the character while one is held. It's in `StatusLibrary.CombatLock`, so no attack, push, tackle, shot or block starts.
- **The ghost:** a copy of the model in Neon at 0.85 transparency, under `World.Visuals`, from Jae's `PlacementVersionExample`.
  - **Mint** (`BrickColor` Mint) where it fits, **Salmon** where it doesn't. The colour is for where it's headed, not where it is mid-chase.
  - **Aim:** it stands on the surface under the mouse, upright to that surface. Its four footprint corners are then found on the ground, and it tilts to the plane through them (`Settle`).
  - **Facing:** it turns with the camera. `Facing` 0 keeps the pivot facing away from the player, which puts both tents' doors toward the player (their doors are behind their pivots).
  - **Turning (Jae):** tapping `R` turns it a 45° step (`Step`); holding it past `Hold` 0.2 s spins it at `Spin` 90°/s until released.
  - **Follow:** it springs after the mouse (`Stiffness` 140, `Damping` 20) and tips back only when it's yanked, braked or swung round: the lean comes from acceleration (`PerAccel`), up to `MaxAngle` 5°. Dragged at a steady speed it stands upright.
  - **Why acceleration:** the first version leaned with speed (up to 16°), so it stayed tilted while moved around constantly, which Jae said looked cheap.
  - **Measured** (the real `Follow` on scripted paths): steady drags upright within 0.5 s with 1–2° at the start and stop, a 12-stud flick 2.8°, constant wiggling about 2°.
- **Where it fits** (`PlacementRules/Fit`; tune per placeable or in `Config.Defaults`):
  - **`Slope`:** the surface is steeper than `MaxSlope` (35°).
  - **`Reach`:** the footprint's nearest side is more than `Range` (10) studs from the body. The server allows `Slack` 4 more.
  - **`Floating`:** no ground within `Snug` 1 stud under the footprint.
  - **`Water`:** the footprint's centre or a corner is in a `Water` volume.
  - **`Blocked`:** its bounding box overlaps anything with `CanCollide` on. The bottom `Clearance` (0.4) is left out for bumps in the ground, and `Inset` (0.2) is trimmed off each side. Players' limbs don't collide, so a campfire fits under someone's feet but a tent over them doesn't.
- **Putting it down:** click. The client sends the ghost's target pivot; the server checks the player is alive, not stunned or held, still holding that Tool, and the pose passes every check again. Then the model is cloned, anchored and put in `World.Placed` with `Placeable`, `PlacedBy` (UserId) and `PlacedAt` (server time), and the Tool is used up. `PlacementService.Placed` fires with the player, the name and the model.
- **Landing** (`PlacementHandler/Landing`, every client): the model appears `Height` 1.5 studs above its spot, drops straight down, speeding up, over `Fall` 0.14 s, then shakes for `Shake` 0.3 s (up to `Shift` 0.06 studs and `Tilt` 1.5°, fading out).
  - **The server only ever has it at rest,** so collision and the placement checks never see it mid-drop. Clients move their own copy and turn its collision off until it lands.
  - **Timed from `PlacedAt`,** so every client plays it together, and one that streams in after it's done doesn't play it.
  - **Measured:** both the first placement (which also creates `World.Placed`) and later ones play; the shake peaks at 1.5° and it's at rest with collision back about 0.45 s after it was placed.
- **From code:** `PlacementService:Put(name, pivot, owner?)` puts one down unchecked; `PlacementService:Tool(name)` builds the Tool.
- **Tent collision:** mesh collision is a solid box per part (and precise decomposition still fills hollow shapes), so you couldn't walk in.
  - **Fix:** each tent model has a `Colliders` folder of invisible parts fitted to the canvas, and the canvas meshes and cords don't collide. The Basic Tent has two roof slabs and a back gable, and keeps its `Rubber` floor. The Reinforced Tent has walls, a front with a 4.4-stud door gap (5.6 high) and a peaked roof.
  - **Checked:** inside and doorways clear, back and sides blocked; a character walked in and stood inside a placed tent.
  - **Invisible parts stay invisible in the ghost.** Colliders are authored in Studio (place-only), so adjust them there if a model changes.
- **Adding one:** put its model in `Storage.Models.Placeables`, then add a module to `Libraries/PlaceableLibrary` with the same name:

```lua
local Types = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/PlacementRules/Types")

return {
	Label = "Lean-to",
	MaxSlope = 20,
} :: Types.Entry
```

- **Not built yet:** placing VFX and sounds (Jae will add them, likely on touchdown in `Landing`), bandages, water bottles and other support items, picking a placed thing back up, clearing `World.Placed` between matches, and what tents do once down. A placed campfire burns, and lights arrows (see "Fire").

---

## Environment

`EnvironmentService` (server) owns the arena in force and the clock; `EnvironmentHandler` (client, `System/`)
lights the world, plays its ambience and runs its VFX from them and from the zone the player is in. The config is in `Libraries/EnvironmentLibrary`.

- **Clock** (`GlobalFunctions/World/DayClock`): the server writes two Workspace attributes (`ClockEpoch`,
  `DayLength`) and every client works the hour out from `GetServerTimeNow`. Nothing ticks over the network.
  The client writes `Lighting.ClockTime` every frame.
- **Times of day** (`EnvironmentLibrary/Times`): hour bands (`Day` 6–19, `Night` 19–6). The server writes
  the band to the `TimeOfDay` attribute when it changes and fires `EnvironmentService.TimeChanged`.
- **Arenas** (`EnvironmentLibrary/Arenas/<Name>`): the lighting set, day length and start hour.
  `SetArena(name)` switches to an arena and restarts its clock. `Config.StartingArena` is the one a server opens in.
  - **`Habitat`:** where wildlife and mobs may be let go. `Zones` names a folder in the map, and its parts are the
    zones (blocks and wedges, read flat from above). `Margin` is how far a spot must keep inside them.
    - **The Forest:** `ForestClockDisasterZones`, the twelve clock sectors, with a margin of 60. None of them touches
      the centre, so the start area stays empty: nothing within about 520 studs of the platforms' centre
      (-1032, -5442).
    - **Before the map is fully built** (the `Map` attribute), nothing counts as inside. An arena without a
      `Habitat` lets things go anywhere.
    - **Checking a spot:** `EnvironmentService:InHabitat(point)`.
    - **Butterflies:** they're only let go inside it, never sit on someone who walks out of it, and never swarm
      anyone outside it. A swarm whose player runs out of it scatters.
    - **Start area off-limits** (`Keep`, 20 studs; `EnvironmentService:InStartArea(point)`): the start area is measured
      once per map build, from the zones' centre out to their inner edge in 72 directions. No mob enters it or the
      `Keep` band round it:
      - a mob that finds itself there turns back home (`InStartArea` at the top of the `Hunter` and `Prey` trees);
      - a target standing there is dropped, provoker included (`AcquireTarget`, through `MobService/World/Bounds`);
      - a lost target is never searched for there.
  - **`Mobs`:** mobs `MobSpawnService` keeps round the players inside the habitat (see "Mobs"), by time of day, then name.
    - **The Forest by day:** rabbits, frogs (by water first), snakes, and a few wolves (2 packs at most, one every 45 s).
    - **The Forest by night:** rabbits, snakes and wolves (4 packs at most).
    - **Snakes:** 2 near each player and 10 in the arena, each alone, all let go lying in grass (`WindGrass`, within 2 studs).
      Home stays where they're let go, so they keep to the grass.
    - **`Cover`** (rabbits): 80% of groups are let go within 3 studs of grass or foliage (`WindGrass` 3, `WindFoliage` 1).
      Their home is 26–40 studs away, somewhere with no cover within 8 studs. That's past their `wander_radius`, so
      they hop out into the open at once, unless they spawned asleep.
    - **`Cover` with water** (frogs: `Water` 4, `WindGrass` 1, `WindFoliage` 1): lakes are found from the `Water` parts
      themselves, by how far their edge is (a big lake's centre can be far off). A frog spot is 1–`Spread` studs out from
      the shore, on the side facing the player. With no lake in reach they go to grass or bushes. Without `Out`, home
      stays where they're let go. The Forest's central lake is in the start area, so it's never used.
    - **Spread across the zones** (`EnvironmentService:ZoneOf(point)` names the clock zone): each try samples 8 spots and
      takes the one in the zone with the fewest groups of that mob, then the zone it used longest ago. Spots still come
      from near the players, so this spreads groups between the zones round each player.
    - **Kept apart** (`Apart`; `MobSpawnService/Spacing`): a group is let go at least this many studs from every living
      mob of another kind and from their homes. Between two kinds the larger `Apart` counts. Without `Apart` it's 0.
      - The Forest uses 100, and 130 for wolves. Groups of the same kind are only spread by zone.
      - With nowhere far enough, it waits `RetryDelay` and tries again (`ai zones`: "too close to other mobs").
      - A rabbit's home in the open keeps the same distance. Mobs can still wander or chase closer afterwards.
- **Presets** (place-only): `ReplicatedStorage.Storage.Lighting.<Set>.<Time>`. Each is a folder of three:
  - `Lighting`: value objects named after Lighting's properties.
  - `InLighting`: effects matched by name to Lighting's children. Missing ones are cloned in.
  - `InCamera`: effects for the camera.
  
  They crossfade over `EnvironmentHandler/Config.Fade`. `ClockTime` is never taken from a preset.
- **Console:** `time` prints the current hour. `time night`, `time day` or `time <hour>` moves the clock,
  and it keeps running from there.
- **Layers:** an arena and a zone carry the same three fields. Each can be one value for every time of
  day, or a table keyed by time (`{ Night = ... }`).
  - `Lighting`: a set under `Storage.Lighting`.
  - `Sounds`: a looped ambience, as a `SoundLibrary` path. It fades over `Config.SoundFade`. The Forest's
    is `Environment.Arenas.Forest`, its OST and ambience in one 178 s track.
  - `Visuals`: ambient VFX models under `Storage.Particles.EnvironmentVFX`. Each one follows the camera,
    is switched on through ForgeVFX, and is switched off with `Config.VisualLinger` left for its particles to die.
- **Zones** (`EnvironmentLibrary/Zones/<Name>`): anchored, invisible parts tagged `EnvironmentZone`, each with
  a `Zone` attribute naming its module. Keep them in `Workspace.World.Zones`, a Model with Persistent
  streaming, so every client always has them.
  - Each client checks which zone its character is in every `Config.ZonePoll`. Where zones overlap, the
    higher `Priority` wins, then the smaller part. `EnvironmentHandler.ZoneChanged` fires on each change.
  - **Lighting stacks:** the zone's preset goes over the arena's, so it only needs the values and effects it
    changes. The arena's presets must be complete, so leaving a zone restores everything.
  - **Sounds and visuals are replaced:** a zone that states one of them takes it over, and `{}` means none.
    A zone that leaves one out keeps the arena's.
- **Weather** (`EnvironmentLibrary/Weathers/<Name>`): a layer between the arena and the zone.
  - **A weather** has `Lighting` (a set under `Storage.Lighting` with one preset per time of day, stacked
    over the arena's), `Sounds` (played on its own channel beside the arena's track), `Duck` (share of the
    arena's ambience kept under that sound), `Visuals`
    (camera-following models, added to the arena's or zone's), `Effects` (client effects by name, each with
    settings), `Body` (a body effect for anyone under open sky), `Sky` (clouds and wind it changes, below),
    `Strikes` (lightning, below), `Douses` (how fast it puts out fires), `Times` and `Duration` (`{ min, max }` seconds).
  - **An arena's `Weather`** block: `Pool` (weights by weather), `Interval` (seconds between rolls),
    `Chance` (share of rolls that bring weather) and an optional `Start`. A roll never repeats the last
    weather while there's another to pick.
  - **Server** (`EnvironmentService/Weather`): `SetWeather(name, seconds?)`, `ClearWeather()`, `Weather()`
    and the `WeatherChanged` signal. It writes `Weather`, `WeatherStart` and `WeatherEnd` (server times) to
    Workspace, so a late joiner fades in at the right point. Endings and rolls run on the service's own loop
    (`WeatherPoll`), never on a caller's thread, so a caller that goes away can't strand a weather.
  - **Exposure** (`EnvironmentService/Exposure`): every `ExposurePoll`, each living character in
    `World.Live` with nothing over its head (one ray up `ShelterReach` through the map) gets the
    `Weathered` status (`StatusService`, valued with the weather's `Body`). It outlasts the last open-sky
    check by `Linger`.
  - **Strikes** (`EnvironmentService/Strikes`): while the weather has `Strikes` (`Every` `{ min, max }`
    seconds, `Radius`, `Near`), the server picks a living character, aims between `Near` and `Radius`
    studs from them, finds the ground with one ray down (`StrikeHeight`), and fires `Struck(position,
    normal, water)` to every client, so everyone sees the same bolt. A second ray against `WaterTag` parts
    (which don't collide) catches strikes on water. `EnvironmentService:Strike(around?)` throws one now.
  - **Weather sounds:** a weather's `Sounds` loop on the `Weather` channel, from the `Weather` SoundLibrary
    group (`Weather.Rain.Light` for Rain and Acid Rain, `Weather.Rain.Heavy` for the storm). While one
    plays, the `Environment` SoundGroup (the arena's and zones' ambience) is tuned down to the weather's
    `Duck` (Rain and Acid Rain 0.45, storm 0.3; `EnvironmentHandler.Config.Duck` 0.5 when unnamed) over
    `SoundFade`, and back to 1 when it ends.
  - **Client** (`Controllers/System/WeatherHandler`): starts and stops the weather's effects, fading them
    over `Ramp`. `Bodies` puts the body effect's emitters on each limb of anyone with `Weathered`, within
    `Bodies.Range` of the camera.
  - **`Rain`** (reusable for any rain): kits are models under `Storage.Particles.WeatherVFX.<Kit>`. Each kit
    has a `Drops` folder of falling emitters, a `Splash` folder of impact emitters, and a `Fall` attribute
    (the direction drops fall, so the authored lean is kept).
    - Drops land within `Radius` of a point between the camera and the character, so a pulled-back camera
      is rained on too. The circle grows by up to `Reach`, and the rate grows with its area.
    - **One ray per drop finds where it lands.** The landing point is picked first, and the ray starts
      `Ceiling` studs back up the leaning fall line from it. The first thing in that column is hit: a roof, a
      canopy that collides, or the ground (`Solid` skips parts with collision off). Parts tagged `Water` are
      hit even though they don't collide.
    - The drop is emitted that kit emitter's own travel (speed × lifetime) back up its fall line, so it ends
      on the surface with every authored setting intact. Drop copies are held at their emitter's shortest
      lifetime and lowest speed, so the travel is exact. The splash is emitted there when it lands, turned to
      the surface's normal.
    - A kit's authored rates set the mix: drop kinds are picked by their `Rate`, and each splash emitter
      fires per drop at its rate over the drops' total.
    - **One Emit per emitter per frame:** every `Emit` in a frame comes out where its emitter ends up, so
      each kit emitter gets its own pool of attachments (`Slots`), one copy of that emitter on each, sized
      to its share of `Slots` drops a frame plus one. A drop whose pool is full waits a frame; so does a
      splash with any piece's pool full.
    - **Cost:** live emitters cost more than the particles on them. One shared slot carrying every kit
      emitter made 24 × 15 = 360 emitters for the storm; per-emitter pools make 53 (Rain 44, Acid Rain
      59).
    - Drops past `Near` that fall behind the camera (`GlobalFunctions.View`) cost no ray. The rate is
      scaled by `GlobalFunctions.Detail`.
  - **`Lightning`** (draws the server's strikes): the kit folder `Storage.Particles.WeatherVFX.Lightning`
    holds `LightningStrikeGround` (stood on the struck surface), `LightningStrikeWater` (used instead on
    `Water`) and `Charge` (5 emitters, at the bolt's top). Each is played through ForgeVFX, which also plays
    its sounds (the thunderclap, and the water splash), and its own lights flash for `LightTime`. `Copies`
    of each are taken in turn.
    - The bolt is `GlobalFunctions.LightningBolt` (ported from UFG): a cubic path from the sky to the
      strike, drawn with pooled Neon cylinders (`OpenCache` / `CloseCache` per storm), plus `Branches`
      forks that light as the stroke passes them. It comes down in `Strike`, throbs for `Hold`, then fades
      over `Dissipate`. Segments scale with `Detail`.
    - Each strike also flashes the screen (a `ColorCorrectionEffect` on the camera following the rig's
      double-flash curve, weaker with distance to `FlashRange`), shakes the camera within `ShakeRange`
      (ShakeLibrary `Lightning`).
  - **`Surf`** (`WeatherHandler/Surf/`, Jae: rough up the lake in storms): wind-driven chop over open water and spray where it meets rocks, banks and posts. It fades in and out with the weather like the others, and everything scales with `level × WindPower × Detail`.
    - **Shore** sorts the water round the player into `Cell` (3-stud) cells, `Budget` a frame out to `Range` (70): open water, or something breaking the surface (any collidable part within `Band` of the surface, by `GetPartsInPart`; bounds queries fail on the Forest's mesh ground). An open cell touching a breaking one is a waterline. It faces away from the breaking cells within `Smooth` (2) cells, nearer ones counting more, so a diagonal shore faces smoothly instead of stepping between the grid's directions (with only the 4 neighbours, stretches broke up at 6 studs and sat skewed to the rock).
    - **Stretches** (`Shore.Segments`, re-read every `Refresh`): touching waterline cells facing within `Turn` (35°) of each other join into one straight stretch, `MinLength` (6) to `MaxLength` (30) studs, with its own facing and along-shore direction.
    - **Spray** (`Surf/Splash`): Jae's `ShoreSplash` (`Storage.Particles.EnvironmentVFX`): an invisible box (authored 49.6 × 4.7 × 9.2) whose emitters fill it and fire upward. Each splash stretches a pooled copy along a stretch (`Size.X` = its length, depth × `Depth`), stands it on the water `Offset` out from the waterline, emits each emitter's `EmitCount` × its share of the authored length × `Amount`, and lays `Exit` ripples along it every `RippleEvery` studs. It is silent: the copies' Sound is removed (Jae). Its particles are locked to the box, so a copy is reused only once its longest-lived particle is gone (`Pool` 10). Stretches facing into the wind are picked by `max(0, -normal · wind) ^ Facing × length`, at `Rate` splashes a second per stud. Measured: the rock behind a 30-stud box sat 2.4–4.2 studs back along its whole length.
    - **Slosh** (`Surf/Slosh`, Jae: "like water in a bowl that's being moved from left to right"): each `Water` part tilts back and forth about the middle of its surface, across the wind, `Angle` (0.15°) × `level × WindPower` at each end of a `Period` (7 s) swing, timed off server time so every client rocks in step. The axis follows the wind at `Follow`, so gusts don't jerk it; the rest pose comes back when the weather ends. Everything reading the surface (`Water.At`: swimming, ripples) follows the tilt on that client; the server's lakes stay level. Measured: the big lake swung −0.13° to +0.15°, and a swimmer about 400 studs from its middle rose and fell about a stud with it.
    - **Chop:** `Rate` (14 a second) directional `Wade` crests laid on open water within `Radius` (55), facing the wind ±`Spread` and carried downwind at `Drift` × its speed.
    - **Measured** in the Forest storm (wind 12.8, power 1), treading 20 studs off the rocks: about 15 crests a second and about 1 shore splash every 1–2 s; at most 68 ripple sheets up at once (`Ripples` `MaxVisible` raised from 48 to 80).
    - **Weathers:** only `Thunderstorm` lists it (`Surf = {}`); a lighter one for `Rain` is a line in its `Effects`.
  - **Swell** (`WeatherHandler/Swell`, client): raises stylized water into storm waves with the weather's fade,
    through `StylizedWater.SetStorm(level × Strength)`. `Rain` lists `Swell = { Strength = 0.45 }` and
    `Thunderstorm` `Swell = { Strength = 1 }`; `AcidRain` has none, and opts in with the same line.
    - **What a storm does** is each water preset's `Storm*` keys. The Forest lake (`LargeLake`) gets 1.5× the
      noise swell, 1.7× the rolling swell, more chop, sharper crests and 1.7× the pace.
    - **The sea eases** toward the weather at `StormBuild` (0.15 a second) and calms at `StormSettle` (0.05), so
      switching from rain to a storm only dips it to 0.25 before it builds. Measured: rain reached 0.45 in
      about 4 s, a storm reached 1 in about 6 s, and clearing calmed it over about 20 s.
    - **Clearance:** calm crests peak at 1.8 studs; storm crests at about 2.4 in most spells and 3.4 at the
      rarest, where the Forest's low banks start. Over 300 sampled moments, about 10 of 3,178 low-bank points
      (3-stud spacing) were wet at once in a full storm, against 8 when calm; the centre rocks stay dry.
  - **The weathers** (each kit's rate matches its authored rig's density over 45 studs):

    | Weather | Lighting set | Kit | Rate | Body | Also |
    |---|---|---|---|---|---|
    | `Rain` | `Rain` | `Rain` | 1180/s | `Wet` | `Swell` at 0.45, rougher waves |
    | `Thunderstorm` | `Thunderstorm` | `Thunderstorm` | 1300/s | `Wet` | `ThunderstormGusts`, the sideways wind streaks; `Lightning`, a strike every 5–12 s within 30–160 studs of someone; `Surf`, chop and spray on the lakes; `Swell`, full storm waves |
    | `AcidRain` | `Acid Rain` | `AcidRain` | 900/s | `AcidRain` | |

    The Forest rolls every 240 s at 25%, weighted Rain 2, Thunderstorm 1, AcidRain 1.
  - **Console:** `weather` says what's on, `weather <Rain|Thunderstorm|AcidRain> [seconds]` starts one,
    `weather strike` throws a strike near someone (a weather with `Strikes` only), and `weather clear`
    ends it. Test mode only.
  - **Measured (Studio, storm, interleaved frame medians):** rain draws +0.65 ms (21.2 vs 20.5 ms with
    its emitters parked, 10 rounds), down from +5.7 ms with the shared slots. CPU per frame:
    `WeatherHandler` 0.55 ms (Rain 0.54, of it 0.28 in about 17 rays; idle `Lightning` 0.005), engine
    `updateParticles` 0.36 ms. A strike lights up to 88 bolt parts for about 0.5 s.
  - **A new weather:** a module in `Weathers`, its lighting set, and any kit (`Drops`/`Splash`/`Fall`) or
    body effect (limb-named parts carrying emitters) under `Storage.Particles.WeatherVFX`.
- **Sky** (`EnvironmentHandler/Atmosphere/Sky`, client): Terrain clouds and one shared wind.
  - **Data:** an arena's `Sky` has `Cover`, `Density`, `Color` and `Wind` (`Speed`, `Power`, `Direction`,
    `Gust`, `Sway`). A weather's `Sky` changes only the keys it names, `Wind` key by key. Any key an arena
    leaves out comes from `EnvironmentHandler.Config.Sky`.
  - **Clouds:** the Terrain `Clouds` (made on the client if the place has none) tween to the composed sky
    over `SkyFade` (8 s, slower than the lighting).
  - **The wind contract:** every `WindStep` (0.1 s) each client writes
    - `workspace.GlobalWind` (heading × speed), which grass, clouds and wind-driven particles follow;
    - Workspace attributes `WindSpeed` (studs a second), `WindPower` (0–1, how hard foliage bends) and
      `WindDirection` (a flat unit vector). These are UFG's WindShake names; `Sway` reads them.
  - **Gusts:** speed and power wander by `Gust`, and the heading by `Sway` degrees. They're read from noise
    at server time (wrapped at `WindWrap`, or the noise stops moving), so every client sees the same wind
    with nothing sent. A change of sky blends the wind over the same `SkyFade`. `GlobalWind` also blows up to
    `WindSurge` (0.8) harder while a gust front (`Wind`, below) passes the camera.
  - **The default wind** is the Forest's breeze (6 / 0.35 / 0.3), so an arena with no `Sky` of its own still moves.
  - No rain or weather emitter has `WindAffectsDrag`, so wind never moves a drop off its landing.
  - **The skies:**

    | | Cover | Density | Tint | Wind (speed / power / gust / sway) |
    |---|---|---|---|---|
    | `Forest` | 0.55 | 0.35 | white | 6 / 0.35 / 0.3 / 12° |
    | `Rain` | 0.85 | 0.6 | grey | 10 / 0.5 / 0.35 / (12°) |
    | `Thunderstorm` | 0.95 | 0.85 | dark grey | 24 / 0.9 / 0.6 / 30° |
    | `AcidRain` | 0.9 | 0.7 | green | 8 / 0.45 / 0.3 / (12°) |

  - **Measured:** storm clouds on against off, 15.8 vs 16.7 ms (no cost seen). The storm crossfade
    takes the clouds from 0.55 / 0.35 to 0.95 / 0.85 and the wind from about 6 to 24 studs a second
    (gusting to 34) in 8 s, and back on clearing.
- **Wind** (`EnvironmentHandler/Wind`, client; Jae: stylized wind through the whole world): the wind made visible and heard, in every arena, with no setup per arena.
  - **Gust fronts** (`GlobalFunctions.WindFronts`): bands of gust that cross the ground downwind at 38 studs a second, about 120 studs apart. Read from noise at server time, so every client has the same gust in the same place with nothing sent. `At(x, z, clock)` gives 0 (lull) to 1 (heart of a gust).
  - **What answers a gust:** everything below, plus the grass, trees and `GlobalWind`, so one gust is seen crossing them all together.
  - **`Gusts`:** short, faint, broad wisps of air that ride over the ground, only where a gust is passing. Jae found the first version, long curling lines, "spaghetti": keep them short and straight.
    - A path stops at walls, climbs what it can, and sails off cliffs. No path comes within `Closest` (14 studs) of the camera.
  - **`Carried`:** loose bits that tumble, land, float on water and are picked up again by the next gust. Each kind has its own `Most`.
    - **`Adrift`** (an arena's entry in `EnvironmentLibrary/Arenas`): kinds that blow in from anywhere outdoors. The City names `Scraps` (Jae: paper all through the city).
  - **`Dust`:** low sheets skimming bare ground, in the ground's own colour. `Sheets` draws these and the `Gusts`. Grass, wood, metal and the like give none (`Skip`).
    - A floor with a painted texture (`SurfaceAppearance`) can't be read by a script: give it a `FootstepColor`, or it uses `Unread`.
    - `Plain` fades the sheets near the camera and as they blow straight at or away from it.
    - `Skin` finds thin patches laid on a floor that don't collide, such as the City's dirt.
  - **`Dirt`** (`Config.Dirt`): dust kicked up off `Loose` ground (`Sand`, `Ground`), which `Dust` leaves alone. A `Patch` of ground gives off a short breath of soft puffs, which drift on `GlobalWind` and fade.
    - **The patch never moves.** Jae turned down drawn sheets ("a collective of wind patterns with specks"), then a source dragged along the ground ("inching forward").
    - **Colour:** the hue is tan (`Dry`, `Tan`), and the brightness is the floor's own times `Lift`, never under `Least`. One fixed brightness glowed like fire on the City's dark dirt.
    - **`Shade`** dims it at night and in shadow, found by one ray toward the sun. It pales as it dims, since the colour grading turns dark tan orange.
    - None lifts under a roof or tree, or within `Grass` (3 studs) of standing grass.
    - **None lifts under water:** a patch with any corner in it is refused. The sand of a lake bed is `WaterHandler/Silt`'s.
  - **Sheet images:** a Beam runs an image's height along its length, so level art is stored turned on its side. From the other side it draws upside down, so `Left` lists a second set.
    - A Beam is a solid slab until its image has loaded. `Kept` holds a speck of each in view.
  - **`Air`:** two looped sounds under `Environment.Wind`: a steady `Breeze`, and a `Gust` that swells as a front passes the camera.
  - **Shelter** (`Probe`): under a roof within `Open.Up` (45 studs) the sound drops to `Indoors` (0.3) and nothing starts there. Nothing blows while the camera is underwater.
  - **`Shelters`** (an arena's entry): walled places gusts barely reach. `Path` names the part under the arena's model, `Share` is how much of a gust gets in, and `Without` lists carried kinds kept out.
    - The City's coliseum keeps 0.3 and has no `Scraps` (Jae: little wind and no papers there).
    - It works inside `WindFronts` (`Shelter`, `Calm`), so grass, trees and sound are calm there too, easing over 24 studs (`Edge`).
  - **Strength** comes from the wind contract, so a weather or an arena's `Sky.Wind` drives it with nothing more to set. `Detail` lowers the rates to `Least` (0.45) on weak devices.
  - **A new arena** needs nothing. Tag its plants and loose paper (see Sway) for leaves and scraps.
  - **A new carried bit:** a module in `EnvironmentLibrary/Carried` with its images, the sway tags it is torn `From`, and how it falls. It is torn from what is near the camera. Give it `Aloft` to let an arena's `Adrift` name it.
    - **Off the ground instead:** give it `Ground` (materials) and no `From`. `Burst` is how many come up together, `Tufts` starts them at the tips of tall grass, and `Sunlit` lightens them against it.

    | Kind | Torn from | Where |
    |---|---|---|
    | `Leaves` | `WindTree`, `WindCanopy`, `WindFoliage` | Anywhere; takes the plant's colour |
    | `Scraps` (newspaper, flyer, crumpled page, torn bit) | `WindLitter` | Open sky only; everywhere in the City but the coliseum |
    | `Blades` (cut grass, 5–9 at a time) | `Grass` and `LeafyGrass` ground, `WindGrass` tufts | Open sky only, within 48 studs |

  - **Which are shared:** the gusts, the grass and the trees are the same for everyone. Each wisp, leaf, blade, paper, dust sheet and puff of dirt is each client's own.
  - **Measured (Studio):** scripts 0.14 ms a frame on the Amphitheater's sand and 0.58 ms in deep Forest grass, nearly all of it leaves and blades. In the coliseum, 30 s gave no paper, 0.03 wisps and 3 blades on average, against 17 papers, 2 wisps and 17 blades on a street. Dense Forest grass with the gusts on against off, 12.83 vs 12.82 ms. `Dirt` alone is about 0.005 ms, with single frames up to 0.37. Indoors in the City, the breeze falls from 0.18 to 0.05 and the gust from 0.50 to 0.06.
- **Sway** (`EnvironmentHandler/Foliage/Sway`, client, on `GlobalFunctions.WindShake`): map parts carrying a sway
  tag lean and flutter with the wind contract.
  - **Tags** (CollectionService, on the map's parts; the Forest's are tagged in its ServerStorage master):
    `WindTree` (tree `Leaf` parts and ferns, 14,021), `WindFoliage` (bushes and flowers, 1,833), `WindGrass`
    (grass blades, 12,351). A new map sways by tagging its foliage the same way.
    - The City (tagged 12-23, place-only): `WindCanopy` (whole crowns in one mesh, 359), `WindHanging` (vines
      and flags, 282), `WindFoliage` (bushes and grass cards, 627), `WindLitter` (paper and trash, 263).
    - `WindLitter` never moves; it marks where `Scraps` come from.
  - **Classes** (`Config.Sway.Classes`; all but `WindGrass`): `Hold` (`"Base"` or `"Top"`: the edge it leans about,
    for parts with no useful pivot; a crown at its trunk, a flag from its top), `Power` (lean per unit of
    `WindPower`), `Speed` (on top of `WindSpeed` × `Sway.Speed`) and `Distance` (reach from the camera,
    scaled by `Detail` down to `Sway.Least`). A class at `Distance` 0 isn't watched. Grass has its own
    module (below).
  - **Excluded** (`Config.Sway.Exclude`): names of models (or parts) whose parts never sway, whatever their tag (`WindShake.Exclude`; checked up the ancestors when a part is added). `LittleFlowers` (Jae: the small flower clumps, 162 in the Forest) stand still; measured in a storm, 0 of 4 flower parts moved while the bushes beside them did.
  - **`WindShake`** (boatbomber's bucketing, ported through UFG, MIT; the motion is the Grass swing):
    - **Buckets:** parts are filed in 50-stud voxels, and only voxels inside the camera's view out to the
      longest reach are visited.
    - **Swing:** every frame, each part in reach leans about its `PivotOffset`. `Bias` of the lean is held
      with the wind and the rest swings on a sine wave. A smaller rock across the wind (`Flutter`,
      `FlutterRate`) and a drift along it (`Shift`) are added.
    - **Smooth by design:** the swing's clock adds up wind speed over time, so gusts speed it up or slow
      it down without a jump. Changes in power ease in over `Ease`. The phase rolls along `Sky.Heading()`
      (`Wave`), so gusts sweep across the canopy.
    - **Gusts:** the lean runs from `Lull` (0.7) to `Surge` (2.1) of itself as a front crosses, never past `Most`
      (0.3 rad). `Rush` pushes the swing on as it arrives, so leaves answer together.
    - **Cost control:** a part is only moved once its edge has moved `Step` degrees of view, so far parts
      move less often. Parts fade to rest over the last `Fade` studs of their reach, and go back to rest
      past it.
    - All moves go in one `BulkMoveTo`. A part leaving the map (streamed out, map cleared) goes back to where
      it started.
    - **Tuning:** `GlobalFunctions/World/WindShake/Config` (`Amplitude`, `Frequency`, `Bias`, `Wave`,
      `Flutter`, `Shift`, `Step`); the strength per class is in `EnvironmentHandler.Config.Sway`.
  - The heading is only re-aimed when the wind turns more than `Sway.Turn` (3°).
  - **Measured (Forest, breeze, Studio, interleaved medians):**
    - Moving a static part costs about 60 µs to render here, whatever its class.
    - Grass through WindShake cost about 3 ms for ~50 blades a frame and looked jittery, so grass moved to
      its own module (below).
    - **Trees and foliage, smooth swing** (dense spot, 111 tree parts in view, full reach):
      - **Cost:** on 10.57 against off 11.90 ms, so no cost shows above Studio's noise.
      - **Moves:** about 11 parts a frame on average and 92 at most. The old 30 Hz noise version moved most
        of the parts in view every other frame and cost +0.84 ms.
      - **Motion:** leaves of 2–5 studs at 24–68 studs away move on 20–50% of frames, in steps of 0.5–0.8°
        (about a pixel at their edge).
    - Moving parts with `BulkMoveMode.FireNoEvents` was far dearer (45 against 22 ms), so `FireCFrameChanged`
      stays.
- **Grass** (`EnvironmentHandler/Foliage/Grass`, client): the `WindGrass` tufts sway the way UFG's GrassLayer does.
  - Every frame, each tuft within `Reach` (40 studs, scaled by `Detail` down to `Least`) of the character
    leans about its bottom centre. Part of the lean (`Bias`) holds steady with the wind and the rest swings
    on a sine wave, so grass bends with the wind rather than flapping about upright.
  - The wind's `WindPower` and `WindSpeed` scale `Lean` and `Rate` from the breeze they're set for
    (`CalmPower`, `CalmSpeed`), and the lean points along the gusting `WindDirection`. A gust front lifts it from
    `Lull` (0.7) to `Surge` (2.6), up to `Most` (32°), so a band of bowed grass is seen crossing a field.
  - **The wave:** its phase rolls across the grass along the sky's steady heading (`Sky.Heading()`). On
    the gusting heading, the Forest's distance from the origin turned each wobble into a jump.
  - **Big mobs** (`MobTreads`, `Grass/Treaders`) push grass aside and flatten it along their whole body; small ones don't.
  - **Walking through:** tufts within `PushRadius` of any player's feet (`Grass/Walkers`, every player in
    reach, the strongest push wins) are pushed aside by up to `PushLean`, then stand back up over `Return`
    seconds and hand back to the wind. Each client draws it for everyone from their own replicated movement,
    so other tributes give themselves away; nothing is sent.
  - **Rustle** (`Grass/Rustle`, `Grass.Rustle`): a player moving through grass (on a tuft or brushing one)
    plays `Environment.GrassInteractSfx` (the Studio Sound under `Storage.Sounds.Environment`) from their body,
    on every client.
    - **Timing:** the first on entering grass, then one every `Stride` (3.5) studs travelled, at most every
      `Gap` (0.2 s).
    - **Loudness:** `Brush` (0.55) when only passing beside a tuft; quieter at walking pace (`Least` 0.45),
      full at `FullSpeed` (30).
    - **Measured** walking (10 studs a second) through the Forest patch at (544, 67, −4896): 11 rustles over
      48 studs, at gains 0.45 (on tufts) and 0.25 (brushing).
  - **Files:** `Grass/Field` keeps the tufts in cells (`Each`, `Touch`); `Grass/init` is the sway loop.
  - The lean fades out over the last `Fade` studs of the reach, so tufts crossing it don't pop.
  - **Cost control:**
    - a tuft is only moved once its lean has changed by `Step` (0.25°), since each move is a render update;
    - tufts are filed in `Cell` (16 stud) cells, so only the cells in reach are visited;
    - shadows are off on tufts (`Shadows`).
  - **Measured (dense Forest spot, breeze, interleaved medians):**
    - **Motion:** 0–5.6° of lean, a mean change of 0.066° a frame, and 0.35° at most in one frame (it was
      4.9° before the steady-heading fix).
    - **Cost:** +0.81 ms at a reach of 25 (Detail 0.25), +1.56 ms at the full 40 (23.06 against 24.62 ms).
      Shadows on added about 0.3 ms.
    - **Push:** a tuft 3.6 studs from the character leant 23°.
- **Trampled grass** (server `EnvironmentService/Trample`, client `EnvironmentHandler/Foliage/Flatten`): grass a
  player walks over is flattened and darkened, then stands back up. Tracks show who passed by.
  - **Who tramples** (`EnvironmentLibrary.Trample` and `EnvironmentLibrary.Over`, shared by server and
    client): a character on the ground moving at `Speed` (4 studs a second) or more flattens a tuft only
    when its feet are on it: inside `Footprint` (0.5) of the tuft's half-width either way, in the tuft's own
    turn, and within `Height` (4 studs). Passing beside a tuft only sways it (Jae, 12-10).
    - **Measured** walking through the Forest patch: every tuft walked on flattened (to about 2.5 studs);
      tufts the path only passed (0.56–1.6 half-widths away) stayed at full height. The server polls every
      0.1 s, so the edge has some give (one at 0.52 went flat).
  - **Server:** every `TramplePoll` (0.1 s), each player's character in `World.Live` that tramples stamps
    those `TrampleTag` tufts with the `Trampled` attribute, the server time. A tuft is restamped at most
    every `TrampleRefresh` (2 s).
  - **Your own trail is predicted:** your client flattens the tufts under your own feet the same frame,
    rather than waiting a poll and a round trip for the server's stamp. When that stamp arrives, it only
    extends the hold, so nothing pops back up. Other players' trails come from the stamp.
  - **Why the server:** the stamp is an attribute on the tuft, so it streams in with the part. A tribute
    who arrives later, or was out of range when it happened, still sees the trail, with nothing else sent.
  - **Gusts** (`GlobalFunctions.Gusts`): a client-only registry of local outward blasts (`Set(key, gust)`, `Clear(key)`, `At(gust, x, y, z, phase, clock)`); the grass takes the strongest of a gust and the players' feet as its push, and `WindShake` leans each part away from the strongest gust about its pivot (`WindShake.Config.Gust` 0.45 rad at full, times the class's Power). Free with none posted (`Gusts.Any()`).
  - **The tuft index** is `EnvironmentService/Grass` (moved out of `Trample` for stealth): tufts filed in `TrampleCell` cells, `Grass.Each` for nearby tufts and `Grass.Covering` for how many clumps a point stands inside (`EnvironmentService:GrassCovering`).
- **Death camera** (client `Camera/DeathCameraHandler`, Jae): on dying, the camera lets go of the player, pulls a little away from their body while the world blurs, and hovers there until they respawn; there is no on-screen title (Jae removed it).
  - **Pull** (`Pull`): out along the line it was already looking, `Distance` (16 studs, halved from 32) further and `Lift` (6) up over `Time` (3 s), easing out, still watching the body as it ragdolls; the view narrows by `Fov` (6°).
  - **Hover** (`Hover`): once there it hangs over the body, wandering `Drift` (0.6 studs), until the respawn. Players respawn `CorpseLibrary.RespawnTime` (6 s, raised from 3 for this, Jae) after death, or later while their body is being eaten.
  - **Blur** (`Blur`): a `BlurEffect` on the camera to `Size` 8 over `Time` (2.5 s), cleared over `Out` (0.6 s) on respawn.
  - **Respawn:** the camera goes straight back to `CameraHandler` (CameraType `Custom`) on the new body.
  - **Owning the camera:** `CameraHandler` stops its loop on death (`OnCharacterRemoved`); this runs after it every frame (`RenderPriority.Camera + 10`) and holds the camera `Scriptable` until the respawn.
  - **Measured:** 13 → 31.6 studs from the body by 3 s, then within 0.3 studs until the respawn at 6.1 s; blur 0 → 8; `Custom` straight after the respawn, blur cleared within 0.7 s.
- **Retrieval helicopter** (server `World/RetrievalService`, client `System/RetrievalHandler`, shared `GlobalFunctions/World/Carrier`, plan type `CharacterLibrary/RetrievalLibrary`, model `ReplicatedStorage.Storage.Models.RetrievalHelicopter`, place-only): `Delay` (6 s) after a tribute dies, the carrier comes for the body, opens its hatch, lowers its claw, lifts the body into the bay, shuts the hatch and flies off out of the arena.
  - **Model** (Jae's `FuturisticHeli`, 2026-12-21): flown at `Carrier.Config.Scale` (1.5; made at 1), the size at which the claw closes round a whole body. The old model is in `ServerStorage.Archive`.
  - **Testing it:** `carrier` drops a dead Dummy ahead of you and sends the carrier; `carrier aggro` sets the nearest carrier's turret on you.
  - **Whether** (`Sky`, Jae: open sky, water too): a spherecast of `Shaft` (2.5 studs) straight up from the body must find no cover within `Height` (400). Grass, bushes and flowers (`WindGrass`, `WindFoliage`), `Water` and near-invisible parts don't count, so a body in a lake is collected. One under a canopy, overhang or roof is marked `CorpseIrretrievable` and left.
  - **How high:** its belly hovers at least `Hover` (30, low enough for its wash to reach the foliage, Jae) above the body, and clear of what is under it by each of `Sky.Under` (hull: 15 over anything within 24 studs; wings: 7 within 46). Deeper than `MaxCable` (300) and the body is left. It hovers higher over tall trees than the old one, because it is much bigger.
  - **Out of the border and back through it** (`Route.Shell`, Jae: "the arena is an illusion"): it comes from the side of the arena's border nearest the body, within `Spread` (55°) of straight out from the arena's middle through the body (any side within `Middle`, 50 studs, of the middle), and leaves toward its own pick on the same rule.
    - **Where it crosses:** the border's sphere (`Border.At`). On the way out that is `Rise` (0.29) studs above the hover per stud of ground between them, kept between `Least` (90) and `Most` (320); on the way in it is lower (`In`: 0.2, 80–190), or level with the highest ridge just inside. It starts and finishes `Beyond` (60) studs outside, so it's seen passing all the way through.
    - **Room to come in fast:** a body within `Runway` (480 studs) of the border is reached from a side further round.
    - **Speed out:** no more than `Longest` (24 s) of cruising. It lifts off from a standstill and goes back through at `Path.Vanish` (0.6) of its average speed. The way in has its own pace, below.
    - **Only what's inside is drawn** (`RetrievalHandler/Breach`): each part (and the lifted body's) fades through `LocalTransparencyModifier` over `Breach.Soft` (14 studs) across the shell, so it emerges and vanishes part by part. Parts are only worked out while it's within its own size of the shell.
    - **The cells answer** (Jae: "a subtle visualization on the border's hexagons"): when it comes within `Breach.Lead` (0.6) of its half-length of the shell, it pulses the border (`Border.Pulse`, cause `Breach`, strength 0.6), drawn by `BorderHandler`'s `Breach` style below.
    - **Without a border** it falls back to the old points: `Approach` 520 out and `Cruise` 150 up, `Leave` 900 on and `Climb` 260 up.
    - **Measured** (Forest, before the new way in): 31 of its 33 visible parts were drawn 13 studs inside, with a soft patch of cells round the crossing that faded with a faint ring drifting out. The same on the way out.
  - **One plan per flight** (`Route`, `Dispatch`): the server sends points (`Spawn`, `Hover`, `Ground`, `Exit`, and the `Path` in with the `Floors` under it), the way the body lies (`Along`) and server times for every phase: in, `Settle` (3 s), `Open` (1.8), lower at `LowerSpeed` (6.5 studs/s), `Grab` (2), raise at `RaiseSpeed` (6.5), `Shut` (1.6), `Stow` (0.6), out. The claw never takes more than `LongestHaul` (10 s) either way. Everyone works its place out from `workspace:GetServerTimeNow()` (`Carrier.Pose`), so all screens and the server agree and nothing moves over the network.
  - **The body** (`Pickup`): marked `CorpseRetrieving` when the flight is sent, so mobs stop eating it (`Feeding.Edible`). When the claw is down it is marked `CorpseGrabbed`, and `Grace` (0.5 s) later the server removes it (or respawns the player if it is still their body); `CorpseService` keeps no copy of a grabbed body. Each client copies it on the mark, hides the original, and eases the copy into the claw as the jaws shut (`Hoist.Grip`), exactly as it lay, its ragdoll pose held (Jae), its torso `Claw.Hold` (1.65 at scale 1) below the jaws' hinges, then carries it up into the bay.
  - **The way in** (server `RunIn` lays it out, shared `Carrier/Approach` flies it, Jae: 100x better): it tears out of the border, dives over the ridge onto the treetops, skims them flat out, passes beside the body and hauls right round it into the hover.
    - **Laid over what is really there:** a box as big as the carrier (`Footprint`) is dropped onto the map every `Spacing` (36 studs). It flies `Clear` (22 studs) above the highest thing under it, dives at most `Dive` (0.36) and climbs early for what is ahead.
    - **The turn:** `Hook` (150–205°) round the body, from `Radius` 145 studs down to 58 as it slows. That keeps the best flying within about 200 studs of the players; the Forest's haze hides anything past about 500.
    - **Which way:** it tries both sides and three sizes of turn (`Tries`), and takes the one that stays inside the border and lowest near the body.
    - **Pace** (`Carrier.Config.Approach`): through the border at 87 studs/s, 140 flat out (`Speed`), then one 4.8 s flare (`Brake`). At most `Longest` (18 s) in all; it used to take up to 32.
    - **Tail slides out:** its nose points `Nose` (0.75 s) ahead along its path, so it drifts round the last turn.
    - **Stops like something heavy:** it swings `Carry` (5 studs) past the body and sinks `Drop` (2.2), then leans back over it.
    - **Flown hard** (`Airflow`, `Voice`): vapour off the wing tips when it banks or flares, engines glowing while they drive it, the sound rising as it comes and dropping as it goes, and up to 2.3 times the camera rumble as it goes over (`Rumble.Rush`). The rotor wash follows it over the trees.
  - **Engine sound** (`Voice`, Jae's loops in `Storage.Sounds.Environment.Carrier.Engine`, place-only): every Sound in that folder loops at once, flying and hovering, layered. Now `MotorSfx` and `ExhaustIdle`; they replace the old `HelicopterIdleSfx`.
    - **Tune the instances:** `Volume`, `PlaybackSpeed`, roll-off and `SoundId` are read from them every frame, so an edit is heard on a carrier already flying. Added sounds and effects are picked up at the next playtest.
    - **Over that** (`Config.Sound`): the fade in and out, the pitch bend as it comes and goes (`Bend`), and up to 50% louder when it pulls hard (`Strain`).
    - **Measured** (Forest): 40 random bodies, one flight brushed a leaf and the rest touched nothing. A bank of 30° or more, 20–30° nose up flaring. Laying a route out took the server 33 ms at most, once a flight. Frames averaged 14 ms.
    - **Beside a tall cliff** it has to drop steeply for the last stretch (6 of those 40, mostly out by the border).
  - **The rest of its flight** (`Carrier/Flight`, `Carrier/Config`): it leaves by lifting almost straight up first (`Path.Lift`) and curving away to one side (`Path.Out`) as it speeds up. Its nose follows where it is going once moving faster than `Tilt.Turn` (14 studs/s) and holds the hover heading under `Tilt.Still`. Light turbulence (`Wobble.Bumps`) runs throughout. The hover drifts and corrects (seeded per flight): `Arrive` (3 studs) as it stops, `Steady` (1.2) while the claw is down, `Loaded` (1.6) after. The two `MainRotors` turn against each other (`Spin`, 28 rad/s) from the moment it appears.
  - **Flies on two rotors** (`Rotors`, `Tilt`, Jae: it flew as if it had one): one rotor in each wing, `Rotors.Out` (15.7) from the middle and `Up` (8.8) above the hatch, at scale 1.
    - **Forward:** nose down for as long as it flies forward, up to `Cruise` (9°) at `Speed` (100 studs/s), more diving (`Climb`) or pulling away, and nose up to brake. It leans toward `Max` (37°) without ever stopping dead at it.
    - **Sideways:** it drops a wing to turn or slide.
    - **Leans first:** the lean comes `Lead` (0.4 s) before the movement, and the path is read over `Smooth` (0.75 s) either side, so small bumps don't tip something this heavy.
    - **Where it turns:** about the line between the rotors, so the belly swings under. Before, it leaned about its belly.
    - **Measured** (six seeded flights, the way out): about 6.5° nose down on average, 14° at most pulling away, 6–12° of bank in the turns.
  - **Never still over the body** (`Hold`, Jae: the pickup hover looked frozen): seeded gusts every 1.6–3.2 s (`Every`) push it 0.8–1.5 studs (`Push`) off its spot. It comes back, swings about a third past (`Overshoot`) and settles, with several overlapping at once.
    - **Each rotor steadies its own wing** (`Hold.Wing`): a gust catches one wing more, throwing that rotor up or down (`Lift` 0.6–1.5 studs) and forward or back (`Twist` 0.3–0.9), the other the opposite way by `Other` (0.35). The wings level within about 2 s, then the lean brings the whole craft back over its spot.
    - **Ride** (`Rotors.Ride` 1.1 studs): both rotors also rise and sink slowly on their own. Together that lifts it, apart it rocks the wings, and fore and aft it swings the nose.
    - **Measured:** 5–7° of roll and 2–3° of pitch at most, so the wings do most of the work. Each gust is a closed-form curve over server time, so every client sees the same.
  - **The claw stays put on the body** (`Cable.Pin`): over its last 3 studs of cable it settles onto its spot and stays there while the carrier moves above it; the cables lean instead of the body sliding.
  - **Rotor wash** (`Wash`, Jae: foliage under it pushed outward, only for nearby players): each frame it posts a gust (`GlobalFunctions.Gusts`) on the ground under it, `Radius` 46 studs and `Height` 45 (canopy included), full at `Full` (38 studs above the body's ground) or lower and gone by `None` (110), with `Flicker` turbulence. It is posted only while the camera is within `Reach` (260 studs) of that ground, so far players spend nothing; the grass and `WindShake` only work it out within their own reach of the camera anyway. Measured with the old model: hovering 30.5 up, the 56 grass tufts under it leaned 15.6° on average, mostly outward (0.75), against 3.2° of ordinary wind nearby; a flower clump in a test gust went 0.6° → 13.4° and back.
  - **Hover surface** (`Downwash`, Jae), one under each rotor: his `HeliHoverSurface` (copied to `Storage.Particles.EnvironmentVFX`, place-only: an invisible part whose six emitters throw dust out in a ring and flash a flat shock) stands on whatever is under that rotor while the wash reaches it (above `Least` 0.15 of full), every emitter's rate scaled by the wash. Every `Check` (0.25 s) one ray down from the rotor finds the surface, so one can be on water and the other on sand; the colour comes from the footprints' own floor probe (`FootstepHandler/Surface/Ground`: part colour times its texture's measured colour, terrain material colour, or an authored `FootstepColor`), and the particles take `Tint` (0.8) of it multiplied over their authored colour. Over a `Water` part (found by each lake's top plane between the bed the ray hit and the helicopter, since the water doesn't collide) it sits on the water, takes the water's colour, and lays the ripple sheets: an `Entry` ring every `Water.Every` (0.22 s) at 1.4–2.4× its size times the wash, and 2 `Wade` crests blown outward, per rotor. Measured with the old model's single one: on grass, 6/6 emitting, tinted the ground's brown; over the lake, on the surface (28.5 vs 28.3), tinted blue, and 17 sheets of 8.6–29 studs under it in 2 s.
  - **Rumble** (`Rumble`, Jae): a subtle shake in the view of anyone near the nearest helicopter: the `HeliRumble` shape (`CameraLibrary/ShakeLibrary`, amplifier 0.01) knocked through `CameraHandler:Shake` every `Interval` (0.07 s), full within `Near` (40 studs) of the camera and gone by `Far` (200), each knock randomly weakened by up to `Jitter` (35%) so it churns. Measured: 0.033 studs of camera jitter a frame with it hovering 62 studs away, 0 without it.
  - **Hatch, claw and cables** (`Hoist`, Jae):
    - **Hatch:** each `PortDoor` swings down and out `Doors` (120°) on its own side once the carrier has settled over the body, and shuts once the claw is in.
    - **Claw:** comes down on the body with its `GrabJaw`s opening to `Jaws.Open` (62°) once clear of the hatch, shuts them to `Fold` (5°) on the ground and goes back up. It turns with the winch on the way down to line up with the way the body lies.
    - **Cables:** stretched every frame from the winch to the claw, so they always meet it.
  - **Turret** (server `RetrievalService/Turret`, client `RetrievalHandler/Turret`, Jae): a defence against a living tribute who aggros the carrier.
    - **A bad idea on purpose** (Jae): the carrier has no health and can't be shot down. Shooting it only brings the turret on you.
    - **Aggro:** a tribute's arrow or thrown weapon hitting the hull (`Carrier.Config.Hull`, boxes checked along the shot by `ProjectileService.Hull`; nothing on the model is queried). It fights whoever hit it last and never forgets (`Memory` is endless). It stops only when they die, get past `Range` (260 studs), or the carrier leaves.
    - **Fire** (Jae: nonstop): the guns swing round on `Traverse` (`Turn` 200°/s), then `Warn` (1 s) after turning on someone they fire a round every `Interval` (0.11 s) with no pauses, `Damage` (5) each. They keep firing into cover, which stops the rounds; rolls and dodges shrug them off.
    - **Real rounds** (`Carrier.Config.Round`): 450 studs/s, 400 studs of reach. They lead a moving target by `Lead` (0.8), and the scatter narrows from `Spread.From` (7) to `Spread.To` (2) over `Spread.Over` (2.5 s), so the fire walks onto them. They break glass, and water stops them after `Dive` (5 studs).
    - **Look** (every tunable in `RetrievalHandler/RoundLook`; `GlobalFunctions/Effects/Puffs` builds the emitters):
      - **Round** (`Streak`): layered beams from a white-hot core to an ember glow, with a flare at the head and a small light. The tail runs on into the impact instead of vanishing.
      - **Wake** (`Wake`): an afterglow and thin vapour hang along the path and fade.
      - **Muzzle** (`Muzzle`): star flash, tongues of flame, blast ring, sparks and gun smoke.
      - **Impact** (`Impact`): flash, shards of light along the surface, sparks, floating embers, soot and a scar that cools; dust in the surface's colour, or a splash.
    - **Blood** (`Blood`, Jae): where a round strikes a tribute it spews from the wound, back the way it came and out the far side, tied to the limb. It's made of the game's own hit blood.
    - **Shake** (`Turret.Shake`, Jae: short and aggressive): each round knocks the view of anyone near its path, full within 10 studs and gone by 90 (`ShakeLibrary` `TurretShot`). Measured: about 4.5 times the rotor rumble at its peaks.
    - **Shots bounce off the hull** (`ProjectileService/Glance`, Jae: for now): arrows and thrown weapons ricochet with a dink and sparks. Server and clients work out the same bounce (`Config.Glance`: `Bounce` 0.45, `Slide` 0.8, `Stray` 10°).
      - A bounced shot can still hit someone. The server alone lands it (`RangedService/Ricochet`), and it's picked up where it comes down.
    - **Sounds** (Jae's, `Storage.Sounds.Environment.Carrier`, place-only): `TurretFiring`, `BulletWhiz` (within 14 studs of your own head), `BulletHit`, `BulletHitGround`, `ProjectileHitMetal` (metal surfaces and the hull's dink). Each is a folder of takes whose `Pitch` attribute is how far each play strays. `TurretFiring` is at volume 0.28 so impacts are heard over it.
    - **Measured** (Forest, one client): first round 1.04 s after aggro and never more than 0.14 s between rounds. Standing still took 47 hits in 9 s, running back and forth 55 in 7 s. A solid roof stopped every round, and the fire was still on them when they came out. Under settled fire 100 health lasted 2.7 s. Frames averaged 15 ms while firing.
  - **Cost** (`Rig`): the model is rigged once and copied per flight. Every part is welded to one anchored root at the hatch's mouth; doors, rotors, winch, turret and jaws turn on `Motor6D`s about their own pivots, and the claw is its own assembly. Pieces are found by name (`Config.Names`). Nothing collides or is queried. Flights past `Detail` (900 studs) from the camera update only every `Slow` (0.2 s).
  - **Measured** (Forest, one client): the carrier came out of the border, hovered over the body, opened its hatch, lowered the claw, caged the body, took it up, shut the hatch and left; nothing stayed in `Visuals`. Frames averaged 25 ms on the approach and 31 ms with the turret firing. Under a tree canopy (old model) the body was marked `CorpseIrretrievable` and no helicopter came.
- **Stealth in grass** (server `StealthService/Hide`, client `Character/StealthHandler`, attributes in `CharacterLibrary/StealthLibrary`): crouching in grass hides a tribute from the other players.
  - **Who is hidden** (server, every `Poll` 0.15 s): a player flagged `Sneaking` (crouching) whose feet stand inside a grass clump's footprint gets `Stealthed`. The footprint is `Grass.Share` (0.6) of the clump's half-width either way to go in and `Grass.Keep` (0.8) to stay, within `Height` (3 studs). The Forest's clumps are 7–10 studs across and about 4.5 apart, so counting clump centres near the feet (the first try) found 1 at best. The server decides, so a client can't claim it.
  - **Themselves:** clothing, head, hair and gear fade to `Self` (0.65); limbs with clothing welded over them (`Clothing.Container` pieces, the weld's `Part0`, unless the piece has `ShowLimb`), and their decals, go fully (`Covered` 1), so the bare limb doesn't show through the faded clothing (Jae). Those limbs don't fade: they vanish the moment stealth starts, and coming out the clothing fades back first and the limbs return only once it's solid (measured: arm held at 1 while the clothing went 0.41 → 0, then 0 the next frame). The eye-with-a-slash icon (`Icon.Image`, Jae's `rbxassetid://71453925326701`, 0.7 studs) shows above their root, not their head (which bobs with the crouch), always on top. Both fade over `Fade` (0.2 s).
  - **Everyone else:** they're gone (`Others` 1), with their overheads, body effects (the rain's `Wet`) and lights switched off (`Toggles`). The grass they move still sways, parts, flattens and rustles, since that reads their movement, not their body (`Grass/Walkers`).
  - **Mobs lose them** (`MobService/Combat/Reactions/Hidden`, on `StealthService.Hidden`): the moment a player goes into hiding, every mob hunting them (target, provoker or threat entry) farther off than its `sneak.lose` (25 studs) forgets them: threat entry and focus, its sightings (and with them the sneak alert), `LastProvoker`, a search for them, and its target. A closer one saw them hide and keeps on. A pack with nobody left on them also drops them from its targets and its last sighting, so nobody goes searching where they hid. They then count as an unnoticed sneaker again (`sneak.notice`, 5 studs). Measured: a wolf 54 studs off dropped them and wandered on; one 8.5 studs off kept its target and threat.
  - **Stacks with the game's own fades** (`Veil`): each frame it keeps what other code last asked of a part's `LocalTransparencyModifier` or an effect's `Enabled` (a hidden quiver arrow stays hidden), shows the stronger of that and stealth, and puts it back when they come out.
  - **Measured** (one client, Forest grass): `Stealthed` within 0.5 s of crouching in a clump, limbs 1, head, hair, clothing, quiver and sheathed bow 0.65, the icon up; standing up or walking onto open ground cleared it and put every part back to 0. Other players' view needs two clients (Studio Test → Local Server).
    `TramplePlayers` keeps mobs from trampling.
  - **Client:** each stamped tuft is squashed from the top down onto the ground, to `Flat` (30%) of its
    height. Its `SurfaceAppearance` tint is darkened to `Dark` (55%). The squash takes `FlatFall` (0.25 s,
    fast at first so it gives way at once), holds for `FlatHold` (45 s), then rises back over `FlatRise`
    (20 s). Running through a rising tuft flattens it again from where it stands.
    - A flattened tuft hardly sways (the wind's lean is scaled by what's left standing).
    - It's resized only when its flatness changes by `FlatStep`.
  - **Measured:**
    - Sprinting 55 studs (30 studs a second) stamped 14 tufts; walking 23 studs stamped none.
    - Flattened tufts stood at 1.9–2.7 studs against about 8.3, with their tint at 55%.
    - **With prediction:** a sprint through 9 tufts flattened each within 0–34 ms (a frame) of the feet
      reaching it. The server's stamp arrived 215–370 ms later, and those tufts ended flat at 1.9–2.9.
    - At 56 s one was rising (4.4); by 67 s all were back to their own height and colour.
    - The console was clean.
- **Water** (`WaterHandler`, client; UFG's WaterRender scroll): water reads as moving.
  - **Scroll:** every `Texture` under a `Water`-tagged part slides each frame, by `Layers[image]` studs a
    second as { U, V } (else `Default`), wrapped to its tile. The Forest's two layers go different ways, so
    they slide across one another.
  - **Wobble:** each layer's speed wanders by `Wobble` (10%) on its own noise, so the layers never move in step.
  - Tagging is all a new map needs; a new texture image takes `Default` until it's given its own entry in
    `Layers`.
  - **Playtest:** the two Forest layers moved (1.0, 0.4) and (-1.5, 1.0) studs in a second.
  - **Layered lake surfaces** (retired 2026-12-22): both Forest lakes are `StylizedWater` now (see `WaterHandler/Stylized`). The old pale-glass-over-neon sheets are in `ServerStorage.Archive."Forest Arena Water"`; `Config.ScrollTag` still moves any sheet tagged `WaterScroll`.
  - **Foam** (`WaterHandler/Foam/{init,Shape,Ring}`, UFG's ObjectFoam; **off**, `Config.Foam.Enabled = false`, since `StylizedWater/Layers/Foam` draws the lakes' foam now): a pale line where anything solid
    stands in the water (banks, rocks, trunks), swelling along its length.
    - **Surfaces:** a `Water` part's level top face counts if it's at least `MinSurface` across both ways.
      A cylinder standing upright counts as a round pool, so foam stops at its edge.
    - **Every `Scan` (0.5 s):** anchored, solid, visible parts crossing the surface within `Reach` (110
      studs, scaled by `Detail`) are found, nearest first, `Builds` per look. Rings past `Reach` + `Slack`
      are taken away. A bank only partly in reach is laid again once the player has moved `Relay` of the
      reach.
    - **Outline:** a plain block is cut where its edges cross the water; anything else is found by rays
      cast in from all round, one per `SegmentLength` (2.5 studs) of its footprint, up to 96. Each point gets
      an attachment just outside the object, and the points are joined by `Beam`s, pooled and capped at
      `MaxBeams` (600).
    - **No detached pieces:** ray points further apart than `MaxGap` (7 studs) aren't joined, so a sparse
      outline goes bare rather than cutting a straight line across the water.
    - **Hidden points are skipped:** a point with something solid within `Cover` (4 studs) over it, like
      a bank's terrace laid over the pool's edge, gets no foam.
    - **Seated on the water, leaning into the object:** the outer edge lies `Lift` (0.02 studs) over the
      water and the line leans `Tilt` (35°) up into the object, so it reads from low down without leaving
      a gap. It's drawn `Front` (0.5 studs) toward the camera (`Beam.ZOffset`). A flat line seen nearly
      edge-on was under a pixel tall and broke into dashes.
      - **Why:** the outer edge used to be the raised one, 0.38–0.45 studs over the water, and you could
        see under it from the water (Jae, 12-10).
      - **Against the object:** `Inset` (0.35) and `Width` (0.7) put the waterline edge 0.29 studs out and
        the inner edge inside the object.
      - **The swell grows inward:** it moves each attachment so the waterline edge stays put.
      - **Measured over a swell:** the edge held at 0.016 over the water, and the inner edge stayed
        0.06–0.73 inside the bank.
    - **Budget:** a look casts at most `Rays` (400). An object that got no foam is tried again after
      `Retry` (8 s) or once you've moved, since a mesh's collision may not have streamed in the first time.
    - **Swell:** lines within `SwellReach` (60 studs) swell by `Swell` (40%) on a wave `Wave` studs long,
      written `Rate` (12) times a second, a few rings a frame (widths plus one attachment position per
      point). Further out they hold still.
    - **Playtest (Forest lake shore):**
      - The line follows the bank and the rocks unbroken, from above and from water level.
      - At 900 pieces, foam cost about 1.1 ms (drawing about 0.6, swelling about 0.45). With the budget,
        coarser outlines and the near-only swell, 595 pieces measured on 19.12 against off 19.22 ms, within
        noise.
  - **Next, from UFG:** ripples, lilies, then wading and swimming.
- **Arenas and their maps:** `Forest` ("Forest Arena"), `Amphitheater` ("Capitol Amphitheater Arena") and
  `City` ("Abandoned City Arena"). Each one's lighting set has the same name as its map folder.
- **Map chunks** (`MapService`, server):
  - **Layout:** `Build/` holds how a map is built (`Chunks` plans the cells, `Budget` paces them, `Anchor`
    lines the map up on the slot). `Stands/` holds where players go (`Platforms`, `Lineup`).
  - **Maps live only in `ServerStorage.Maps.Arenas`.** Nothing is pre-placed in Workspace, and nothing
    builds at boot (`EnvironmentService.Config.StartingArena = nil`). An arena starts when something
    calls `SetArena`, for now the `map` command.
  - `SetArena` calls `Build(map)`, which clones the map into `Workspace.World.Map` one 512-stud cell at a
    time. `Clear()` removes it.
  - **Refused when not ready:** `Problem(map)` explains why a map can't be built (it's missing, or it has
    no `Main.Platforms.Platform`). `Build`, `SetArena` and the `map` command all refuse, and leave the
    current map alone.
  - **Everything builds where the Forest is:** each map's anchor (`Main.Platforms.Platform`) is lined up
    on the slot map's anchor (`Config.Slot`, the Forest) across the ground. Each map keeps its own height.
  - **Order:** `Main.Platforms` first. Then the old map is cleared (its platform goes last). Then
    `Anchored` fires with the built map's stands (see **Platforms**). Then the cells build nearest the
    map's `Focus` attribute (without one, its anchor).
  - **Smooth:** 8 ms of work per server frame (`Config.StepTime`). The Forest builds in about 7–12 s.
  - **Owns its thread:** `Build` and `Clear` return straight away, and the work runs on MapService's own
    connection, so a caller that goes away can't cut a build short. The newest request wins, and any
    half-built copy is cleared by the next build.
  - **A fresh copy every build:** ServerStorage is never touched, so anything destroyed in a round comes
    back on the next build.
  - **Kept when it's up:** `Build` (and `SetArena` or `map`) for the map that is already built or building
    doesn't rebuild it. A built map fires `Reused` with its stands instead, and `SetArena` leaves the time,
    weather and wildlife alone. Maps can then be built ahead of time, before players come up the platforms.
  - Folders are copied with their attributes and tags. Models and parts are never split.
  - The Workspace attribute `Map` names the built map, and is unset while one builds. `Anchored`,
    `Progress` and `Built` fire on the server. Clients receive the map through StreamingEnabled.
- **Platforms:** every model or part under a map's `Main.Platforms` (through folders) is one platform. Today
  a map has one stationary pillar. Tribute maps will have several.
  - **Stands** (`MapService/Stands/Platforms.Stands`): each `SpawnPosition` part on a platform makes one stand. A
    platform without one gets a stand at its pivot. The marker gives only the X/Z and the facing (its yaw).
    The height is the platform's real top: a ray cast down through the platform's colliding parts
    (`Platforms.Top`).
  - **One player per spot** (Jae: two players were put on the same spot by a force-start): a stand within `Apart` (3) studs of an earlier one along the ground is left out with a warning naming both platforms. The Forest had a 13th platform stacked exactly on its first (same pivot), so the 13th player in a match landed on the first; that copy is now in `ServerStorage.Archive`, leaving the Forest with its 12 evenly spaced platforms (about 30° apart).
    - **Measured:** with 14 players in a Forest lineup, the first 12 got 12 distinct spots and the other 2 were spread round the tops of platforms 1 and 2. With a copy stacked on a platform there were still 12 stands.
    - Past one player per platform, the extras are spread round the platform tops (`RingRadius`, `RingSlots`). The round system should cap tributes at the platform count (Forest 12, City 17, Amphitheater 1).
  - **A stand is a record** (`MapService/Types.Stand`): `Index`, `Platform`, `Marker`, `Position` (on the
    top surface), `Facing` (yaw only) and `Order`.
  - **Stable order:** stands sort by the platform's `Order` number attribute, then by X, then Z, and
    `Index` follows that order. It's the same on every build of a map.
  - **Lineup** (`MapService/Stands/Lineup`, made with `MapService:Lineup(stands)`): which player stands where,
    for one build. A later match service can use it the same way.
    - `Fill(players)` seats players in UserId order. `Take(player)` gives a player their seat, and a new
      player gets the stand with the fewest players (lowest `Index` on a tie). A seat is kept for the whole
      lineup, so a respawn goes back to the same platform. `Leave(player)` frees it for the next newcomer.
    - `Spot(player, character)` is where the character's root goes: the top plus the character's root
      height (`CharacterService.RootHeight`: R6 leg plus half the root, or R15 `HipHeight` plus half the
      root), facing the stand's yaw. Feet land on the top whatever the platform's height.
    - **More players than stands:** one player per stand first. Extras are spread on the same tops, on a
      ring `RingRadius` studs out with `RingSlots` spots (a second ring sits half a step round), each on
      the surface under it. A warning prints once per lineup. Keep `RingRadius` on the flat top (3.5 studs
      on the pillars), and add platforms rather than crowding them: past 13 per platform, spots repeat.
    - `Occupants(stand)` lists the players on a stand.
- **Test mode** (`TestService`, server): a dev switch. It starts as `Config.Enabled`, and the Workspace
  attribute `TestMode` shows its state.
  - While it's on and a map builds, each player is held at their lineup spot, standing on the platform's
    top. That includes anyone who spawns or joins mid-build. `Hold` only freezes and releases: the
    lineup decides where.
  - **Held means anchored:** the server asks the player's client to stream the platform in
    (`StreamTimeout`), moves the character, and keeps the root anchored until the map is built, plus
    `Settle` seconds. A platform created moments earlier may not have reached the client yet.
  - A build that finishes before a player is moved still moves them. That includes a build that never
    yields (the Amphitheater from an empty slot builds in one frame) and one that finishes during the
    stream request. Only a newer build cancels the move.
  - **Facing:** a held character faces the stand's yaw. On release, the lock-centre camera controller
    turns them to wherever the camera points, because the camera isn't turned yet.
  - **After the build** the lineup stays on: anyone who spawns, respawns or joins is put on their platform
    and let go after `Settle`. `Reused` does the same for everyone already in the server.
  - It also unlocks the `map` command.
- **Console:**
  - `map` lists the arenas and what's loaded.
  - `map Forest`, `map Amphitheater` or `map City` starts that arena, simulating a game start. It needs
    test mode, and refuses a map that isn't ready.
  - `map clear` removes the map.
  - `loadmatch <arena>` (`match`, `startmatch`) loads a match there; with no arena, the current one. It needs test mode (`TestService:LoadMatch`).
    - **Respawns the dead,** then starts the arena the same way `map` does, or reuses its map if it's up. Either way every player is put on a platform and held there until the map is built. Where the platforms hold a `TributeRoom` (the Forest), they wait in their room instead, and the opening scene plays once the map is built.
    - **Makes every player that arena's tribute** (`TributeService:Enter`), so its count starts full.
    - **Refuses** an unknown arena, an arena without a map, or a map that isn't ready.
  - `testmode on`, `off` or `toggle`.
- **A new arena:** add a module in `Arenas` with its `Map` and `Lighting`, the map folder (with
  `Main.Platforms.Platform`), and a folder in `Storage.Lighting` with one preset per time of day.
- **City map layout** (restored from Version History and organized 2026-12-17, as the Forest is): `Main/Platforms` (17 `Platform` models), `Terrains` (ground tiles, roads, sidewalks, parking, rocks, the boundary wall `Border`, mountains, invisible blockers), `Assets` (the centre coliseum `MAIN ARENA`, cars, street lights, barriers, fire barrels, the particle `Folder` above the centre), `Vegetations` (trees, bushes, grass, ferns, vines, leaves), `Filling` (the buildings and skyline towers), `WaterSurface` (the puddle sheets).
  - **Platforms:** the coliseum's 17 launch tubes. Each `Platform` is the tube's cap disc (`Tube Cap`, flush with the floor) plus an invisible `SpawnPosition` facing the obelisk.
  - **Taken out** to `ServerStorage.Archive."Abandoned City Arena leftovers"`: the centre's `SpawnLocation` (no arena map has one; it would have competed with the lobby spawn), a `Rig` with a Humanoid and a LocalScript, two empty models (`Door`, `TrianglePluginDebris`), and the emptied ring model the caps came from.
  - **Still to do (Jae):** its lighting is a copy of the Forest's `Day` and `Night` for now (Jae: a placeholder; the Amphitheater's folder is still empty); the fire barrels' `FireBoom1` texture (`rbxassetid://14687560696`) isn't approved for the place and needs re-uploading; no Wind/stealth/Water tags are set on its vegetation or water yet. Its build took 11.6 s with a slowest frame of 274 ms.
- **A new zone:** add a module in `Zones`, a tagged part and any presets, sounds or VFX it names.
- **A new time of day:** add a line in `Times` and a preset in every set.
- **Swarms** (`EnvironmentLibrary/Swarms/<Name>`, client `EnvironmentHandler/Creatures/Swarm`): living things flown round
  the player, pooled on the client (`World.Visuals.Swarms`), nothing replicated. Rebuilt from UFG's
  `DynamicNight` fireflies.
  - **Where and when:** a layer's `Swarms` field, timed like `Visuals` (a zone's wins over the arena's). The
    Forest has `Swarms = { Night = { "Fireflies" } }`, so fireflies come out at night in the Forest only (Jae).
    A swarm with `ClearOnly` stays in under any weather.
  - **Fireflies** (`Swarms/Fireflies`, asset `FireFly` under `Storage.Particles.EnvironmentVFX`, place-only):
    - **Knots:** `Bunches` (5) of `BunchSize` (4–6) hung `SpawnNear`–`SpawnFar` (22–75 studs) out, over the
      ground or a lake's surface. They fade in, drift on noise, and are re-hung past `RecallDistance` (110).
    - **Never under water** (`Swarm/Place.Clear`). Measured over the Forest's big lake at night: 22 of 26 were, now 0 of 24.
    - **Passers-by:** `Travellers` (2) cross near the player and fade out.
    - **Glow:** each one's light opens only while it pulses (`EmitInterval`, `EmitTime`, `EmitRange` 2.5);
      the dust keeps `EmitIdle` of its brightness between pulses.
    - **Scatter:** any player within `ScatterDistance` (7) pushes them aside, on every client, so walking
      through a knot gives you away, like the grass. They settle back after.
    - **Cost:** one room query per firefly at spawn (things you'd stand on only, so grass and leaves don't
      block them), passers-by look ahead every 0.5 s, and every firefly is moved in one `BulkMoveTo`.
      `Detail` scales the counts down to `Least`.
  - **Measured** (Forest): none by day; at night 25 out, all visible, 2–9 glowing at once; rain sent them in,
    clearing it brought them back, and day faded them out within 5 s.
  - **A new swarm** is a module under `Swarms` (its own asset and numbers) and a name in a layer's `Swarms`.
- **Wildlife** (`EnvironmentLibrary/Wildlife/<Name>`, server `EnvironmentService/Wildlife`, client `EnvironmentHandler/Creatures/Wildlife`): small animated creatures, shared by everyone. Rebuilt from UFG's `WildlifeHandler`.
  - **Server runs them:** which wildlife is out (from the arena, the time of day and the weather), where groups are let go, where each flies and sits, and the swarms. It sends only changes through `EnvironmentService.WildlifeSync`: let go, fly to, chase, sit, gone. A joining client asks for the full list once.
  - **Clients draw them** (`World.Visuals.Wildlife`): each flies the same shared `EnvironmentLibrary.Flight` toward the same goals and seats, eases back onto the server's path when the two drift (`WildlifeSettle`, `WildlifeSnap`), and fades out past `Show` (160 studs). Measured gap to the server: about 1 stud, the size of the flutter.
  - **Where and when:** a layer's `Wildlife` field, timed like `Swarms`. The Forest has `Wildlife = { Day = { "Butterflies" } }`. `ClearOnly` sends them away in any weather. Only the arena's field counts; a zone's `Wildlife` is ignored, since zones are per player.
  - **Butterflies** (`Wildlife/Butterflies`): three species, `ButterflyOrchid` / `ButterflyMarigold` / `ButterflyKingfisher`. They're under `Storage.Models.Wildlife` (place-only) and share one rig, so `ButterflyFlying` and `ButterflyIdle` drive all three.
    - **Groups:** let go 3–6 at a time (`Group`) round one spot, `Groups` (2) kept round each player, `Cap` (48) in the server. Spots are `SpawnNear`–`SpawnFar` (35–80 studs) from players, near map foliage by tag (`Anchors`: `WindFoliage` 3, `WindGrass` 2, `WindTree` 1), and at most `Anywhere` (10%) away from it. A group with nobody within `Recall` (120) is gone.
    - **Flight:** they drift between spots within `Wander` of their group's spot, 1.5–5 studs over the ground (collidable ground only, so leaves and grass don't count), with a bob and weave.
    - **Perching:** every 4–10 s one looks for a seat. In order of preference:
      - a player's head or shoulder (25%);
      - the side of a nearby trunk (`Wood`, 35%);
      - the top of a nearby flower, bush, grass tuft or leaf;
      - anything flat.
    - **On a seat:** it never sits on the ground meshes (`Ground = { "Terrains" }`) and moves with whatever it sits on, landing included. It leaves after 4–12 s, or early if the seat moves faster than `Startle` (14 studs a second: walking keeps it, running doesn't) or someone else runs within `Shy`.
    - **Swarm** (`Swarm`, the anomaly): every 90–240 s there's a 40% chance a cloud of 18–28 gathers 40–55 studs ahead of a random player among the foliage. It chases at 20 studs a second, faster than a walk and slower than a sprint. Each butterfly settles on a spot on the player's head, torso, arms or legs, beats its wings 2.2× faster, and nibbles.
      - **Nibbling:** every second, 0.15 health per butterfly sitting, at most 3.
      - **Fighting it:** moving faster than 24 studs a second shakes 20% of them off per think, and each swing knocks half off. Shaken ones come back after 1.5–3 s. Swimming (`IsSwimming`) ends it.
      - **The end:** after 14–22 s, or night, weather, death or leaving, it scatters 30 studs and is gone after 4–7 s.
      - **Testing:** `swarm [player]` in Konsole (test mode) sends one at once (`EnvironmentService:Swarm(player)`).
  - **Measured** (Forest, by day, one player):
    - **Everyday:** 8 out in two groups.
    - **A swarm standing still:** 20–24 gathered, all settled within 3–4 s, and took 3 health a second, about 35 over a 14 s swarm.
    - **Shaking and swatting:** at 35 studs a second all 20 came off within 1.5 s and were back within about 2–3 s of stopping; one swing knocked 9 of 20 off.
    - **Night:** cleared the groups within 1.5 s.
  - **A new creature** is a module under `Wildlife` (models, clips, numbers) and a name in a layer's `Wildlife`.
- **Overlays** (`EnvironmentLibrary/Overlays/<Name>`, `EnvironmentHandler:Overlay(key, name?)`): a layer laid
  over arena, weather and zone while something holds it.
  - **Fields:** `Lighting` (a `Storage.Lighting` set, applied last), `Sounds` (one looped SoundLibrary path),
    `Muffle` (muffles every other sound group), `Fade`, `SoundIn` and `SoundOut` (seconds).
  - **Keys:** each holder has its own key, and `Overlay(key, nil)` lets go. `Underwater` is the first.
  - **Muffle** (`SoundService:Muffle(key, on, fade)`): an equaliser on every SoundGroup but those in
    `Config.Muffle.Clear` (the `Underwater` group). Sounds on no group aren't muffled.

### Breakable glass

Glass panes in the arenas shatter into pieces (Jae, 2026-12-17). Shards are rectangles laid in the glass, large and small, so no EditableMesh is needed.

- **Which glass** (`GlobalFunctions/World/Glass`, Jae: the map's separate panes all wear one MaterialVariant): when a map is built, `GlassService` tags `BreakableGlass` on every part whose `MaterialVariant` is in `Variants` (`glass2`) and whose thickness is at most `Flat` (5%) of its longest side.
  - **City:** 774 of its 857 glass parts (the box panes and flat door glass). The 81 thicker shaped meshes stay whole, and glass baked into a building's mesh can't break on its own.
  - **Material:** all 857 are real `Glass` now (Jae; they were Plastic). Transparency, colour and reflectance are kept, and `glass2` stays on them as the marker (no such variant exists, so it changes nothing visually).
- **What breaks it** (my calls):
  - **Projectiles** fly through glass on every machine (`ProjectileService.Params` leaves it out). When the server takes a shot (and a ricochet leg), `GlassService/Shots` walks its flight and breaks each pane it crosses at the moment it gets there, unless the shot hit someone first.
  - **Bodies:** one hitting a pane at `Body.Speed` (32 studs/s) or more breaks it: a ragdoll launch does, a sprint doesn't (`Bodies`, a server `Touched` per pane).
  - **Melee** doesn't break glass yet.
- **Breaking** (`GlassService/Break`): the pane is hidden and stops colliding and being hit.
  - **Long panes:** a box pane wider or taller than `Section` (14 studs) only loses 14 studs round the hit. Its leftovers stand as new panes that can break in turn.
  - **Clients:** `Shattered` sends every client the broken region, the hit, its velocity, a seed and the glass's look; `Broke` fires on the server.
  - **Reused maps:** a reused map has its glass put back.
- **Shards** (`System/GlassHandler`):
  - **Cut** (`Pattern`): the region is split again and again, at 30–70% along the longer side, until each piece is under `Small` (0.7 studs) at the hit, growing to `Large` (4.5) by `Reach` (9 studs) away, at most `Most` 70 pieces. `Diagonal` (45%) of them are cut corner to corner into two wedges for jagged edges. Every client cuts the same pattern from the seed.
  - **Thrown** (`Shards`): each starts exactly where it was in the pane.
    - **Motion:** it carries on with `Carry` (35%) of the hit's velocity, halving every `Falloff` (5) studs from the hit. It's pushed `Out` (4 studs/s) out of the frame, scattered `Spread` (6), and tumbles up to `Spin` (12 rad/s), all capped at `Most` (60 studs/s).
    - **Look:** made of `Material` (Glass) in the pane's colour, transparency and reflectance.
    - **Settling:** in the `Dropped` group, they lie on the ground but pass through bodies.
    - **Lifetime:** they last `Life` (3.5–5.5 s), fading over the last `Fade` (1 s).
    - **Limits:** only clients within `View` (300 studs) throw them, with at most `Live` (400) at once, oldest first.
  - **Sound** (`Sound`, Jae): `GlassBreakSfx` (`Storage.Sounds.Environment`, place-only; 3.4 s) plays once per pane, from the piece nearest the hit, so it falls with the glass.
    - **Pitch:** its playback speed is picked within `Pitch` (0.9–1.1) from the break's seed, so every client hears the same one.
    - **Measured:** playing on a shard at speed 1.039.
- **Konsole `glass`** (`glasstest`, `shatter`): breaks the nearest unbroken pane in front of you, within 80 studs, with a 45 studs/s hit along your view. `glass shoot` sends a Spear's flight along your view (nothing is drawn) to break whatever it crosses; `glass reset` puts all the glass back.
- **Measured** (City, a 19.2×12-stud window):
  - **Break:** 94–103 pieces (about 40 boxes and 60 wedges), small by the hit and growing outward.
  - **Fall:** they dropped about 120 studs to the street and settled (fastest 19 studs/s at 5 s), and all were gone by 6 s.
  - **Shot:** `glass shoot` broke it 0.11 s after firing from 9 studs.
  - **Body:** pushed into it at 18 studs/s it held; at 50 studs/s it broke.
- **Still to come:** VFX, and melee breaking glass.

### Doors

Doors swing open and shut, so players don't have to run through the glass and be heard (Jae, 2026-12-21).

- **Using one:** a prompt on the door itself, moving with it, "Open" or "Close" (`DoorService/Config.Prompt`, reach 8 studs, no hold).
  - **Double doors:** each leaf is its own door with its own prompt, so a player works the one nearest them (Jae; they used to open together).
  - **Direction:** it swings away from whoever opens it. With under `Least` (60°) of room that way it opens toward them, if there's more room there.
  - **Afterwards:** it stays as it's left. A reused map has its doors shut again.
  - **Who:** living tributes in reach who aren't stunned or morphed.
  - **Silent:** doors have no sound yet, and don't break glass.
- **Which doors** (`Libraries/DoorLibrary`): each module is a kind of door. When a map is built, `DoorService` turns every model that fits one into a door.
  - **`GlassDoor`:** the City's glass doors, 303 leaves, 59 pairs of them double doors. All of them have room to open 90° at least one way.
  - **Adding a kind:** a module with `Model`, `Has`, `Hinge` (`Toward` or `Away` a child), `Handle`, `Angle` and `Seconds`, plus an optional `Label`.
  - **Not doors:** the Forest's 10 `Door` models stand ajar in ruined houses with open walls. The Amphitheater has none.
- **The swing** (`GlobalFunctions/World/Doors`): the server writes a plan of server times as attributes, and every client draws it (`System/DoorHandler`).
  - The door starts `Lead` (0.12 s) after the prompt, so the hand gets there first, and takes 0.8 s. `Shove` (0.7) throws it into motion early and eases it to rest.
  - The server's own copy moves as the swing ends. Moving it at the start could flash the door open for a frame.
  - **Collision group `Swinging`:** a leaf passes through players and mobs as it swings, and is solid again once nobody is standing in it.
- **Hands on the door** (`Character/DoorPushHandler`; Jae: the swipe, mirrored, pushed out toward the door, then more dynamic):
  - **Which hand:** the one on the side of the door's handle.
  - **The reach** (`Arm`): the `HandSwipe` clip's, out to the side and then forward by 0.17 s, mirrored for the left arm.
  - **Push**, when the door goes away from the player: the hand goes with the handle and lets go once it's out of reach.
  - **Pull**, when the door ends up nearer the player: the hand reaches for it and is drawn in across the chest, as the swipe is.
  - **The body** (`Body`): the shoulder winds back, then drives in behind a push or draws back with a pull, with a lean. The torso also turns up to 40° toward a handle beside or behind the player.
  - **Legs stay planted:** the hips are turned back by as much as the torso turns.
  - **No clip:** the joints are posed after the animations (`Held` keeps what the clips wanted), so it aims at the real handle and plays over any weapon idle.
  - **Limits:** an arm reaches 45° across the body and 110° out to its side. `Bearing` follows a handle round behind the player without flipping sides.
  - **Gives way** to anything at `Action4`: attacks, rolls, recovery and pair scenes. The body is left alone while the swim has the root joint.
  - **Others see it** through `DoorService.Pushed`. The player opening the door starts at once.
- **Replaced:** the first version kept the arm pointed at the handle for 0.6 s whatever the door did. Shutting a far door looked like pointing at it (Jae: awkward).
- **Measured in play** (City, one client): opening from in front; shutting from in front, through the doorway, beyond the door and with it behind the player.
  - The nearest leaf's prompt shows at every spot along a double door.
  - The torso turns at most 7° between frames, and the arms, legs and torso go back to rest.
- **Not checked:** a second player's view, standing in the doorway as it shuts, and shooting a door mid-swing.

### Arena features

Each arena's own map functionality (Jae, 2026-12-17: every arena has its own, some reusable). Listed per arena, run on match events.

- **Who does what:**
  - **`EnvironmentLibrary/Arenas/<Arena>.Features`:** by name. Each has a `Kind`, the event it runs `On`, the `Path` to its instance under the map, and its kind's `Settings`.
  - **`World/FeatureService`** (server): runs them. Its `Kinds/<Kind>` modules are found by name, so a new behaviour (reusable, or one arena's own) is a new module with no change to the service.
  - **`System/FeatureHandler`** (client): starts each of its `Kinds/<Kind>` modules once, for kinds clients draw.
- **Match start** (`FeatureService:Start(arena)`, called by `loadmatch`; the round system later): once the arena's map is fully built (when the tributes are let off their platforms, or out of the opening scene), plus `Config.Delay` (0), every `On = "Start"` feature runs, then `Started` fires.
  - A map reused from an earlier match is put back first by each kind.
  - `Fire(arena, event)` runs any other event's features (round phases, nightfall), for what comes next.
- **`Gate`** (reusable): rises `Rise` studs over `Seconds`, eased, and fades out over the last `Fade` share of the rise.
  - **How it's shared:** the server writes the plan to attributes on the gate (`GlobalFunctions/World/Gates`, server times) and tags it `Gate`; every client draws the rise from that.
  - **When the rise ends** the server leaves it raised, `Transparency` 1 and `CanCollide` off, so late joiners and NPCs see the same.
  - **Reused maps:** it remembers each part's own transparency and collision (`GateShown`, `GateSolid`) and its shut pivot (`GateFrom`), and puts them back before opening again.
- **City:** `CageDoors` (`MAIN ARENA.MainCentreDetails.CageDoors`, one 276-stud mesh across the coliseum's entrances) is a `Gate`: `Rise` 16 (past its 14-stud height), `Seconds` 3, `Fade` 0.35.
  - **Measured** (on the City in Workspace, with the gate run by hand): the server ended it 16.0 studs up, invisible and not solid; a client drew it rising smoothly over 3 s, fading from 65% of the way, and re-running put it back down first. The full `loadmatch city` path is untested until the City is back in `ServerStorage.Maps.Arenas`.

### Arena border

A spherical shell of glowing hexagon cells round the arena (Jae, 2026-12-16). It keeps everyone inside, stops projectiles and can close in to cull a late game.

- **Who does what:**
  - **`GlobalFunctions/World/Border`** (shared): the plan, read from Workspace attributes (`Border`, `BorderCentre`, `BorderCentreTo`, `BorderFrom`, `BorderTo`, `BorderStart`, `BorderFinish`). It works out the centre and radius at any server time (`At`), how far a point is inside (`Gap`), where a segment crosses the shell (`Crossing`), and fires a local `Struck` for pulses.
  - **`World/BorderService`** (server): raises, shrinks and lowers the shell, and enforces it.
  - **`System/BorderHandler`** (client): draws it.
- **Only once an arena is established** (Jae: "unless the arena is established, the border isn't enabled"): a map merely built (the starting arena at play start) has no border, so the lobby baseplate is free to test on.
  - **Establishing:** a match starting calls `BorderService:Establish(arena)`; today that's `loadmatch` (`TestService:LoadMatch`), later the round system. As soon as that arena's map stands (now, or when MapService anchors, reuses or finishes building it), the shell is centred on the start platforms' middle at the arena's `Border.Radius` (`EnvironmentLibrary/Arenas/<Arena>`). An arena without `Border` has none.
  - **Closing:** `BorderService:Close()` takes it down, and so does another arena being set (`ArenaChanged`).
  - **Commands are the exception** (Jae): `border` and `bordertest` raise a shell anywhere, established or not.
  - **No stale plan:** the server clears the Workspace attributes when it starts, so a shell saved into the place can't linger.
- **Out of the arena is left alone** (`Border.Config.Escape`, 12 studs): a body more than `Escape` outside isn't struck, isn't stopped by its own client and doesn't light the cells (a lobby spawn 3,433 studs outside stayed untouched with Forest's shell up).
  - **No escaping by teleport:** the server keeps each character's last spot at least `Contact.Safe` (2) studs inside `Reach`. If one that was inside turns up past `Escape` (a teleport or fling past the wall), it's put back there and struck (measured: a tribute teleported 100 studs out was back inside and down 10).
  - A system that moves a living player out of the arena on purpose has to close the border first, or the player is pulled back. Respawns are fresh characters with no history, so they're fine.
  - **Forest:** 2100 (the clock zones reach 2,076 studs from the platforms' middle; 99.5% of the map's parts are within 1,856).
  - **Amphitheater:** 330 (98% of its parts are within 306).
  - **City:** 745, just inside the city's boundary wall (its inner face is 748–780 out); 95% of its parts are within 736.
- **Closing it (left for the round system):** `BorderService:Shrink(radius, seconds, centre?)` moves the shell from where it is now to the new radius (and centre) over the seconds. `Raise(centre, radius)` sets it still; `Lower()` takes it down; `At()` and `Gap(point)` read it; `Changed` fires on each. The round system will call `Shrink` phase by phase; nothing does yet.
- **Solid from inside** (`BorderService/Contact`, Jae): every `Poll` (0.1 s), a player whose root is within `Reach` (3) studs of the shell:
  - takes `Damage` 10 (`Outside` 20 if wholly outside);
  - is thrown back toward the centre and ragdolled (Jae), once per `Cooldown` (0.8 s), through `CombatService:ApplyFinisher` with `Launch` as the finisher: `ragdoll` 1.2 s, `speed` 36 back and `lift` 18 up, `spin` 180, and `recovery` 0.4 s of hit immunity after getting up. A body that can't be ragdolled gets `IsStunned` for `Stun` 0.3 s and the old `KnockbackService` push (`Knock`) instead;
  - pulses the shell for every client at the contact point (`Pulse` remote), and `Touched` fires.
  - A closing shell keeps throwing anyone it reaches inward and hurting them.
  - **Measured:** a body put 2 studs inside a 40-stud shell took 10, was ragdolled for 1.2 s and landed 26 studs inward (the old knockback moved it 7.5).
  - **Not yet:** mobs (Jae: later).
  - **Later (Jae):** VFX for a victim hitting the shell: it electrocutes and burns them. Then holding someone against the shell (a chokehold at the border, for example) electrocutes and burns them over time. `Touched` (character, point) is the hook for both.
- **Projectiles** stop at the shell on every machine (`ProjectileService.Border`, checked in the client flight loop and in `LandingService/Flight`), and each client pulses the shell where its copy of the flight reached it.
  - **Arrows** are lost at the shell: no drop is left.
  - **Thrown weapons ricochet** (`RangedService/Ricochet`, Jae's nod to the films): when the server registers a throw that reaches the shell before anything solid, it skips the normal landing.
    - At the moment it reaches the shell, a new leg starts `Inset` (0.5) studs inside, at the throw's own speed, aimed (leading and arcing) at the living character inside the shell nearest the thrower within `Range` (250). With nobody, it glances off like a mirror.
    - The leg is sent to every client as a shot with no shooter. The server steps it against bodies itself and lands hits through `RangedService:Strike`, credited to the thrower, who can't be hit by their own throw.
    - The weapon's drop goes with the leg, so it ends up beside whoever it hit or where it lands. The leg stops at the shell too.
    - A throw that hits someone before the shell isn't turned. Hits reported along a path through the shell are refused.
    - **Measured:** a spear thrown at a 40-stud shell turned back and hit a Dummy for 18, and dropped beside it, 18.9 studs inside.
- **Drawing it** (`BorderHandler`; tuning in its `Config`):
  - **Near the player** (`Reveal`, Jae: the closest cells brightest): cells round the shell's nearest point fade in from `Far` (60) to `Near` (6) studs away. Across the shell they're brightest at the player's nearest point and dim as `(1 − distance / Reach) ^ Falloff` (`Reach` 42, `Falloff` 1.8). **Measured:** outline opacity 0.64 at the nearest cells in a band, a median of 0.10, and 0.02 at the edge.
  - **At rest** (`Line`, `Idle`; Jae, twice: more transparent, a more obvious idle): at the player's nearest point the outline sits at `Line.Edge` 0.25 and the fill at `Fill` 0.03.
    - Soft bands of brighter, hotter cells rise up the shell (`Speed` 5 studs/s, every `Spacing` 22 studs, `Width` 4.5), each adding `Idle.Edge` 0.6, `Fill` 0.18 and `Heat` 0.65.
    - A faint cell-to-cell shimmer (`Shimmer` 0.15) sits under the bands.
  - **Closing in** (`Film`, Jae: "the cells near the player will look similar to the pulse"): the cells round anyone getting close to the shell glow the way a strike does.
    - **Look:** a fill glow (`Fill` 0.85, `Edge` 0.3) turning `Heat` 1 toward `Line.Hot`, ring by ring from their nearest point out to `Rings` 3, dimming by `Taper` 0.8 with no hard edge.
    - **Build-up:** it starts at `Gap` 14 studs from the shell and is full at `Near` 3, where the server strikes a body (`Contact.Reach`). It builds by `Curve` 1.6, so it climbs fastest at the end.
    - **Breathing:** `Throb` 0.25 of it breathes in and out at `Rate` 5.
    - Other players near the shell set it glowing too (`Others`).
    - **Measured** (nearest cell's fill): 0.10 at 12 studs, 0.44 at 8, 0.66 at 5, 1.00 at 3.3; three rings out 0.36 at 3.3.
  - **Strikes** (`Impact`; Jae: flat, built into the grid, exaggerated as it travels): the struck cell fills fully for `FlashLife` 0.2 s. Then whole cells glow ring by ring outward (`Speed` 28 studs/s, `Width` 0.85 rings, so it reads as an expanding ring, out to `Rings` 6). The glow is mostly fill (`Fill` 0.9), with only `Edge` 0.3 on the outline, so it sits inside the hexagons (Jae: "more visible, expanding outwards").
    - **Dimming:** the front dims as it goes (`fade ^ Hold`, `Hold` 0.6, over `Life` 1.1 s). Jae found 9 rings over 1.3 s too far and 4 too short; it stops at 6.
    - **No hard edge** (Jae: it cut out abruptly at its last ring): each ring is dimmed by `(1 − ring / (Rings + 1)) ^ Taper` (`Taper` 0.7; Jae wanted it more visible farther out), reaching nothing just past `Rings`.
    - **No swelling:** an earlier ripple grew the passing cells, and their outlines overlapped their neighbours' (Jae), so cells keep their size. **Measured:** brightest fill per ring 0.92, 0.79, 0.68, 0.55, 0.43, 0.26, 0.14 (ring 6 at 0.94 s), then the resting level.
    - Strikes within `View` 450 studs of the camera are drawn even when the player is far from the shell.
    - Astra's ring and flash flipbooks were tried first and dropped (Jae: "absolutely horrible").
  - **Breaches** (`Breach`, Jae: the retrieval helicopter emerging): the same ripple in a softer key, with the same fields as `Impact`. Anything that passes through the shell pulses it with cause `Breach`.
    - **Look:** instead of a flash, the cells round the crossing swell in over `Swell` (0.35 s) out to `Core` 2 rings and stay lit for `FlashLife` (1.4 s) while it passes through. One wide, faint ring (`Width` 1.6) drifts out at `Speed` 13 studs/s to `Rings` 8 over `Life` 2.6 s. Mostly fill (`Fill` 0.55, `Edge` 0.2), scaled by the pulse's strength (0.6 from the helicopter).
    - **Seen from far off:** drawn within `View` (3,000 studs) of the camera, so the far side of the arena still gets it; there its cells should blur into one soft patch (not yet checked from that far; at 1,200 nothing was drawn from the middle of Forest).
    - Strikes and breaches share `Impact.Max`; each strike carries its `Style`, and `Glow.Impact` returns its outline, fill and heat already weighted.
  - **Cells** are flat-top hexagons (`Cell` 2.67 studs to a corner; Jae had the first 4 scaled down 1.5×) on an azimuth/elevation grid at the radius the current move started from, so they scale with a shrinking shell and re-tile when the next move starts. Nothing is drawn past `Pole` 75° (the dome's top). At most `MaxCells` 700 (217 lit standing 12 studs from the shell, about 64 fps in Studio), pooled on one `BorderShell` part in `World.Visuals`.
  - **Each cell is two textured quads** laid flat on the shell (a `Beam` with `FaceCamera` off between attachments at the cell's top and bottom, its width along the shell's east): Astra's `Edge` outline over the `Fill`, tinted from `Line.Color` toward `Line.Hot` by the bands and strikes.
    - The quads are sized by `Art` (the hexagon spans 90.6% of the images' width and 78.5% of their height), so neighbours meet exactly. Each draws its whole outline, so shared edges glow from both sides.
    - **`TextureSpeed` must be 0:** it defaults to 1, which scrolls the texture along the beam and splits the hexagon in two.
  - **Textures** (`Config.Textures`, image ids resolved from Jae's decals; files in `assets/vfx/hex-shield`): `Edge` and `Fill` are in use and preloaded when the handler starts. `Ring`, `Flash`, `Shimmer` and `Grid` are listed but unused.
- **The wall on the player's own client** (`BorderHandler/Wall`, Jae: "I often walk through the border before the impact is detected"):
  - **Why:** the server only sees a player's position after their ping and checks every 0.1 s, so at a sprint they were through before it reacted.
  - **Each physics step** (`PreSimulation`), the player's own client checks their root. Within `Margin` (1.5) studs of the shell, it strips any outward speed and puts the root back at `Margin`. Up to `Catch` (8) studs outside, it pulls the root back in; farther out is left to the server.
  - **It strikes the shell on that client at once,** every `Every` (0.6 s) while leaning on it. The server's strike for the same touch (within `Match` 8 studs and `MatchTime` 0.8 s) isn't shown again.
  - `Margin` sits inside the server's `Contact.Reach` (3), so the server still sees the touch and knocks and hurts the player as before.
  - **Measured:** driven outward at 28 studs/s (faster than a sprint) for 1.5 s, the root never got closer than 1.45 studs inside. The server still struck it (−10) and knocked it back to 7.1 studs inside.
- **Testing it** (`bordertest`, Jae): sets up everything round you. Settings in `KonsoleService.Settings.BorderTest`.
  - **Plain `bordertest [radius]`:** raises a 40-stud shell with you 12 studs from its wall, facing it. It also puts a `Dummy` inside beside you (a ricochet target) and gives you a Spear.
  - **`bordertest pulse [count]`:** plays pulses (5 by default) on the shell in front of you.
  - **`bordertest shrink [seconds]`:** closes it to 15 studs over 8 s, so it reaches you.
  - **`bordertest off`:** takes the shell and the test Dummy away.
  - **Measured:** the setup put the Dummy 11.7 studs from the caller; a 3 s shrink hit them three times (100 → 70) while knocking them in.
- **Console:** `border` says where it is and how far inside you are; `border here <radius>` raises one round you; `border raise <radius>` resizes it in place; `border shrink <radius> [seconds]` closes it; `border off` takes it down. `debug on` prints each ricochet's turn.

### Disasters

During a match, a disaster strikes one sector of the arena's clock at a time. The Forest has the first one, a wildfire. An arena without `Disasters` in its entry has none.

- **Who does what:**
  - **`GlobalFunctions/World/Disaster`** (shared): the plan, written once per disaster to Workspace attributes in server times. `Current` reads it, and `Sweep.Arrives` gives the time the front reaches any point. The server's damage, the clients' drawing and the mobs' escape all read that one function.
  - **`World/DisasterService`** (server): picks the sector and the kind, plans it, runs it and ends it.
  - **`System/DisasterHandler`** (client): draws it. Whoever joins half way through sees the same thing.
- **Adding one** takes three modules with the same name, and a line in the arena's `Pool`:
  - `EnvironmentLibrary/Disasters/<Kind>`: its numbers.
  - `DisasterService/Kinds/<Kind>`: what it does.
  - `DisasterHandler/Kinds/<Kind>`: what it looks and sounds like (`Step`, `End`).
- **When and where** (`Disasters` in `EnvironmentLibrary/Arenas/<Arena>`):
  - The first comes 120–150 s into a match, and the next 100–160 s after one ends.
  - **Round the clock in order** (Jae): a match opens on any sector, then each strike is the next one clockwise seen from above, with or without tributes there. The zones are numbered anticlockwise, so that is `Turn = -1`: 6, 5, 4 and so on. One that can't strike yet (rain, a closing border) is waited for, not skipped.
  - It starts 80 studs behind the outermost tribute there, about 4 seconds away. It stays inside the border and stops 440 studs from the centre.
- **The wildfire:**
  - **No warning** (Jae): keeping count of the clock is the warning. Fire, smoke and sound all start at once (`Warn = 0`; another kind can have one).
  - **Speed:** 18 studs a second, faster than a walk and slower than a sprint. Outrun it, cross to the next sector, or get into water.
  - **In it:** a tribute who stands still dies in about 6 s. One who sprints straight through lost 16 health (measured).
  - **Ground:** each spot burns for 3.2 s. Grass and bushes burn away and canopy blackens for the rest of the match (`FireService:Char`); a rebuilt or reused map gets them back.
  - **Rain** stops it, and it never starts in a weather that `Douses` (`Dry`).
- **How it is drawn** (`Kinds/Wildfire`): fixed cells on the ground catch as the front reaches them and burn out where they stand, so nothing slides along the ground.
  - **Layers:** `Flames` near the camera, `Haze` (sparks and close smoke, one for every few flames), `Far` for a distance, and `Pall`, the smoke seen from the arena's middle.
  - **Cost:** 2.5 ms a frame at its worst, from a fixed camera in Studio; it was 3.8 ms with more, smaller patches. Draw calls peak at 481, from 812. `Most` in each layer is what it costs.
  - **`Glow`:** 4 lights last as long as the front and follow it. Lights tied to the cells flashed on and off.
- **Sound** (`Roar`): `Fire.Start` plays once as it starts, and `Fire.Roar` and `Fire.Crackle` swell in under it over 9 s (Jae asked for the start into the charge). `Roar` is a placeholder, Gon's scissors charge.
- **Mobs** (`Brain/Branches/Shared/Evacuate`): they run for the nearer side of the sector, wait until it has passed their home, then go back.
- **`FireService:Field(fn)`** gives the fire's contact damage another source: any function that says whether a point is in flames.
- **Test it:** `disaster Wildfire here`, in test mode. `disaster` alone says which sector is next, and when.
- **Not measured:** the server's cost, two players, phones.

### Arena opening

Each tribute stands in a `TributeRoom` below the arena. The glass closes round them and a piston lifts their platform up into it, all in first person.

- **Who does what:**
  - **`GlobalFunctions/World/Opening`:** the scene's config (part paths, times, ease) and its motion, worked out the same way by the server and every client.
  - **`World/OpeningService`** (server): gives each player a room, holds them, runs the rooms together and lets everyone go.
  - **`System/OpeningHandler`** (client): draws the rooms, stands every tribute on their platform and holds your camera in first person.
- **A room** is any model named `TributeRoom` in Workspace. It needs:
  - `RoomBody.GlassOpen` and `RoomBody.GlassClose`: the glass swings round the tube from one to the other.
  - `Platform.Platform` and `Platform.PlatformEndPosition`: where the platform starts and stops.
  - `RoomBody.Piston`: grows along its X axis by exactly the platform's rise.
  - `PlacementExample` (optional): a rig marking where the tribute stands and faces. It's removed in play. Without it, they stand in the middle facing the closed glass.
- **Order:** `Wait` 3 s, `Close` 1.8 s, `Seal` 1.2 s, `Rise` 14 s, then the reveal. `Wait` is in `OpeningService/Config`, the rest in `Opening/Config`.
- **Reveal** (Jae: slower and more cinematic; `Opening/Config.Reveal`): the pull-back from first person at the top.
  - `Delay` 0.8 s in first person on the Cornucopia, then a `Time` 6 s shot: the camera lifts `Lift` (2.4) studs over the head, glides back to the player's own zoom and comes to rest slowly.
  - On the way it leans down `Tilt` (9°) and widens by `Fov` (8°), which is gone again by the end.
  - Players are let go `Free` (5.6) s after reaching the top, as the shot settles.
  - **Measured:** 5.7 studs a second at its fastest. The lift keeps the camera from passing through the head, bow and quiver.
- **Held** (`StatusLibrary.InOpening`): no walking, jumping, dodging, combat or placing, and nothing can hit them. Looking round is free; the view starts on the glass.
- **First person** is `CameraHandler:HoldFirstPerson(key, held)`, which any scene can use. Letting go pulls the camera back out to where it was over 1 s, or by the shot passed as a third argument (`{ Time, Tilt?, Fov?, Lift? }`). ShiftLock's shoulder offset comes in along with it.
- **In a match** (`loadmatch`, `TestService/Match`): each player gets the room of the platform the lineup gave them.
  - They're gathered as soon as the platforms stand, and wait there while the rest of the map builds. The scene begins once it's built.
  - Every room rises together, empty ones too.
  - Match-start features run when the scene ends, or is stopped. An arena without rooms (the City) starts as before.
- **A built map's platforms start up,** so the arena is whole when no scene plays (`map forest`).
- **Forest rooms** (place-only): each of the 12 `Main.Platforms.Platform` models holds `SpawnPosition` and a `TributeRoom`. Keep the models' order and pivots; the first one lines the map up. The old rooms are in `ServerStorage.Archive`.
- **No water in the scene** (`Water.Dry`, Jae): the Forest's tubes rise through its lake, so under `Water/Config.DryStatuses` there's no swim, splash, crest, spray or underwater view.
- **Nothing in the tubes** (Jae):
  - **Sand:** the Forest's seabed slab has a hole cut at each tube (radius 4.8, inside the tube's wall). The uncut slab is in `ServerStorage.Archive`.
  - **Lake:** the drawn surface is hidden from a rider (`WaterHandler:HideSurface(key, hidden)`) until their eyes reach the rim, `Opening/Config.Rim` studs from the top. By then the platform covers it. It stays drawn at 0.5% meanwhile, so its textures are loaded when it appears (see `HiddenVeil`).
- **Facing the Cornucopia** (Jae): each Forest room is turned so its closed glass is in line with it, so the body and the starting view face it. Looking round is free, but from `Face` (26) studs below the top the view turns back, and it's there by the rim. It stays there until the reveal starts.
- **For the round system:** `OpeningService:Gather(players, { Root = map, At = platforms })` seats them and `Begin()` runs it; `Play` does both. Without `At`, players fill the rooms in `Order` attribute order (else by X, then Z). `Risen(players)` fires at the top, `Finished(players)` on release, and `Stopped` if it's cut short.
- **Testing it:** `opening` plays it for you, `opening all` for everyone (one per room), `opening 5` with a 5 s rise. It uses the built arena's rooms first, else the one in Workspace. `opening stop` ends it: in an arena you're left on your raised platform, in the Workspace room you go back to where you were.
- **Measured** (one client, 6 s rise, walk input held on): the feet stayed within 0.005 studs of the platform and the piston within 0.006 on every drawn frame, with no sideways drift. In the Forest (`loadmatch forest`, 14 s rise): no drift over the whole ride, all 12 platforms ended exactly at the top, and 348 frames with the camera inside the lake drew no water effect.

### Water and swimming

Ported from UFG's swim, `WaterRender/Wade` and `WaterRender/Underwater`. Water is any part tagged `Water`:
the part is the volume, its top face is the surface.

- **Ragdolls float** (`RagdollService.Settings.Float`). Water parts don't collide, so a ragdoll used to sink to the bed. RagdollR6's simulator now calls `Simulator.onForces` every frame after its air step, wherever the body is simulated (the owner's client for a player, the server for NPCs). `RagdollService` gives every submerged part an impulse up of `Buoyancy` × gravity, scaled by how far under it is (`Band`), and takes `Drag` of its speed per second.
  - **Measured** (32-stud drop into the Forest's deep lake): before, it sank. With 1.6 / 6 it plunged 4.8 studs and shot 3.7 studs out again. The chosen 1.2 / 10 plunges about 5, peaks about 1 stud (torso centre) above the surface, then floats with the torso at the surface. When the ragdoll ends, the swim takes over.

- **`GlobalFunctions.Water`:** `At(point, slack)` returns the surface height, the part and the depth
  (negative above the surface). A Cylinder whose axis stands upright is a round pool, so the Forest's lakes
  are tested as circles. Box tests only, with one ray for a point under the part.
  - **The water reaches its bed,** even where the part stops short of it (`Config.Bed`). Under a part, one ray looks for the first solid thing below the water; whatever lies above that is wet, down to 16 studs.
    - **Why:** over a third of the big lake's bed lies 1 to 7 studs under its part. Anything asked there read as dry land, so fireflies hung on the bed, the wind lifted its sand, and a diver fell out of the swim.
    - **Measured:** all 2428 open-water spots now read wet, and 1 of 1611 on land.
  - **`Bed(point, reach)`** gives the first solid part of the map straight down.
  - **On stylized water** (client): where a `StylizedWater` body covers the part, the surface is the drawn wave
    height (`StylizedWater.SurfaceAt`), and the part counts up to the crest. So swimming, limbs, wading,
    splashes, ripples and the underwater camera all follow the waves. The server has no bodies and stays flat.
    - Measured in the Forest lake: a floating swimmer rose and fell with the swell, about 0.35 studs under it,
      and a fall from 17 studs entered the swim as before. `At` costs about 5 µs either way.
    - Storm `Slosh` still tilts the `Water` part, but a stylized surface doesn't tilt, so swimmers on it follow
      the waves they see instead.
- **SwimHandler** (`Controllers/Character/SwimHandler`, client): the swim starts when the water is 0.5 studs
  over the root and the floor is out of standing reach. It ends when the shore lifts the body out.
  - **Body:** PlatformStanding (enabled only for the swim, since spawn disables it against flings), plus three
    constraints: `SwimVelocity`, `SwimFacing` and `SwimFloat`.
  - **Surface:** the float was set for opaque water, when it alone decided how much of the swimmer showed (UFG's
    1.3 hid all but half the head). The Forest lakes are see-through since 2026-12-22, so the body shows under it. The float settles about 0.25 higher than it aims.
    - **Treading:** aims at `FloatDepth` (0.6); the root sits 0.33 under, with the head and shoulders out.
    - **Swimming forward:** blends to `FloatStroke` (0) at the cruise pace, because the crawl clip lays the
      body flat. The root rides 0.27 over the water, with the head and back out.
    - **No forward pitch:** at the surface the lean doesn't pitch the body toward a downward look
      (`SurfacePitchDown` 0). It still turns and banks, and diving keeps the full pitch. Looking 40° down
      used to sink the head a stud.
    - It moves level. The root `Wake` keeps only its sound (`WakeParticles` false); the spray comes from
      `WaterHandler/Limbs`.
  - **Sprint** works in the water: Shift swims at `SurfaceSprint` / `DivingSprint` (11 against 7), and the
    strokes play faster, since their rate is read against the cruise pace (up to `StrokeRateMax`, 1.4×). The
    land sprint clip is suppressed while swimming.
  - **Diving:** steers with the camera, pitch included, and is braked above the floor. `E` plunges from the
    surface.
  - **Every dive stops at one depth** (`Entry`): the E plunge and a fall from any height come to rest with
    6.6 studs of water over the root, E's own depth. Descent is held under `sqrt(2 × Brake × studs left)`, so
    a fast fall slows into it. Steering takes over at once.
    - **Measured:** E 6.7–6.8; falls from 12, 32 and 60 studs all 6.6 (before: 19.5, 27 and 35.4, still
      sinking). The dive leap keeps its own shallow dip.
    - **No end-lag** (`HoldBreak.Dive` / `Dive2`, 0.2 s): moving ends a dive's hold, so the swim takes over once the plunge's push is done. Measured: 0.43 s moving, against the whole 2.2 s clip without input. `Space` under water while swimming forward is a boost stroke that widens the lens through
    `CameraHandler:HoldFov`.
  - **Sprint:** `SurfaceSprint` and `DivingSprint` 15 (were 11), and `StrokeRateMax` 1.9 (was 1.4), so the sprint strokes at 1.9×. Measured: 7 studs/s swimming at 1×, 15 sprinting at 1.9×.
  - **Treading ripples** (`Visuals/Tread`, `Tread` config): at the surface with no input, each time the idle clip passes `At`, each hand lays a directional `Wade` ripple that drifts at `Drift` (2.5 studs a second, the `Ripples` `Drift` option).
    - **Where:** the hands touch down 2 studs in front of the chest at 0.15 s, push out and back under the surface to 2.2 out and 1.4 ahead by 0.45 s, then skim on to the sides. `At` is 0.45, the end of that push (Jae: at 0.15 the sheets sat too far forward).
    - **Which way:** the sheet faces and drifts the way the hand is moving at that frame (measured: out and back at about 45°), read from the hand's last-frame motion in the swimmer's level frame; under `MinSweep` it faces straight out to its side.
    - **Attached:** the ripples are attached to the swimmer (`Attach`), so turning or drifting carries them along.
  - **Jumping out:** `Space` at the surface ends the swim and launches straight up at `LeapSpeed` (50, the
    normal jump). No swim starts again while the body is still rising (`LeapGrace`). A key held toward a
    bank catches its ledge, since the climb takes hold of anything in reach once the swim has ended.
  - **Dive leap** (`Leap.luau`, `DiveLeap`): `Space` while sprinting at the surface, in any direction,
    leaps out of the water along the input, facing it, and back in, with the sprint jump's afterimages
    (README "Movement afterimages").
    - **Height:** `Rise` 56 (was 50) clears about 8 studs over a 20-stud arc; the root peaked 7.6–7.7 studs over the surface in play.
    - **Back in:** moving `Under.Break` (0.15 s) after re-entry ends the shallow dip at the surface (`_surfaceDolphin`), so the swimmer stays up and can leap again at once (measured: deepest 1.6–1.7 studs, back to surface mode after 0.15 s, a second leap straight after). Without input the 1 s dip plays out and surfaces as before.
    - **Water or land** (`Arc.luau`, `Arc` config): before take-off the path is swept (root and feet, every
      0.05 s) to see whether it comes down in water deep enough to dive (`DiveRoom`) or on ground.
      - **Water:** the dive leap below.
      - **Ground or shallow water:** the land sprint jump instead (`Jumping` state, `sprintjump` clip, the run
        jump's lift). From 12 studs out it lands on top of a 6-stud rock.
      - **Bank right ahead** (the swim's wall check): straight up on the sprint jump. Pressed against the wall
        it only rises about 3 studs; the ledge climb is still what gets a swimmer up a wall.
      - **Mid-air:** the path is re-read every `Recheck` (0.05 s). A dive leap steered toward land drops the
        dive clip for the land fall.
      - **Roll** (now `RollHandler`, README "Rolls"): a land leap calls `RollHandler:Arm(heading)`, and
        touching ground rolls out of it, in place of the light landing. `IsLandRolling` is held from take-off,
        and LandComponent skips its landing under it.
        - **Clip:** the dodge's `DiveForward` stands in (`RollHandler` `Animation`), from 0.06 s at 1.3×. It's a full
          forward roll: the torso turns about 370° in 0.4 s, then comes up.
        - **Motion:** a horizontal `LinearVelocity` carries the landing speed (at least `MinSpeed` 14) and eases
          it to `ExitSpeed` 12 over the clip (`MaxTime` 0.9). The walk or sprint takes over after.
        - **Measured** off the bank at z −5078: 0.72 s, 35 → 12 studs a second, about 17 studs, the same with
          input held or released.
        - It ends early on a swim, a refusal (ragdoll, pair scene) or death. Swap the clip by changing
          `RollHandler` `Animation`.
        - **Facing is locked** from take-off to the end of the roll: `NoRotate` (source `LandRoll`) keeps
          shift lock off the body, which is faced along its path every frame with AutoRotate off. A rigid
          `AlignOrientation` holds it through the roll (the torso rolling over the ground turned the body up
          to 27° in a physics step). **Measured** with the camera side-on: 0° off in the air and the roll,
          15.3 studs rolled.
    - **Arc:** 35 forward and 50 up; about 0.52 s in the air, 6.5 studs high and 17 long.
    - **Clip:** `SwimDive2` from 0.1 s, past the crouch, with the speed set from the airtime so it reaches
      0.6 (rolled head-down, hands leading) as the body meets the water. `SwimDive` isn't used: under water
      it rolls on into a front somersault.
    - **Tilt:** each frame the swim lean pitches the root joint so the body points along the flight path. It
      compares the clip's own pose with the velocity, forward up to `MaxTilt` and back up to `BackTilt`.
      Measured within 3–12° of the path through the flight, and 146° against 145° at entry.
    - **Re-entry** (`Under`): a splash and dive rings, then a shallow dip in Diving mode. The fall speed
      carried in is capped at `EntrySink` (10), then the body goes down and back up on a cosine (`DipSpeed` 4
      over `Duration` 1 s), and `Brake` bleeds off the entry speed. The clip plays on through its under-water
      pull-up (to `ClipEnd` 1.9), and the path tilt stays on.
      - It surfaces straight into the crawl, with no resurface hold.
      - **Measured:** 2.9–3.0 studs deep (it was 6.5), back up about 1.6 s after take-off.
      - With no room to dive (`DiveRoom`), it lands at the surface instead. A leap that lands on ground
        ends the flight.
    - **Tilt maths:** the clip's angle is read on the side nearest the target, so a pose past head-down can't
      flip the correction.
    - It began as an accident: the sprint's 35 walk speed steering the plain jump in the air.
  - **Diving on its own** needs a big drop or a run (Jae, 12-10): a fall dives only when it meets the water
    faster than `PlungeSpeed` (108, about a 30-stud drop; 60 dived from 9 studs). After a sprint jump
    (`RunStatus` `IsRunJumping` still held) `RunPlungeSpeed` (20) is enough, so running into deep water
    dives. **Measured:** falls of 12 and 20 studs swim at the surface, 35 dives; a running jump off the bank
    dives. The arc reads the run jump's lift (`_gravity`, from VectorForces on the root), so the dive clip
    is still timed to the entry.
  - **A fall into deep water** starts the dive clip in the air, so the body enters on the plunge frames.
    - **Lead:** the root meets the water `DiveLead` (0.65) s into the clip. Both clips wind up for 0.3 s,
      roll head-down by 0.5, and hold head-down with the hands leading through about 0.9.
    - **Short falls:** a fall that reaches the water sooner starts the clip part-way in, so entry still
      lands at 0.65.
    - **The path decides:** the fall is swept the same way as the leap, sideways speed included. The clip
      drops the moment the feet touch ground or the path stops ending in deep water. A fall steered onto a
      rock dropped it 0.02 s after the turn and landed on the land clips.
    - **Measured:** drops of 12, 20, 32 and 60 studs all entered at 0.66–0.67 s, with the torso 169°
      head-down.
  - **Resurfacing** holds the body for `HoldBreak.Resurface` (0.2 s). After that, movement input ends the
    hold and the clip fades under the strokes; with no input the whole 1.25 s clip plays. Swimming resumes
    by about 0.3 s, where it used to wait out the whole clip. Add a role to `HoldBreak` to make other
    one-shots breakable.
  - **Strokes:** the four directional clips blend on a `GlobalFunctions.GradientBand` ring by heading. The
    surface swaps forward for `SwimForwardSurface`.
    - **Phase per clip** (`StrokePhases`): where each clip sits in its own cycle against the ring.
    - **Why:** a diagonal blends two clips. In step, a side stroke against a forward one snapped an arm
      60–145° in a single frame. Forward-left snapped the right arm 60° at the surface and 62° diving.
    - **Measured:** each pair's clean offset range was swept, and the phases sit at least 0.10 inside every
      one. Now forward-left peaks at 8.3° a frame at the surface and 11.3° diving, the same as straight ahead.
    - **Re-sweep** if a clip is replaced. Anything against `SwimBackward` is clean at every offset.
  - **Lean:** the root joint leans toward the camera and banks into turns, written last in the render step.
    It claims `RootJointOwner`, and `LeanComponent` stands aside while it's set.
  - **Statuses:** `IsSwimming` (walk and jump 0; refuses the dodge dive and crouch) and `NoRotate`.
    `IsRagdolled` or `InPairScene` stops a swim.
  - **No combat in the water:** `IsSwimming` is in `StatusLibrary.CombatLock`, read by
    `StatusService:IsCombatLocked`.
    - `CombatHandler:CanBeginBranch` refuses every branch: light, heavy, push, tackle and ranged.
    - Blocking refuses, and the ranged `CancelOn` drops any aim or draw.
    - Entering the water interrupts whatever was swinging and lowers a raised block.
    - The weapon idle and strafe walk clips stand down while swimming.
    - It's a client gate. The server doesn't see `IsSwimming`.
    - Add a status to `CombatLock` to gate combat the same way.
  - **Seen by everyone:** `Movement.SwimBody` (bubbles and trails on the limbs while diving),
    `Movement.WaterSplash` (spray, sound, the `Entry` sheet and its splash; the kit's own flat ripple and splash emitters are skipped)
    and `Movement.DiveSplash` (droplets; its BasePart rings are gone) go out through `EffectService`.
  - **Splash pitch** (Jae, 2026-12-25): every `WaterSplash` draws its own speed, 0.86–1.16 times the sender's `Pitch` (`Config.Stray`). That covers bodies, arrows, thrown weapons and turret rounds. The swim and wade loops stray 0.92–1.08 each time they start.
- **Splashes** (`GlobalFunctions.Splashes`, client): the water thrown up over the ripple, as a crown of painted sheets. `Splashes.Emit(kind, at, scale?)`; a new kind is an entry in `Splashes/Config.Kinds`.
  - **Kinds:** `Entry` (a body going in: 8 studs, up to 11 for a hard dive), `Exit` (jumping out, 5.4) and `Shot` (an arrow or thrown weapon, 3).
  - **`WaterSplash` picks it:** the kind named like the ripple it lays, at the same scale. Ripples laid straight through `Ripples` (rain, storm chop, shore spray, wading) throw nothing up.
  - **The lake's own look:** the art is the lake's web pulled up into the air, in two white layers. `Config.Layers` tints them: a see-through blue `Body` under bright `Lines`, in colours measured off the drawn lake.
    - The first version was pale, solid and feathery, and Jae rejected it: it didn't match the water. Judge any new art beside the lake, by day and by night.
    - The lines carry a little light of their own (`LightInfluence` 0.88), or they go duller than the lake's at night.
  - **A crown from any side:** one sheet in the middle and one to each side, all facing the camera. The left one leans left and the right one leans right. With seven sheets the lines tangled.
  - **Pacing:** `Rush` bursts it out quickly and lets it fall slowly, because waves hide the first frames.
  - **Not particles:** pooled `SurfaceGui` parts, 25 frames each, at most 60 up at once, nothing past 220 studs. Drawn as particles, it often lost sheets.
- **Ripples** (`GlobalFunctions.Ripples`, client): 2D flipbook sheets (the Broken Crests pack) laid flat on
  the water, replacing the 3D ripples. `Ripples.Emit(kind, at, travel?, options?)`; a new kind is an entry in
  `Ripples/Config.Kinds`.
  - **Sheets:** 1024 × 1024, an 8 × 8 grid of 128 px frames, played once from the kind's `Start` frame. Pooled
    SurfaceGui tiles under `World.Visuals.Ripples`, one shared RenderStepped, the oldest reused past 48,
    nothing past 200 studs.
  - **On stylized water:** a sheet emitted over a `StylizedWater` body rides its waves. `Pool.Settle` asks
    `StylizedWater.RestAt` where a flat sheet that wide rests: it clears the surface at its centre and four
    edge points, and tilts with the slope. Sheets re-settle each time the wave mesh changes
    (`StylizedWater.Revision`, about 20 times a second) and all moves go out in one `BulkMoveTo`.
    - Measured in Studio Play over the Forest lake with 45 sheets up: 6.5 ms/s on top of the 9.7 ms/s the
      flipbooks already cost. Sheets sat 0.04–0.19 studs above the waves.
    - Anywhere else the sheets stay flat as before.
    - They draw at `WaterBrightness` 2 there (`Ripples/Config`), so the white rings stand out from the bright
      caustic web.
    - **Close up** they had been almost invisible. The stylized water's see-through near-camera layers sit right
      under the camera, and Roblox draws see-through parts far to near, so those layers covered them. Those
      layers' bounds now reach `DetailSink` (200) studs under the water, so they draw first.
  - **Kinds:**
    - `Entry` (14 studs, 1.94 s, from frame 6): every arrival in the water, sent by `Movement.WaterSplash`,
      scaled by the body's speed (0.75–1.4): a dive leap about 11.6 studs, a hard fall up to 19.6. The splash goes off the moment the lowest corner of any limb meets
      the water (`SplashParts`), not when the root is under: measured 0.00 s after contact (it was 0.04–0.08 s
      late), and the sheet skips its blank opening frames (`Start`, about 0.18 s). The contact point is kept
      (`SplashPoint`), and the dive droplets go off from the same spot: measured 0.00 studs apart, where they
      used to start from the root 13 studs on during a leap.
    - **Sprint leaps** (the dive leap and the land leap) lay the dive's own ripple leaving the water and coming
      back in: `Entry` at a fixed `DiveLeap.Ripple.Scale` 1.4 (19.6 studs), the size a dive from height draws.
    - `Exit` (the Entry sheet at 7.5 studs, 1.5 s, from frame 8): a straight-up Space jump out of the water. Every
      jump out also sends the arrival's spray and a quieter splash (`Exit.Volume`), and droplets
      (`Exit.Droplets`). A sprint leap's droplets are flung along its heading (`Exit.Carry`, the DiveSplash
      `Carry`), and they leave Drips where they fall back.
    - `Wade` (4.5 studs, 0.85 s): each foot planted under the water, facing the wader's travel. It rides along
      with the wader at `Follow` 0.8 of its movement, so crests keep up (within 0.6 studs at a walk) instead of
      trailing.
  - **Attached sheets:** an emit with `Attach = true` (and an `Anchor`) keeps the sheet's place, facing and `Drift` in the anchor's level frame, so it moves and turns with it; `Follow` is ignored. Treading uses it (Jae saw the idle ripples stay behind when the swimmer turned). Measured: after a 90° turn, both sheets kept their spot beside the hands to within 0.05 studs.
    - `Drip` (2.1 studs, 0.7 s): each hand plunge of a swimming stroke; each dive droplet falling back onto
      the water (`DiveSplash` `Ripple`, 14 per dive); and a share of raindrops landing on a `Water` part
      (`WeatherHandler` `Rain.RippleChance` 0.04; 0.06 gave 46 a second over a lake).
  - **Ids:** `Image` is the Image asset id. The Asset Manager shows the Decal id, which fails to load
    ("Asset type does not match"); `InsertService:LoadAsset(decal)` gives its Texture.
- **WaterHandler/Wade:** walking through water shallower than the hips.
  - **Crests:** from `FootstepHandler.Planted`, for every player nearby (no network). A planted foot under the
    surface, moving faster than `CrestSpeed`, lays a `Wade` sheet at the foot on the waterline.
  - **Sound:** the wade loop is worn while walking. The kit's 3D spray is off (`Spray`).
- **WaterHandler/Limbs:** water on the body, for every player swimming nearby (root from 0.8 over to 3.5
  under the water). Other players' limbs animate on your client, so nothing is sent over the network.
  - **Spray:** a scaled copy of the `Wake` spray sits where each listed part (torso, both arms) crosses the
    waterline. It runs while that crossing moves, faster with speed.
  - **Splash:** a hand plunging through the surface (the arm's −Y end, faster than `SplashSpeed`) bursts
    spray, a `Drip` sheet (at least `RippleLeast` of its size), and a quiet splash sound at a random pitch.
    In the crawl that's once per stroke (8 in 6 s).
  - **Cost:** about 0.02 ms of script and 9 emitters per swimmer. Add a part (head, legs) in `Parts`.
- **WaterHandler/Silt:** sand a swimmer lifts off the bed by passing close over it. Nothing else lifts any: there is no wind down there.
  - **Where:** one patch for every `Every` studs swum within `Near` (4 to 9 studs) of a loose bed (`Loose`: sand, ground, mud). Closer and faster lift more; hanging still lifts none.
  - **Each patch** is a slow, low breath in the bed's own colour, thrown back off the kick. It hangs, settles, and never follows the swimmer.
  - **Everyone nearby sees it,** worked out on each client from where the bodies are, so a trail gives a swimmer away. Nothing is sent.
- **WaterHandler/Underwater:** while the camera is under, it holds the `Underwater` overlay (lighting set, the
  `Underwater.Beds.Ambience` bubbles and the muffle), and runs `Underwater/Field`: motes, rising bubbles and
  a blur that thickens looking down.
- **WaterHandler/Stylized:** starts `Utilities/StylizedWater`, the animated stylized surface (waves, caustics
  that break apart and rejoin, drifting colour patches). It draws parts tagged `StylizedWater`
  (`WaterHandler.Config.Stylized.Tag`); the `Water` swim volumes stay as they were.
  - **Forest's big lake:** `Forest Arena.Main.WaterSurface.StylizedLake_28` (place only) is a hidden 788 × 794
    part whose top is the old waterline (28.33). Its `Preset` attribute is `LargeLake`. It sits in a
    Persistent model, so streaming never rebuilds the water.
    - The layered sheets it replaced are in `ServerStorage.Archive."Forest Arena Water"`.
  - **Forest's small lake:** `StylizedLake_42` beside it (266 × 290, waterline 42.58), the same preset.
  - **Clear water** (`Clear`, on in `LargeLake`): the same caustic web, now see-through between the lines.
    - **Opacity:** `GapOpacity` is the water between the lines, `LineOpacity` the lines, `LineSoftness` their edge.
    - **`Ceiling`:** draws the web from below too, so divers see it overhead.
    - **Without a survey** the lake keeps the old solid look, so a missing or late survey never leaves a hole.
  - **The survey** (`Services/World/WaterService`, server): when a map is built, it measures the floor under every
    `StylizedWater` part and what stands in the water, on 4-stud cells at 3 ms a frame.
    - **Handed over** as a compressed string in the part's `Shore` attribute (`StylizedWater/Shore`: `Survey` measures,
      `Format` packs, `Map` reads, `Outline` traces the banks). The client swaps to clear water when it arrives.
    - **Forest:** 3–6 s and 10 KB for the big lake, 0.4 s and 1.7 KB for the small one. Clear about 7 s before the
      opening scene's riders surface.
    - **Moved banks or rocks** need nothing: it's measured again each time the map is built.
  - **Layers** (`StylizedWater/Layers/<Name>`, listed in the preset's `Layers`; leave one out to drop it):
    - **`Depths`:** three tinted sheets, turquoise by the banks and deep blue further out.
    - **`Foam`:** a white rim on banks, rocks and posts that laps in and out. The nearest `Slots` pieces move, on one
      shared live mesh; the rest are baked still.
    - **`Bed`:** sunlight wandering over the lake floor, fading with the sun.
    - **`Glints`:** sparks of sun. A low sun gathers them into a warm road (`LowSun`).
    - **A new layer** is a module there with `new(host, settings)`, plus its entry in the preset.
  - **Gameplay:** swimmers and divers can be seen from the bank, best in shallow water. Raise `GapOpacity` to hide them more.
  - **Waves:** `LargeLake` uses WaveHeight 0.6, SwellHeight 0.75 and NormalStrength 2.6 (0.4 / 0.45 / 2.2
    read too flat in play). Calm crests peak at about 1.8 studs over the flat waterline. Rain and
    thunderstorms raise them through `WeatherHandler/Swell`.
  - **Ripples** ride the waves (see `Ripples` above). `StylizedWater.SurfaceAt(point)` gives the drawn
    surface's height and normal for anything else that should float on it.
  - **A new lake:** add a part fitted to the open water with its edges under the banks, tag it
    `StylizedWater`, and set `Preset`. Any `StylizedWater.Config` key can be set as an attribute.
  - **Hiding it** (`StylizedWater.SetShown(false)`): the water stays in place at `HiddenVeil` (0.995) transparency.
    Roblox only loads textures it draws, so taking the water away made it come back plain white, then blurred.
  - **Cost:** `LargeLake` lays fixed tiles that share one animated mesh, so a lake of any size costs one tile.
    - Measured in Studio Play over the Forest lake with both lakes clear: about 1.8 ms of client script a frame at 68 fps
      (1.2 ms before the clear water). `Foam` is about 0.2 of that, `Bed` 0.2, `Glints` 0.01.
    - **To make it cheaper:** lower `TextureSize`, `CausticFPS` or `Foam.Slots`.
    - The strand breakup is the largest share. `CausticBreakup` 0 turns it off.
  - **Needs** Experience Settings → Security → "Allow Mesh / Image APIs". Without it the lake falls back to
    a flat scrolling texture. The images are owned by Sizzorsx.
- **Assets** (place only):
  - The clips are in `Storage.Animations.Player.Movement.Swimming`, re-uploaded to the group from UFG's.
  - `Wake`, `Body`, `Splash`, `Wade` and `Droplet` are in `Storage.Particles.MovementVFX.Swimming`.
  - The `Underwater` set (Day and Night) is in `Storage.Lighting`.
- **Banks:** most of the Forest lake's banks stand 2–9 studs over the water. `Space` at the surface jumps, and a
  key held toward the bank catches its ledge on the way (see "Climbing"). The jump alone clears about 2 studs.

---

## Mobs

Server-only, in `ServerScriptService/Server/Services/Mobs/MobService/` plus `MobSpawnService`. Every mob runs the
same framework; a mob is data, not code.

```
MobService/
  init.luau        the service API: Spawn, Despawn, GetMob, Inspect
  Config.luau      merge + derived sizes
  Defaults.luau    every tunable
  Core/            Mob, Registry, Scheduler, Telemetry
  Body/            Rig, Animation, Healing, Movement/ (Motion, Arc, Spacing, Vault/...)
  Brain/           Tree, StateMachine, Status, Trace, Rolls, Blackboard/, Nodes/, Actions/, Trees/
    Branches/      Shared/, Hunter/, Alarm/ (named pieces the trees are made of)
    Conditions/    Shared/, Hunter/, Prey/, Alarm/
    States/        Shared/, Hunter/, Prey/, Alarm/
  Senses/          Perception, Predators, Sight/, Awareness/
  Combat/          Attacks, Dodge, Threat/
  World/           Obstacles, Feeding
  Path/            pathfinding steering
  Team/            packs
  Inspect/         debugging (`ai` in the Konsole)
```

A new module goes in the folder for what it is *about*. A system with several files is its own folder
(init + subscripts), inside the category that owns it.

| Piece | Role |
| --- | --- |
| `Defaults.luau` | Every tunable, shared by all mobs. Aggression is tuned **here** so it applies everywhere. |
| `Libraries/MobLibrary/<Name>.luau` | One mob's differences from `Defaults`. Merged over them (nested tables merge, lists replace, `false` disables). |
| `Config.luau` | Does the merge, then derives size-based values (`attack.reach`, `attack_range`, `pounce.range`, `pack.clearance`, `pack.orbit_radius`) from the measured body when an entry leaves them out. |
| `Brain/Trees/Hunter.luau` | The shared brain: disabled → leave its `stance` once the prey is gone or past `stance.leave` → fleeing → returning (unless prey is noticed on the way) → acquire target → leash / rally / its `alert` clip on a fresh target / sidestep / scatter / regroup / gnaw a long-ragdolled target / stalk an unreachable target / ability / shift into its `stance` once the prey is within `stance.range` / attack / pounce / chase / circle → search for lost prey → head home if away → feed → howl → wander. Abilities and pounce also need `LaneClear`, so nothing leaps through a wall. A target that is `IsRecovering` (the hit immunity `CombatService` grants through the get-up after a ragdoll) is closed to every bite, pounce and ability; a ragdolled one is open only to abilities with `targets_ragdolled`. |
| `Brain/Trees/Prey.luau` | The passive brain (the Rabbit): disabled → asleep (wake if `Disturbed`, else keep sleeping) → evade a predator inside `evade.range` → watch one inside `evade.watch` for `evade.watch_time` (`Wary`) → nap again when `Drowsy` → head home if past `wander_radius` → wander. None of the hunter kit runs, so a prey entry switches `pounce`, `dash`, `pack` and `search` off. |
| `Brain/Trees/Alarm.luau` | The alarm brain (the MockingJay): passive until provoked. Disabled → returning (landing first if airborne) → **alarmed** while it has a provoker (`AcquireTarget { provoked = true }`: only players who hurt it, or killed one of its kind close by, never ones it merely sees): leash (land, then head home) / cry when `CryReady` (`States/Alarm/Cry`; with `cry.air` it takes off and cries on the wing, `Conditions/Alarm/CryPoised`; without it, it lands first, `Conditions/Alarm/LandToCry`) / swoop when `SwoopDue` (off for the MockingJay) / harry the target from the air (`States/Alarm/Flit`) → **spooked** by an attack that missed it (`Conditions/Alarm/Startled` → `States/Alarm/FlyOff`) → **visiting** a player it notices (`Conditions/Alarm/Visiting`, stages by `Conditions/Alarm/VisitStage`): fly round them (`States/Alarm/Escort`), land, walk up and bow (`States/Alarm/Greet`), tag along (`States/Alarm/Follow`) → land once it has nothing to do in the air → head home → wander, pecking at the ground (its eating idle action). Its cry turns every mob in earshot on the attacker; it no longer stuns players. While it bows, a player beside it can interact to answer the bow (`greet.answer`). |
| `Senses/Predators.luau` | What prey runs from: players it notices (`Sight`), whoever hurt it (any distance for `evade.startle` seconds after the hit, else only in range), and mobs whose name is in `evade.predators`, found through the spacing grid. `Away` sums the directions away from them, nearer ones weighted more. |
| `Senses/Awareness/` | What a mob reads off its target, never the arrow itself. `Draw` watches the target's bow state (`ProjectileState`) and facing and decides when to sidestep a drawn aim (`ProjectileIncoming` → `Dash` kind `sidestep`). `Release` reacts to `RangedService.Fired` along the shot's line. `Sidestep` holds the shared cooldown, lock rules, hop point and `[Awareness]` debug lines. Tuned by `dash.sidestep`. |
| `Brain/` | Behaviour-tree nodes, conditions, actions and states, each its own module found by name. A tree leaf asks the state machine for a state; the state runs enter/update/exit. |
| `Brain/Branches/` | Named pieces of a tree, placed with `B.Branch(name, options)`. A module is `{ Needs, Build(B, options) }`.<br>• **`Needs`** is the config it runs on (`"stance"`, `"dash.flank"`). A mob without it is built without the branch, so `ai why` lists only what that mob can do.<br>• **Order stays in the tree:** the tree file says what comes before what; the branch says how it is done.<br>• **A move for one mob** is a condition, a state, a branch with its `Needs`, and one line in the tree. The other mobs never see it. |
| `Brain/Rolls.luau` | The one place a check rolls a `chance`: `Rolls.Pass(mob, key, chance, retry)`, last in the check. A mob locked in a move rolls nothing. An answer stands for `retry` seconds, yes or no, so a yes that has to wait for a clear lane isn't rolled away. |
| `Brain/Trace.luau` | Records why, for `ai why` and `ai moves`. Labels are made when a tree is built, so it costs next to nothing in play. A check may return a second value saying what blocked it (`return false, "out of range"`); a state may set `data.Label` to say which kind it is. |
| `Brain/States/`, `Brain/Conditions/` | Grouped by who uses them. **`Shared`**: used by more than one tree, or asked for by a service whatever the tree (`Dash`, which `Combat/Attacks`, `Combat/Reactions/Dodge` and `Senses/Awareness` request). **`Hunter`**, **`Prey`**, **`Alarm`**: used by that one tree only. The folders only group: trees and services still name a state or condition by its bare name (`B.State("Cry")`), and `Core/Registry` finds it through any depth of `Folder`s, so moving a module to another category changes no code (a module's own relative requires stay the same at the same depth). A new tree gets its own folder; a state a second tree starts using moves to `Shared`. Names must be unique across the categories (the registry errors naming both). A folder module such as `States/Alarm/Flit` is one entry. `Actions` (4 modules, nearly all shared) and `Nodes` stay flat. |
| `Body/Rig.luau` | Turns a template into a mob once per type: strips AnimSaves, scales, adds a collider `HumanoidRootPart` + R15 Humanoid, disables unused Humanoid states. Spawns clone that prototype. The mob stands on its lowest *visible* part, so an invisible authored `RootPart` hanging below the mesh (the frog's, by 0.31) doesn't float it. `rig.floor` (studs below the authored `RootPart`, template scale) sets the floor directly instead, for a skinned mesh whose bounds hang below its feet (the MockingJay's reached 2.8 below, so it walked and landed 2.8 up; its `floor = 0`). `rig.turn` (degrees) turns the generated root about Y when the template's `RootPart` doesn't look where its head does (the TrackerBee's looks at its stinger: 180). Its bounds are `Model:GetBoundingBox`, which counts invisible parts, so keep authored VFX models out of a template (the bee's rage/stinger VFX sat on its bones and dragged its root 6.5 studs in front of its face). |
| `Body/Movement/Motion.luau` | Per-frame easing, turning (an AlignOrientation, AutoRotate off) and arrival braking. A point to face closer than `FaceDistance` (2 studs) keeps the last heading. **Never face a point the mob will run past**: a leap faces along its heading (`Attack`), or it turns right round as it passes. |
| `Body/Movement/Travel.luau` | Walking and running with weight (`turning`), for states marked `Travels`. The body goes where it points and turns along an arc, never on the spot.<br>• **A goal inside its circle** slows it until it can reach it, so it never runs rings round one.<br>• **`Snout`** feels ahead for the head, which reaches past the collider: it bends round what it finds, holds a turn that would swing the head into something, and backs off if it is already in it. |
| `Body/Slope.luau` | Leans the body and its chest collider with the ground, so hits land on what is seen. The reading is shared with every client (`World/Footing`: one ray at the front feet, one at the hind feet). |
| `Body/Gaze.luau` | Where it looks: `mob.Look` becomes the `MobLook` attribute (yaw, lift, and a mark for head low or growling). Clients turn the head, never the body. |
| `Body/Movement/Vault/` | Hopping a low obstacle in its way (a log, rock, fence or low ledge) instead of pathing round it, tuned by `vault`.<br>• **Spotting it** (`Scan`): every 0.1 s while it moves (also mid-surge, so attack step-ins hop too), a sphere cast at knee height (`step`) looks `look` seconds ahead toward its destination. A face is an obstacle only if it is steeper than a walkable slope, nothing stands in the way at `height + clearance`, and downward rays find its top under `height` and the ground again within `span` past it (no more than `drop` lower). A top that runs on past `span` is a ledge it lands on.<br>• **Never bushes or trees** (`Vault/Config.Refuse`, Jae): an obstacle whose face, top or landing is a part tagged `WindFoliage` or `WindTree`, named `Trunk` (every tree's solid parts in the Forest, fallen trunks included), or under anything with `NoVault = true` is never hopped; the mob paths round it as before. Rocks, bags and the ground are still hopped. Mark more in a map with the `NoVault` attribute, no code.<br>• **The hop** (`Solve`, `Clip`): it waits until its nose is `takeoff` studs from the face, then flies `Body/Movement/Arc` to the same gap past the far side. The arc is just high enough for its feet to clear the top by `clearance` along `length_clear` of its half length either side of the root, and lasts the time `gravity` takes over that height, never longer, so it never drifts over in slow motion. It covers the hop at least at `launch` (default its `run_speed`, so a walking wolf still bursts over), and a hop too long for that time arcs higher instead of slower. `animation` plays from `lift`, re-timed to reach `land` at touchdown.<br>• **After:** its move (destination, speed, any surge or coast) carries on from the landing; a stun mid-air drops it.<br>• **Path:** `Path/Probe` treats a lane blocked only by something it can hop as clear, so it hops instead of planning round. Measured: the wolf clears a 3-stud log in 0.57 s over 25.6 studs (Leap 0.45 → 1.0), the frog a 1.5-stud log in 0.42 s, the snake one in 0.49 s over 15.4 studs, the rabbit while fleeing; a wolf walking home at 9 studs/s clears the log in 0.52 s at 50 studs/s (it used to take its walk speed and drift for about 2.8 s); a 1-stud bump is walked over, a 12-stud wall is run round. |
| `Team/` | Two kinds of group, built by `Team/Group` from parts. **Pack** (`Team.Join`, keyed by spawn group): packmates share targets, sightings and reach, and balance who hunts whom (`Targets`, `Balance`, `Reach`, `Sightings`). **Fight** (`mob:Fight()`, keyed by the target): every mob on one player, whatever its kind or pack, takes turns at the lead and hands it to the next in line, rings the player while waiting, holds one grab per key at a time and breaks in when a member is hit (`Slots`, `Orbit`, `Reservations`, `BreakIns`). So a frog and a wolf on the same player coordinate like packmates. A mob joins its target's fight on demand and leaves it when its target changes or it dies. Each mob plays its part by its own `pack` settings; a mob settled on its own ring doesn't crowd another's turn. Each part owns its tables, adds its methods to its group and forgets a mob that leaves; a new behaviour is a new part listed under one of the groups in `Team/init`. |
| `Path/` | A steering service, not a decision maker. `Path.Steer(mob, goal, target?)` returns a waypoint or nil (run straight). Running straight, a throttled lane spherecast (`Probe`) or being stuck asks for a path; following one, the lane is re-checked only when a waypoint is consumed, and a clear lane drops the path. Stuck always means replan from here. Requests go through `Queue`, one pending per mob (latest wins) and `MaxInFlight` computes at a time, with `SupportPartialPath`. A `ClosestNoPath` result, or `attempts` stuck replans without closing in, is **evidence** that the target is unreachable: kept for `recheck` seconds, shared with the pack through `Team/Knowledge/Reach`, read by the `TargetUnreachable` condition (which routes to `Stalk`: wait at the closest reachable point, re-testing before the evidence expires) and by threat. Used by `Chase`, `Return` and `Stalk`; tuned by `path` (`false` = straight lines). |
| `Path/Round.luau` | The way toward a place that doesn't walk it into something. `Path.Round` bends short moves off to the open side (circling, backing off, fleeing); `Path.Open` is how far a stroll can go. **Use one of them, or `Path.Steer`, for every `MoveTo` that isn't an attack.** |
| `Combat/Interest.luau` | How it takes to a player it can see but can't reach (`patience`): `seek` tries every side (`Path/Scout`), `linger` waits further off, `leave` walks away. The `Stalk` and `Climb` states act on it. |
| `Combat/Threat/` | Who a provoked mob fights. Every `CombatService.Provoked` (now carrying the damage) adds `threat.provoke + damage × threat.damage` to that attacker's entry in `mob.Ledger`, decaying linearly over `threat.decay`. `Select` scores entries (plus a proximity bonus, scaled by `unreachable.scale` for a target `Path` has proven unreachable or that is held `unreachable.height` above it) and keeps the focus through `min_dwell` and `switch_margin`. `Mob:Provoke` / `Mob:Provoker` / `Mob:Calm` are the API; `AcquireTarget`, `Team` balancing, rally calls, flee and the leash all read it through them. |
| `Brain/Blackboard/` | Every per-mob blackboard key, declared in `Brain/Blackboard/Keys` with its type and owner. In Studio the board warns once on an undeclared key or a wrong type; live servers get a plain table. Declare a key before a node uses it. |
| `Senses/Sight/` | What a mob knows about. `Eyes` casts from `sight.eye_height` above the root to the target's head, then its root, through `Obstacles` (the world minus `World.Live`/`Visuals`, non-collidable parts ignored, shared with `Path/Probe`). Each look stays fresh for `sight.interval`. A mob **notices** a player it sees or hears (within `hear_range`, walls or not), and **keeps** a target while it notices them or while its own or any packmate's last sighting (`Team/Knowledge/Sightings`) is within `memory`. `AcquireTarget` and `Team:Holds` read it; provoked threat ignores it (a hit is evidence). Projectile sidesteps need the mob to see the archer. `sight = false` sees through walls. |
| `Senses/Hearing.luau` | What it hears on the noise board (`World/NoiseService`). `Listen` returns the loudest noise it can act on and whether that is close enough to attack; `Carries` scales the config's studs by loudness. Tuned by `hearing`. |
| `Senses/Lead.luau` | "Something is over there": sends a mob, and packmates near it, to search a place. Shared by `Combat/Reactions/Shot` and `Brain/Actions/Listen`, so use it for any new clue. |
| `World/Scent/` | The trail players leave, for mobs that `prowl`: a mark every 9 studs that lasts 80 s. Water leaves none, and neither does the start area. A player who stands still keeps their last mark fresh. |
| `Brain/Prowl/` | One hunting plan per pack: rest → howl → roam, stop, or follow a trail. `Route` picks each leg and pathfinds it before anyone sets off. |
| `Combat/Creep.luau` | Closing in on a player who hasn't noticed: who creeps where, when one is looked at, and when the pack charges. |
| `Inspect/` | Read-only debugging. `Sections/<Name>` each give a one-line `Brief` (for the overhead) and a multi-line `Report` (for the console): `State`, `Threat`, `Sight`, `Path`, `Vault`, `Team`. `Verbs/<Name>` act on the selection: `Reselect` (drop the threat focus and dwell, rebalance the pack, re-decide), `Calm` (clear threat), `Stats` (state counts, step cost, path queue, sight rays per second), `Zones` (each spawn zone's status). A new section or verb is a new module; `Inspect/Config` sets the radius, report order and overhead rows. Sections read through each system's own describe hooks (`Threat.Dump`, `Path.Describe`, `Team:Describe`, which asks every `Team/` part with a `Describe`). The state machine writes `MobState` on every transition; while `debug` is on, each think publishes the brief to the `DebugOverhead` attribute, only when it changes. |
| `Body/Movement/Spacing.luau` | Body-shaped separation between all mobs, via a per-frame spatial grid. |
| `Body/Healing.luau` | Slow healing at home: only with no prey, no return or search, and nothing hurting it for `healing.delay` seconds. A full heal lets it rally again. |
| `MobSpawnService/` | Zones (Parts tagged `MobZone`) spawn **a whole group at once**, never one mob at a time. Group size comes from the mob's `spawn.group` (rolled per wave; the zone's `Cap` attribute clamps it). A zone refills only once it is empty: after `spawn.respawn` seconds from the last kill (the zone's `Respawn` attribute overrides), or right away if the group was despawned for being abandoned. `Placement` picks one anchor and lands the rest within `spawn.spread`. Each spot must be walkable ground (`MaxSlope`, no water), have a clear body-sized box (`ClearanceMargin`), sit `MinPlayerDistance` from every player, and be out of every player's sight within `ConcealRange`. Parts at least 95% transparent don't count as cover (`Obstacles.Sightline`, which wolf sight uses too). A group that doesn't fit its minimum waits `RetryDelay`. Every member's `Home` is the anchor. `Budget` fills the zones nearest a player first, under `GlobalCap`. `Population` despawns mobs left `DespawnRange` from every player for `DespawnGrace`. `ai zones` prints each zone's status. **Arena mobs** (`Arena.luau`): the current arena's `Mobs` (`EnvironmentLibrary/Arenas`), per MobLibrary name, keep `Near` groups within reach of every player and `Most` in the whole arena, one group per `Every` seconds. Spots are `Range` studs from a player, inside the arena's `Habitat` (so never in the Forest's start area), and pass the same `Placement` checks. They share `GlobalCap` with the zones, which fill first, and despawn like them. A group whose time of day is over (frogs at night) despawns once nobody is within `ArenaRetire`, unless it's in a fight. A failed try retries after `RetryDelay` (wolves fit few spots in the dense forest). Groups with `Cover` are let go in cover, with home out in the open (`Cover.luau`). A new arena despawns the old one's. `ai zones` lists them too. |
| `Core/Scheduler.luau` / `Core/Telemetry.luau` | Distance tiers for brain rate and animation culling; a cost readout on `JLoader.Services.MobService` attributes. |

What keeps a mob aggressive (all in `Defaults`): it chases where you are *going* (`chase_lead`), bursts
in from mid range (`pounce`), rotates attackers quickly (`pack.bites_per_turn`, `pack.rest_time`), stays on
whoever has earned the most threat (`threat`: hits, damage and closeness, decaying over 12 s, with a dwell and a switch margin so it doesn't flip-flop)
and holds the pack's target while any packmate is near it. **It is hard to shake:** a mob that still
knows where its prey is (`sight`) ignores `leash_range` and gives up only past `hunt_range` (400 studs
from home) unless it was just hit. That retreat is committed: it runs home without looking around until
it is back inside `leash_range`. Losing the prey isn't giving up either. It runs to the last place it or
any packmate saw them and searches there (`search`: 8 s, 14 studs) before heading home. Heading home
from past `return_run` (60 studs) is a run, not a walk. An ordinary return still notices a survivor on
the way and turns back. Back home and calm, a wounded mob heals slowly (`healing`: 2% of max health a
second, starting 10 s after its last hurt, within `wander_radius` of home; `false` never heals). Now and then it
reads a drawn bow aimed at it and hops off the aim line before the shot, or hops as the shot is released
(`dash.sidestep`: one roll per draw, `release.chance` per shot, one shared cooldown). A release hop marks
the mob (`ProjectileService.MarkDodge`, attributes `ProjectileDodgeFrom`/`ProjectileDodgeUntil`) for
`release.dodge` seconds. Arrows pass through a marked mob on every screen (`ProjectileService.Cast`), and
`RangedService` refuses a hit that landed inside the window, allowing for the shooter's one-way ping.

`Defaults` keeps one short line per key. The table-shaped keys take:

| Key | Shape |
| --- | --- |
| `attack.combo[i]` | Any `attack` key (`hitstun` and `back_off` included), plus `range`, `min_range`, `animation`, `hit_animation`, `miss_animation`, `marker`, `leap` and `launch`. `grab = "<ability>"` makes a hit play that ability's `cinematic` instead of knocking back. `unblockable = true` lands through a guard and a counter (`CombatService:CanHit`'s `unblockable`). The wolf's 4th bite keeps its Bite4 clip, surges with a short `leap` (speed 30, from 14/60 s) and is `grab = "leap_grab"`, unblockable. |
| `attack.reach` / `reach_from` / `reach_height` / `radius` | The hit is a capsule of `radius` around a line from `reach_from` to `reach` studs ahead of the root, raised `reach_height` studs (`Combat/Attacks.Strike`, `Perception.PlayersAlong`). Distance is 3D, so a short mob whose root sits below a player's needs `reach_height`: the frog's 2 lifts its line to a player's chest (its 2-radius tongue strike missed every time without it). |
| `attack.step_in` / `step_in_lead` / `step_in_rise` / `step_in_ease` | The surge's peak speed, the seconds before the hit it starts (as the bite is thrown), the share of it spent easing in (smoothstep), and how it eases out to a stop at the hit. `Mob:Surge` stores it and `Body/Movement/Motion` follows `MathService.Surge` each frame. nil `step_in_lead` walks in from the start; 0 rise starts at full speed; 0 ease holds the speed. The wolf: 24, 0.3 s, rise 0.35, ease 2, about 1.3-1.9 studs per bite. The morph's `bite.lunge` uses the same window and curve, its peak set from the curve's average (`MathService.SurgeShare`) so `lunge` stays a distance. |
| `abilities.<name>.cinematic` | A PairScene definition. On top of PairScene's own keys: `Struggle = "<StruggleLibrary profile>"` makes both sides play the minigame and the scene last until it resolves; `SyncLoops = true` starts each side's loop where the scene is, so a victim intro doesn't push the loops out of step; `Outcomes.<AttackerWins/AttackerLoses/Draw>` may carry `Then = "<ability>"` (chain straight into that ability's cinematic, unblockable) or `Retreat = true` (the mob hops back `dash.retreat` studs and waits `dash.retreat_pause` before attacking or pouncing). Hits come from the clip's `Hit` markers each loop (`Hit = { Damage }`; `Marker` defaults to "Hit"), and the ability's `visual` replays on every loop (`PairSceneService.Looped`). The wolf's maul (`Spacing = 13`, so the victim's torso sits under its jaw): ClawingBitingCombo loops over the victim's ClawingBitingVictimIntro/Loop; lose and the victim is grabbed and thrown (`Then = "leap_grab"`), win or draw and the wolf dashes back. A clip with no `Hit` markers takes `HitTimes = { seconds, ... }` instead: one strike per entry, timed from the scene's start (the frog's latches tick every second). The frog's `latch` (`FrogLatch`: its LatchOn clip lifts it onto the face, seated by `Attacker.Shift`) and `tongue_latch` (`FrogTongueLatch`: both sides `Shift`ed so the tongue wraps the neck with both on the ground, `LoopWith = "Victim"` for the clips' different lengths; winning chains `Then = "latch"`). The snake's scenes stand it `Spacing = 8.7` off, as when it bit, with `Victim.Shift` 7.8 onto its root (the clips were authored roots together). `constrict` (`SnakeConstrict`: picks up at the dash's bite frame with `StartAt`, chained intros bite then wrap, and 1.5s into the squeeze loop its `Duration` times out into) `crush` (`SnakeCrush`: dropped to the floor and choked, with the struggle; `LoopHold` keeps the 3.96s snake loop on the 4.71s player loop; the player failing plays `Player Convulsing` while the snake stays coiled on them in `Snake Constrict Fall Loop`, easing a stud back with an outcome `Shift`, before a ragdoll and a retreat). The constrict lowers the snake (`Attacker.Shift` 0.1) so the jaw sits on Jae's `ConstrictBitePlacementExample` point. `latch_on` (`SnakeLatch`, `Spacing = 9.5` so the jaw is on the torso's front) is a one-shot: `Snake LatchOn` over `Player LatchOn` once through, ended by `Duration = "Attacker"`, no loop and no struggle. **Where a scene can start:** `PairSceneService/Placement` tries the victim's spot, then shifts of 2-6 studs and 10 yaws, for level floor (within `StepTolerance`) and a clear scene box. The clear check uses the box's true shape (`GetPartsInPart` with a reused probe part). Until 2026-12-13 it used `GetPartBoundsInBox`, which tests bounding boxes: the Forest's MeshPart ground (chunks up to ~1000 × 300 studs) swallowed every scene box there, so no grab, latch or constrict could start in the Forest ("no clear ground for the scene"); the frog's latch leap then fell back to a plain landing short of the player. |
| `leap` | `{ delay, airtime or speed, arrival, max_speed, lead, track, overrun, settle, arc }`. `arc = { height, hold, resume, contact, home }` is for a clip that hops on the spot (the frog's latch): from lift-off (clip time `delay`) the root flies a parabola `height` studs high to the landing in `airtime` seconds, driven each frame by `Body/Movement/Arc` (the landing slides after a moving target at `home` studs/s). The clip plays normally to `hold`, is re-timed so it reaches `resume` at touchdown, then plays on; the hit lands when the clip reaches `contact` (falling back to 0.5s past `windup`). With `seat` (a Vector3) the arc ends in mid-air on the ability's cinematic instead of the ground: at that scene's attacker placement (`PairSceneService.Place`, with the leap's start as the approach so the victim turns to face where it came from) offset by `seat`, the body's offset between the leap clip at contact and the cinematic loop's first frame. It holds there until the hit, so the scene picks the body up where the leap left it; give that scene `LoopFade = 0`, or the blend dips through a low pose. Morphs fly the same arc on their client (`MorphHandler/Moves/ArcLeap`); the server sends the seat as `arc.lands`, worked out in the victim's facing frame, and only seats on a player. Without `arc` the leap runs along the ground as before. `arrival` is the share of `airtime` the ground travel takes (default 0.75, so it arrives early and the bite lands on time); a clip that hops on the spot wants 1 with `airtime` set to its lift-off-to-contact window, so the travel spans the whole arc (the frog's latch). `settle` is the least seconds the overrun lasts; a faster leap carries further past the landing to fill it, so it eases out instead of braking (the wolf's Leap Grab and Maul: `overrun` 10, `settle` 0.3, `max_speed` 80). `track` is degrees/s the leap bends toward the target while airborne (a turn-limited heading in `Brain/States/Shared/Attack`, so a strafing target pulls it into an arc rather than snapping it round); 0 or nil flies straight. `overrun` is studs it eases on past the landing instead of stopping dead: `Mob:Coast` arms it, and `Body/Movement/Motion` starts the slide on arrival or at the strike (`Mob:CoastOut`), decaying on `Motion.Settings.CoastEase`. The wolf's final bite: 1.5, no `settle`. The morph's `Lunge` coasts the same way (`Config.CoastEase`). |
| `pounce` | The mid-range gap closer the Hunter tree runs while chasing. `min_range`, `chance` and `retry` make it occasional (the frog: 10–22 studs, 0.3 per check). With `arc = { height, hold, resume, home }` it is a real hop: `animation` plays to lift-off (`windup`, clip time), the root flies the arc for `duration` seconds and lands `stop` studs short of the target, the clip is re-timed to land with it and blends out over `blend`, and the mob runs straight on. Without `arc` it lunges along the ground at `speed` as before (the wolf). |
| `vault` | `{ height, step, clearance, length_clear, span, drop, look, takeoff, min_speed, gravity, launch, cooldown, animation, lift, land, blend }` (`Body/Movement/Vault`; on for every mob by default). `height` defaults to its body height (`MobBodyHeight`, set by `Rig`) and `step` to half its HipHeight. The wolf's `vault.luau` plays `Leap` from 0.45 to 1.0; the frog's plays `Leap` from 0.067 to 0.75, as its pounce does; the rabbit keeps its run clip. `launch` (a speed key or studs/s, default `run_speed`) is the least a hop covers: the snake's `vault.luau` launches at 32 and keeps slithering (Jae: it just launches forward in an arc). The TrackerBee and MockingJay have `vault = false`. Types: `MobTypes.Vault`. |
| `path` | `{ min_distance, plan, clearance, climb, probe_range, probe_scale, … }`. `clearance` is the room a path leaves round trunks and corners; where that doesn't fit, it squeezes through. `climb` is when it looks for a way up to someone above it. The wolf's `path.luau` looks further ahead, because its head reaches 12 studs. |
| `patience` | How long it seeks, lingers and then ignores a player it can't reach. Being shot from up there shortens it. `false` waits below for as long as it knows where they are. Types: `MobTypes.Patience`. |
| `turning` | `{ radius, tight, most, swing, ease, slow, yield }` (off by default; the wolf has it). Turning along an arc while it travels. Types: `MobTypes.Turning`. |
| `bend` | `{ bones, curve, most, look, up, down, neck, girth }` (off by default; the wolf has it). Which bones curve into a turn, which carry the head round, and which drop it while it stalks (`low`). Drawn by each client (`MobPoseHandler`). Types: `MobTypes.Bend`. |
| `eyes` | `{ part, bone, shine }` (off by default; the wolf has it). At night, its eyes catch the light while it looks your way. Delete the module to turn it off. Types: `MobTypes.Eyes`. |
| `tread` | Whether it flattens grass (`MobTreads`). Unset, ground mobs with a body radius of 2 studs or more do: wolves do, and rabbits, frogs, snakes and flyers don't. |
| `animation_speeds` | Locomotion key → playback multiplier applied after the speed match (`Body/Animation` and the morph's `Locomotion`). The wolf's `Run = 1.5`. |
| `abilities.<name>` | An attack spec plus `range`/`min_range`, `users = { passive, fresh }`, `ability_cooldown`, `team_cooldown`, `priority` (higher is tried first when several are ready, 0 by default, ties by name; the frog's `latch` is 1), `chance`, `retry`, `cinematic`, `visual` (played when the cinematic starts), `cast_visual` (played as the ability's clip starts, before any hit), `targets_ragdolled` and `ragdolled_chance`. `follow_up = true` keeps `AbilityReady` from ever picking it: it is reached only through another cinematic's `Then` (the snake's `crush`), so it needs only `cinematic` and `visual`. `posture = "ground"` or `"stance"` limits it to one side of the mob's `stance` (the snake latches on only from the ground, constricts only from the coil). `faced = <degrees>` only lets it fire while the target looks at the mob within that angle (the snake's latch-on). A `leap` without an `arc` is a flat slide, which the snake's constrict dash uses. A recovering target (`IsRecovering`) is never open; a ragdolled one only to `targets_ragdolled`. |
| `rally` | `{ health, animation, at, radius, visual, shake = { visual, from, to }, flee = { duration, speed, distance } }`. It stands through the call, alerts nearby mobs of its kind, then flees. |
| `howl` | `{ animation, visual, cooldown, range, pack, quiet }` (the wolf's `howl.luau`). A passive call so players know a pack is near. With no target and nothing to eat, `HowlDue` lets it howl once its own rolled `cooldown` (40–80 s, the first rolled from spawn) is up and a player is within `range` (200). No wolf within `pack` (120) studs may have howled in the last `quiet` (20) s; one kept quiet rolls its cooldown again, so a pack howls one at a time. `States/Hunter/Howl` stops it and plays `animation` (`M1s_Howl complete`, 1.75 s) with the screech's visual (`WolfVisuals.Howl`, the Screech kit at frame 24, where the jaw opens; the clip has no markers) and the screech's sound (`Mobs.Wolf.Howl`, heard to 200 studs; cued at 24/60 in `AnimationVisualsHandler/Config`). There's no shake and it calls no other wolf. A player noticed mid-howl cuts it short. The morph's Howl shot plays the same visual. Type: `MobTypes.Howl`. |
| `feed` | `{ animation, range, distance, feeders, speed, swallow_chance, duration, visual, carry = { bone, offset } }`. |
| `gnaw` | `{ animation, visual, marker, damage, remaining, distance, gnawers, gap, speed, scatter = { run, spread, reposition_arc, delay, stagger, apart, settle } }` (the wolf's `gnaw.luau`). When its target is ragdolled with at least `remaining` seconds left and isn't held in a scene or flying from a throw (`GnawReady`), up to `gnawers` packmates close in to `distance` studs from the torso and loop `animation`. Each claims its own spot round the body (`Blackboard.GnawAngle`): the free bearing nearest its own, at least `gap` (70) degrees from every other gnawer's. It keeps that spot, faces the body for the last `2 × distance` in, and stops chewing only if pushed more than 6 studs off it. Before 2026-12-10, every wolf aimed at the nearest point to the body, so two from one side fought over a spot: the spacing push shoved one off, it stopped chewing and walked back, up to four times a gnaw; each `marker` hit chips `damage` through `CombatService:SceneStrike` (no limb is taken). `IsFeeding` is set while it chews, so the eat visual plays. The moment the victim gets up, `Gnaw` exits with `Blackboard.Scatter` set and `Scattering` runs `States/Hunter/Scatter`: each gnawer waits facing the victim, `stagger` (0.2 s) for each packmate that queued its scatter first plus a rolled `delay` (0–0.2 s), so the pack never moves as one. It then hops off at its `dash.speed`, still facing the victim, playing the dash clip for that direction (`Body/Movement/Hop`, shared with `Dash`: back, left or right), for a rolled `scatter.run` studs on a heading rolled within `scatter.spread` degrees of straight away from the body (13 headings spread evenly across that range and tried in random order, preferring one that is clear of obstacles and at least `apart` (60) degrees from any packmate's hop in the last 2 s). It then repositions at `circling.orbit_radius` while still facing them: at `run_speed` when its spot lies within 60° of the victim's direction, otherwise at `walk_speed`, so the locomotion picks the back-off or strafe clip. Before 2026-12-10 it bolted unfaced at `run_speed` and spun its back to the victim; measured after, no wolf turned more than 19° from them. With packmates on the same player it takes its evenly spaced ring slot (`Fight:OrbitAngle`, registered as orbiting); alone, it swings a rolled `scatter.reposition_arc` degrees round the player so it comes back from a new side. It then faces the player for a rolled `scatter.settle` (0.25–1.1 s) and the fight carries on. Types: `MobTypes.Gnaw`, `MobTypes.Scatter`. |
| `tempo` | `{ flurry, moves, strafe, back, setup }` (the frog's `tempo.luau`; off by default). A lone fighter throws `flurry` combo hits (rolled between the two numbers), then takes a breather picked by weight from `moves`: `strafe` circles the target for `strafe.time` seconds facing it, `back` walks `back.distance` studs away facing it, `dash` hops back `dash.retreat` and pauses like an escape. Then it closes in again. `setup` overrides the pick when the target is inside `setup.ability`'s `min_range` and that ability is ready (rolled at `setup.chance`): it backs out to `min_range + margin`, and for `hold` seconds that ability skips its chance roll, so it leaps on arrival. `Combat/Tempo` counts and plans; the Hunter tree runs the `Dash` retreat or the `Breather` state. |
| `circling` | Derived. The ring `Orbit` keeps while its target can't be attacked (held, recovering): the `pack` table, or for a mob without one a ring from its reach (at least `MinOrbitRadius`) that it walks round without repositioning. Before this a pack-less mob reaching `Orbit` errored and was removed. |
| `animations` | Key → Animation name in `Storage.Animations.Mobs.<Mob>` (the template's AnimSaves in Studio). An `Engaged<Key>` entry replaces that clip while the mob is engaged: in its `stance` if it has one, else while it has a target. It covers locomotion (`EngagedIdle`, `EngagedWalk`, `EngagedWalkBack`, `EngagedWalkLeft`, `EngagedWalkRight`, `EngagedRun`), hurt clips (`EngagedHurt1`…) and dash clips (`dash.animations` names the plain key). A missing side falls back to `EngagedWalk`. Resolved by `Body/Animation:Variant`, playback-matched like the plain key. **Layers:** locomotion plays at Idle/Movement; one action at a time at Action (`PlayAction` fades out any other action still playing, such as an attack's recovery tail); hit reactions at Action2 (`PlayReaction`: a new flinch replaces the last and cuts the current action). Two clips at the same priority and full weight average their bones, which flipped the coiled snake upside down when a bite tail and two flinches ran together. |
| `evade` | `{ range, safe, watch, watch_time, distance, speed, refresh, startle, fan, predators }` (Prey tree). It runs once a predator is inside `range`, until all are past `safe`, aiming `distance` ahead every `refresh` seconds along the first `fan` angle clear of walls. While any is inside `watch` it stands and faces the nearest for a rolled `watch_time`, then goes back to wandering; it watches again only after its next run, and never naps while one is still that close. `startle` keeps it running that long after waking or a hit. Types: `MobTypes.Evade`. |
| `notice` | `{ visual, emit, head, offset, cooldown, lifetime }` (default on for every mob). The moment it notices a player (a hunter going from no target to one, or prey startled into `Evade` with a player among the threats), `Senses/Notice` relays `Combat.Notice` to every client. That client effect clones `visual` from `Storage.Particles.UniversalVFX` (`AttentionVfx`), drops the other marks' `emit` attachments (`Confuse`), hides its holder part, emits the rest (the shared `Attachment` flash plus `Notice`), and keeps its centre `offset` studs (scaled with the mob) above the `head` bone or part for `lifetime` seconds. `cooldown` keeps one mob from repeating it; `false` turns it off. Types: `MobTypes.Notice`. |
| `confuse` | `{ visual, emit, range, head, offset, cooldown, lifetime }` (default on). The same mark with `emit = "Confuse"`, shown while it's idle and a player is within `range` (40) but unnoticed: out of line of sight and beyond `sight.hear_range`. It's checked every think and skipped while it or its pack has a target, or it evades, watches, sleeps or is disabled. It's also skipped when anyone in range is noticed, and for `cooldown` (10 s) after a notice, so `?` never follows `!`. A new mark is a config key added to `MARKS` in `Senses/Notice`. Types: `MobTypes.Confuse`. |
| `sneak` | `{ notice, forget, lose }` (notice default 5 studs, the frog 4, the rabbit 7; forget 6 s; lose 25 studs; `false` ignores sneaking). `lose`: a player it hunts who goes into hiding in grass farther off than this is forgotten (`Combat/Reactions/Hidden`). A crouching player is flagged `Sneaking` by `StealthService` (the client's `CrouchComponent` reports crouch over `ReportSneak`; the server owns the attribute, never the client's `IsCrouching`). A sneaker is noticed only within `notice` studs, seen or not; further off, where it would have seen or heard them, it is only suspicious and shows the `confuse` mark, the same as for a hidden player. Attacking it still provokes it at once, and its pack shares the target as usual. A mob already hunting the sneaker keeps tracking them normally, so crouching doesn't shake a chase. Once a mob notices a sneaker it is alerted to them and senses them by sight and hearing as normal, renewed every time it does, until it has lost them for `forget` seconds: so prey keep evading and hunters keep aggressing instead of flipping back to wandering the moment the sneaker is past `notice`. |
| `soft_aggro` | `{ range, reach, speed, time, radius, pack }` (on by default; the rabbit and mockingjay have `false`). Jae: players can bait other players into mobs. A projectile hit (arrow or thrown weapon) from a shooter farther than `range` (nil: `detect_range`) whom it isn't already hunting doesn't aggro it (`Combat/Reactions/Shot`, from the `Ranged`/`Origin` that `RangedService` adds to the hit's contact, passed on by `CombatService.Provoked`). It doesn't know who fired, so it shows its `confuse` mark (`Notice.Puzzle`) and searches toward where the shot was fired from: at most `reach` (90) studs, at `speed` (`walk_speed`), then looking around `radius` (18) there until `time` (16 s) is up, through the `Search` state (`Blackboard.Search` with `Shot`, `Radius`, `Speed`). On the way it acquires targets as usual, so whoever it notices first becomes its target, the shooter or anyone near them. Packmates within `pack` (45) studs with no target go along. A mob already on a target keeps it, and a nearer shot, or one from someone it hunts, aggroes as before. The hurt-provokes-the-nearest-player rule is skipped for that hit. Measured (Forest, a wolf shot from 120 studs): it walked toward the shooter at 9 studs/s and charged on noticing them at 75 studs; shot from 13 studs, it aggroed at once. Types: `MobTypes.SoftAggro`. |
| `hearing` | `{ kinds, quiet, refresh, blur, pack, speed, ease, time, radius }` (off by default; the wolf has it). `kinds` maps a noise to `{ aggro, hunt, quiet? }` studs at full loudness; the faintest carries `quiet` of that (a kind's own, or the shared one). Types: `MobTypes.Hearing`.<br>• **Inside `aggro`:** it attacks whoever made the noise at once, with the pack.<br>• **Inside `hunt`:** the pack runs toward the noise, drops to a walk `ease` studs out, and searches.<br>• **Another mob:** give its library entry a `hearing` block. A tree other than Hunter also needs `B.Branch("Hearing")`. |
| `prowl` | `{ first, rest, time, range, leg, turn, pause, howl, speed, lope, stray, file, scent }` (off by default; the wolf has it). The pack leaves home to hunt, in file behind a leader, and finds people by `scent`. Its home moves to each stop, never past `range` studs from where it appeared. Types: `MobTypes.Prowl` |
| `creep` | `{ strike, speed, patience, nerve, view, seen, spread, forget }` (off by default; the wolf has it). It closes in on an unaware player from behind, with no notice mark and no heartbeat. Looked at, it freezes and stares, then the pack charges. `nerve` is a range rolled for every stare, so the wait can't be learned. Types: `MobTypes.Creep` |
| `footsteps` | `{ gaits, range, min_weight }` (default off). Players near the mob feel its steps.<br>• **Gaits:** keyed like `animations` (`Run`, `Walk`, ...), each `{ at, shake }`; the client `Camera/StepShakeHandler` finds each playing gait clip and shakes its `shake` shape (ShakeLibrary) when the clip passes a share in `at`, so steps follow the playback speed. Two gaits striking together: the heavier blend weight wins.<br>• **Strength:** full at the mob, nothing at `range`; a track below `min_weight` stays quiet. Several mobs on one frame give one shake, the strongest. Nothing goes over the network.<br>• **Wolf** (`footsteps.luau`): `Run` at 0.06/0.31 with `WolfStep` (Amplifier 0.025); `Walk` at 0.44/0.94 (its diagonal pairs) with `WolfWalkStep` (0.021); timings measured from the clips' paw heights; `range` 60. Types: `MobTypes.Footsteps`, `MobTypes.Gait`. |
| `sleep` | `{ chance, wake_range, wake_speed, resettle, blend, animations = { lie, loop, wake } }` (Prey tree). `chance` of spawns start asleep (`Asleep` rolls once, on the first think). A noticed predator inside `wake_range` plays `wake`, then it evades; a hit skips the wake-up. After `resettle` calm seconds a sleeper walks home and lies down again (`false` stays awake). Types: `MobTypes.Sleep`. |
| `lurk` | `{ band, nip = { first, every, damage, animation, visual, windup, recovery, reach, speed, approach } }` (Hunter tree, the snake's `lurk.luau`; off by default). While its target is held in a pair scene the mob isn't in (`Conditions/Hunter/Lurking`), `States/Hunter/Lurk` keeps it `band` studs from the target's body (torso, not a shifted root), facing it. Now and then it slides in to `reach`, plays `animation`, deals `damage` through `CombatService:SceneStrike` at `windup` (`Attacks.Nip`) and backs out. The snake backs off the seizing player and nips at it. Types: `MobTypes.Lurk`. |
| `stance` | `{ range, leave, enter, exit, enter_speed, exit_speed, blend }` (Hunter tree, the snake's `stance.luau`; off by default). A combat posture: once its target is within `range` the `Stance` state stops it, faces the target and plays `enter` (the snake coils up, hissing); once the target is gone or past `leave` it plays `exit` (uncoils back to the ground). `Blackboard.Stanced` holds the posture, `Engaged<Key>` animations follow it, and abilities with `posture` are gated by it. The ability branch runs before the shift, so a `posture = "ground"` ability gets its roll at the edge of `range`. `dash.flank.posture = "ground"` drops it out of the stance to flank a blocking target: it always runs round facing its path (the snake slithers round), and the tree coils it back up after. Types: `MobTypes.Stance`. |
| `clip_visuals` | Animation key → `visuals` method (off by default). `Body/Animation:Visual` fires it as that clip starts (locomotion or `PlayAction`) and on every `DidLoop`, at the clip's playback speed, skipped while culled or limp, and never the same visual twice within `ShotGap` (0.25 s), since a locomotion switch replays its clip. An entry `{ visual, every, below }` waits at least `every` seconds instead (for an effect that outlasts a short loop), and fires only while a flying mob is lifted at most `below` studs (floor dust: the MockingJay's `WingFlap` is `below = 6`, so it kicks dust taking off and landing, not at cruising height). Each method's own `OneShots` frame then lands on the authored marker. The TrackerBee: `Idle` → `Hover` (ground smoke), `Run` → `Fly`. The MockingJay: `CryStart`, `CryLoop` and `FlyCry` (`every = 2`, matching their 2 s emitters), `Peck`, `Land`, and every flight clip (`EngagedIdle`, `EngagedWalk`...) → `WingFlap`, at Fly Idle's `wi` frame. |
| `alert` | `{ animation, speed, hold, visual, cooldown, loop, loop_hold }` (Hunter tree; off by default). On getting a fresh target it stops, faces them and plays `animation` once (`Conditions/Hunter/Alerting` → `States/Hunter/Alert`) before anything else, then, with `loop`, holds that clip facing them for `loop_hold` seconds (rolled): the TrackerBee's rage (`alert.luau`). A new target within `cooldown` seconds of the last alert skips it. Types: `MobTypes.Alert`. |
| `swoop` | `{ first, every }` (Alarm tree; off by default). Seconds (rolled) to the first attack run after it spots someone, then between runs. `Conditions/Alarm/SwoopDue` holds the run open until an `attack` lands: from the air it `Land`s, closes in with `Chase` (at `chase_speed`, slowing to `walk_speed` inside `chase_walk_within` studs), throws one `attack`, then the tree takes it back into `Flit`. A cry falling due goes first. The MockingJay had one (2026-11-22) until Jae made it passive; it no longer attacks. Types: `MobTypes.Swoop`. |
| `flight` | `{ altitude, bob, climb, descent, band, speed, dart_speed, agility, hold, moves, pursue_beyond, pursue_speed, land, land_lift, land_settle, pace }` (off by default). `Body/Movement/Flight` lifts the mob by raising its Humanoid's `HipHeight` toward `mob.Altitude` (set by states) at `climb`/`descent` studs/s, stepped every frame before `Motion`. While lifted more than half a stud `Animation:Engaged` is true, so the `Engaged<Key>` clips are its flight set. With a target, `States/Alarm/Flit` (folder: `init`, `Config`, `Moves`) harries them instead of a fixed orbit: one move at a time, picked by weight from `moves` and never the same twice running: `drift` (sideways round them at `speed`), `retreat` (back out past `band`), `dart` (in to 60% of the near edge at `dart_speed`), `hover` (hang in place for `hold` seconds), `sweep` (over to the far side at `dart_speed`). It faces the target on every move but the sweep, so locomotion plays the flight set by direction (`Fly Left`/`Right`/`Backwards`/`Idle`); a sweep turns into the flight (`Fly Forward`/`Fast`). It curves onto each new heading at `agility` rad/s, chasing a point a few studs ahead, and each move picks its own height, `altitude` plus `bob`. A move ends on reaching its point, after its hover or after 3.5 s. A new move is one function in `Flit/Moves` and a weight in `moves`. A target past `pursue_beyond` ground-plane studs (default: the band's far edge + 8) gets the forced `pursue` move: it drops what it was doing and flies them down unfaced at `pursue_speed` (`Fly Fast`) until it is back inside the band. `States/Alarm/Land` sets the altitude to 0 and plays `land` once the lift is down to `land_lift`, then moves on `land_settle` seconds into the clip (default: its length), fading the clip out under whatever comes next. While airborne and stopped (a hover, an air cry) its locomotion is `Fly Idle`; the air cry clips carry no wing poses, so `Fly Idle` keeps the wings beating under them. `pace` is the studs/s its flight clips play at 1x: while airborne the walk/run pick and the playback match use `pace` and twice it instead of `walk_speed`/`run_speed`, so the wingbeat speeds up with the move's speed. The MockingJay cruises 32 up (±4; Jae, 2026-11-22), 14–26 studs out on the ground plane, drifts at 16 and darts or sweeps at 26 (`Fly Fast` past 20), pursues past 34 studs at 30, climbs at 14 and descends at 16, starts `Land` 6.7 up so it touches down on the clip's `land` frame, and runs off 0.6 s into it (`land_settle`). Types: `MobTypes.Flight`. |
| `cry` | `{ start, loop, finish, air, air_finish, call, hold, air_hold, every, radius, kinds, shake }` (Alarm tree; off by default). On the ground `start` → looped `loop` for `hold` → `finish`; in the air the looped `air` for `air_hold` → `air_finish`, calling at once. With `air` it takes off first if it is on the ground (`Conditions/Alarm/CryPoised`) and cries on the wing, hovering at whatever height it started, even if it was dropping in to land; with no `air` it lands first (`Conditions/Alarm/LandToCry`). The first cry on a new target comes at once (`CriedAt` older than `AggroAt`), then every `every` seconds. It is `Armored`, so hits don't cut it. At `call` seconds `Combat/Reactions/Call` provokes every mob within `radius` (only `kinds` if set; the wolf's rally uses the same call for its own kind) onto its target. Players aren't stunned by it and play no reaction (their clips are the answer to its bow now: `greet.answer`). From the call until its loop ends the bird carries `IsCrying` and fires `shake` (the MockingJay's `CryShake` is the wolf screech's shake and 14° FOV widening, held for every player within 90 studs); the cry-loop effects are tied to the same attribute, so they end with the loop.  Types: `MobTypes.Cry`. |
| `greet` | `{ range, circle, flight, distance, startup, bow, hold, answer = { action, object, reach, offset, press, start, loop, duration, spacing, side }, follow, follow_distance, follow_altitude, fly_chance, cooldown, give_up }` (Alarm tree; off by default). A passive bird's visit to a player it notices within `range` (`Conditions/Alarm/Visiting` keeps `Blackboard.Visit` and `Companion`): it flies round them for `circle` seconds (`States/Alarm/Escort`: `Flit` round the `Companion`, with `greet.flight` overriding parts of `flight`), lands, walks up to `distance` studs, plays `startup` then holds `bow` facing them for `hold` seconds (`States/Alarm/Greet`), tags along for `follow` seconds on foot (running to catch up) or, `fly_chance` of the time, at `follow_altitude` (`States/Alarm/Follow`), then leaves them be for `cooldown` seconds. A visit ends early if they walk off past 1.5× `range` or after `give_up` seconds. The MockingJay circles 10 up, 8–14 studs out, bows 3.5–4.5 s, follows 2–4 s, and waits 15–25 s before its next visit. **Answering the bow** (`answer`, off when nil): while it bows, `Combat/Reactions/Prompt` puts an interaction on the bird (`action`/`object` text, taken from within `reach` studs, sitting `offset` from its root, held `press` seconds). It is made with `Interface/Prompts`, so it looks like every other interaction. The first living player to take it (not stunned, ragdolled or in a pair scene) answers: `Combat/Reactions/Gesture` relays `Combat.Gesture` (`Effects/Combat/Gesture`), which stands them `spacing` studs from the bird's root on the line between the two, `side` studs to their right, looking straight down it (`Info.Stand`, `Info.Look`; slid there at `Gesture.Settings.SeatSpeed`, turned at `TurnSpeed`; with no `spacing` they only turn toward `Info.Source`), holds `NoRotate` so shift lock doesn't turn them back, and plays `start` then loops `loop` on their own client for `duration` seconds. The hand-off is timed off the start clip's length (waiting for it to load, resuming it if something stops it early), not its `Stopped`. Nothing holds the player: moving after `Gesture.Settings.MoveGrace` ends it early. The bird squares up to whoever answered (it faces the point `Gesture.Play` returns) and holds its bow until the gesture ends, then the visit carries on; the interaction comes down when it is taken or the bow ends. The MockingJay's is "Bow to Mockingjay", 10 studs, `Player Jay Startup` → `Player Jay Loop` for 3 s, `spacing` 3.9 (measured: the hand reaches 1.9 studs ahead of the player's root, the bowed head sits 2 ahead of the bird's, and the heights already match). Types: `MobTypes.Greet`, `MobTypes.Answer` (`Offer & Gesture`). |
| `startle` | `{ range, near, duration, altitude, speed, distance }` (off by default). An attack near a passive bird spooks it, hit or miss (`Combat/Reactions/Startle`, hooked to `CombatService.Swung` and `RangedService.Fired`): a swing from within `range` studs, or a shot whose line passes within `near` studs of it. It flies off (`States/Alarm/FlyOff`) up to `altitude`, away from the attacker at `speed`, for `duration` seconds; the spook ends any visit and puts the next on cooldown. A bird already alarmed ignores it; a hit that lands provokes it instead (alarm). The MockingJay: 14 studs, 5 for shots, 2.5–3.5 s at 26, climbing to 24. Types: `MobTypes.Startle`. |
| `mourn` | `{ radius, kinds }` (off by default). When a mob dies (`Combat/Reactions/Mourn`, on `Mob.Died`), every living mob within `radius` of its own name (or of `kinds`) is provoked onto the killer (the dead mob's provoker, else `LastProvoker`, else the nearest player) and its cry falls due at once. The MockingJay: 90 studs, so a flock cries together when one is killed. Types: `MobTypes.Mourn`. |

Konsole: `mob <name> [count]` force-spawns one pack in front of you, ignoring zones and caps; `clearnpcs`
removes them. `ai [state|threat|sight|path|vault|team|hunt|why|reselect|calm|prowl|stats|moves|zones] [all]` inspects the nearest mob within
120 studs (every one with `all`); with no word it prints every section but `why`. While `debug` is on, every mob's
status overhead adds two lines: state and target (with threat), then slot, path and vault.

- **`ai why`:** what the nearest mob chose and the checks that led there, every branch above it with the check that blocked it, the rolls still standing, and its last 10 states with how long each lasted and what caused it (`Inspect/Config.History`).
- **`ai moves`:** how often each kind of mob entered each state since the last `ai moves`, and per minute. Ask once to reset, fight, ask again: that is how to compare a `chance` before and after.
- **`ai hunt`:** what the pack's hunt is doing, and what each wolf hears, smells and creeps up on.
- **`ai prowl`:** sends the pack hunting now, without waiting for its rest.
- **`noise [kind] [loudness%] [seconds]`** (also `talk`, `voice`): makes you a noise, so `noise voice 60 3` is three seconds of normal talking with no microphone. Any kind works, such as `noise glass`.

### Noise, voice chat and reckless play

- **The board** (`World/NoiseService`): `NoiseService:Make(kind, source, position, loudness)` puts up a noise for a few seconds, and anything may listen. It knows nothing about mobs.
- **Kinds** (`NoiseService/Kinds/<Name>`): how long one lasts and how much it adds to `Racket`. A new kind (a cannon, a horn) is a new module plus a line in a mob's `hearing.kinds`.
- **Sources** (`NoiseService/Sources/<Name>`): each listens to one system and calls `Make`, so those systems know nothing about noise.
  - `Feet`: running and hard landings, measured by the server from positions. Walking, crouching, swimming and a normal jump are silent.
  - `Fighting`: swings, and blows that land. Mobs' own attacks are silent, so one pack doesn't call in the next.
  - `Shots`: the bowstring (quiet), and where the arrow or thrown weapon comes down.
  - `Glass`, `Building`, `Gunfire`: a broken pane, a placed tent or campfire, the carrier's guns.
- **Racket** (`NoiseService/Racket`): how much noise one player has made lately, 0 to 1.
  - Every noise adds to it, and it makes their next one carry further. It holds 2.5 s, then dies down over 12 s.
  - **Measured:** a wolf hears a sprint from about 85 studs as it starts, and from 280 after 11 s of it.
  - Voice is left out of it.
- **Nobody's noises** (landed shots, glass, gunfire) have no source: a mob goes to look there and never learns who caused it.
- **Voice** (`Character/VoiceHandler`): only the speaker's own client can read their microphone.
  - It measures loudness from an `AudioAnalyzer` and sends one number while they talk, never sound.
  - The server clamps it, limits the rate and places it at the sender's own character.
  - `Config.Quiet` and `Config.Loud` set which decibels count as a mutter and a shout. A real microphone works (Jae); the range is untuned.
- **Trust:** a cheating client can stay silent or claim to shout. It can't make someone else heard.

### How wolves hunt

- **They find people honestly:** by scent, sight and sound, never by knowing where a player is.
- **A hunt:** one howl, then silence. They walk in file, stop to smell the air, and follow any fresh trail they cross.
- **The approach:** unseen, they creep to within 27 studs. The mark and the heartbeat come with the charge.
- **Hearing:** a shout brings them from 450 studs and enrages them inside 110. A murmur carries 70% as far.
- **Reckless play brings them too:** running, fighting, hard landings and building, further the longer it goes on (`Racket`).
- **Ways out:** cross water to break the trail, keep looking round, walk rather than run. A thrown weapon or a broken pane sends them to look there.
- **Out of reach:** they try every side of a perch, look up and growl, wait, then drift off one by one. A ramp or stairs only delays them.
- **Seen staring:** heads low, growling. The growl stops as they charge.

### How a mob fits the ground

- **Colliders:** `Body/Rig` gives every mob a ball at the hips, and long ones a second at the chest (`MobChest`). A long box jammed at the foot of a ramp.
- **Leaning:** the server leans the colliders, each client the body (`MobPoseHandler/Slope`). It climbs slopes up to about 42°.
- **`MobPoseHandler`** also bends the spine into turns, lifts the head before a slope, turns it aside from walls (`Avoid`), and draws eyeshine and the growl.
- **Traps:**
  - A playing clip clears `Motor6D.Transform` every frame, so the lean is set again before each physics step.
  - A mob's `AssemblyLinearVelocity` reads 0 on clients. Measure speed from where it was.
  - `Vault.Plan` counts only when the mob means to go fast enough to hop.

---

## Adding a mob

1. **Model.** Put the rig at `ServerStorage.Mobs.<Name>`. It needs a `PrimaryPart` facing forward
   (look vector = head). Any rig works: skinned (AnimationController + Bones) or Motor6D.
2. **Animations.** Publish them to the **group that owns the game** (otherwise they will not play live) and put the
   `Animation` instances in `ReplicatedStorage.Storage.Animations.Mobs.<Name>`. Until then, Studio plays them from
   the template's `AnimSaves`. Keep big AnimSaves models out of the Workspace: they hang play-test teardown.
3. **Entry.** Make a folder module `Libraries/MobLibrary/<Name>/`, using `Wolf/` as the reference.

   - **Each child fills the key named after it.**
     - `MobService/Config.Gather` assembles the entry before it is resolved over `Defaults`, so consumers still see one table.
     - A child ModuleScript becomes that key's value; `attack.luau` is the entry's `attack`.
     - A child Folder becomes a table of its children; `abilities/maul.luau` is `abilities.maul`.
     - A module with children of its own is assembled the same way, so a large ability can split its `cinematic` out too.
   - **One concern per module.**
     - `init.luau` holds identity and the small settings: `template`, `scale`, `health`, speeds, `spawn`, `visuals`, `rig`.
     - `attack`, `rally`, `feed`, `ragdoll` and `animations` each get their own module.
     - Every ability is its own module under `abilities/`. The module name is the ability key the rest of the config refers to (`grab = "leap_grab"`, `Then = "leap_grab"`, a morph's `leap_distance`).
   - **A key set twice is an error.** Defining `attack` in `init.luau` and also as `attack.luau` fails the spawn, naming both places.
   - **Override only what differs from `Defaults`.** Folded together, a small mob looks like:

   ```lua
   return {
       template = "Bear",            --@ ServerStorage.Mobs model
       scale = 1,
       health = 200,
       run_speed = 22,               --@ Anything in Defaults can be overridden
       attack = {
           damage = 18,
           animations = { "Swipe1", "Swipe2" },   --@ Played in order, one per attack
       },
       pounce = false,               --@ Turn a shared behaviour off
       pack = false,                 --@ Ignores turns and attacks freely; it still rings the target and shares grab reservations
       hurt_animations = { "Hurt1" },
       animations = {                --@ Key -> Animation name; Idle/Walk/Run drive locomotion
           Idle = "BearIdle", Walk = "BearWalk", Run = "BearRun",
           WalkLeft = "BearWalkL", WalkRight = "BearWalkR", WalkBack = "BearWalkB",
           Swipe1 = "BearSwipe1", Swipe2 = "BearSwipe2", Hurt1 = "BearHurt",
       },
   }
   ```

4. **Spawn it.** `mob Bear` in the Konsole, or a Part tagged `MobZone` with attribute `Mob = "Bear"`. Optional
   attributes: `Cap` (most per wave), `Respawn` (seconds after the last kill) and `Team` (share one pack
   across zones). Group size and respawn default to the entry's `spawn` table.
5. **Check it.** Reach and spacing come from the body size; set `attack.reach` if the head sits far ahead
   of the body's middle. If two directional clips swing the body around when they cross-fade, list them in
   `animation_exclusive`.
6. **Death ragdoll (optional).** Add a `ragdoll.luau` module returning `{ segments = { … } }`. With none, the
   mob just stops where it died. `GlobalFunctions/Combat/BoneRagdollService` builds the body when the mob
   dies, so a new mob needs only the table.

   - **How it works:** the server builds an invisible part (segment) for each part of the body, from the
     bone positions at the moment of death, and joins them with limited ball sockets. It welds the mesh
     root (the part the bones live under) and the `HumanoidRootPart` to the first segment, then simulates
     the body. Each client sets every listed bone to follow its segment once per frame (`Pose`).
   - **Segment keys:**
     - `from` and `to` are the bones the segment spans.
     - `parent` is the segment it hangs off, jointed at `from`.
     - `drives` lists the bones it places; it defaults to `{ from }`.
     - `across` is the thickness in template studs (a number or a `Vector2`); the model's scale is applied
       on top.
     - `padding` adds to the length.
     - `round = true` makes the segment a cylinder along its length, for torsos.
     - `cone` and `twist` are the joint limits, in degrees from the pose at death (50 and 25 when left out).
     - `friction` is the joint damping, as a share of the torque gravity puts on the segment held out level
       (`Settings.Friction`, 0.05). It scales with the segment's mass and length, so a rabbit's leg hangs as
       loose as a wolf's; per unit of mass alone, small limbs were held about eight times stiffer.
     - `chain = { bone, bone, … }` in place of `from`/`to` makes one segment per bone in the list, named
       `<name>1`, `<name>2`…, each hanging off the one before and driving its own bone. `across` may be
       `{ first, last }` to taper along it, `padding` lengthens the last link, and `drives` adds bones to the
       first link. Skipping bones in the list is fine: a skipped bone rides the link before it. Hang
       something off a link by its name (`parent = "Tail4"`).
   - **Choosing segments:**
     - Make the first segment the hips; everything else hangs off it.
     - Each bone a segment drives takes its children along rigidly. So list only the bones where the body
       should bend, and every root-level bone that isn't under the spine. The wolf's hind legs are IK roots
       straight under `RootPart`, so `Thigh`, `Shin` and `Toe` are each driven.
     - **Nothing stays stiff (Jae, 2026-11-22):** give every joint that bends in life its own segment.
       Limbs bend at each joint down to the paw or foot; tails, ears, wings, antennae and a snake's whole
       spine are chains. A limb as one segment stays frozen in the pose it died in.
     - A limb whose last bone has no child can end on its IK control bone instead: the rabbit's legs are
       chains `Thigh` → `Shin` → the root-level `Toe`.
     - **Check that the mesh follows.** A rig can carry two bones in the same place and skin the mesh to
       only one. The rabbit's ear segments fell while its ears stood up until they also drove
       `Head.001`/`Head.002`. Look at the body in play, not only at the segments.
     - **Current bodies:** rabbit 16 segments, frog 17, snake 17, MockingJay 28, wolf 26, TrackerBee 34.
     - To list the bones with their positions, run a bone dump over `ServerStorage.Mobs.<Name>`.
   - **Collisions and replication:** segments take the body's collision group (`Mobs`), so they hit the world but
     not players, other mobs or each other. Only in a group that collides with itself does the build add a
     `NoCollisionConstraint` per pair. The model gets a `BoneRagdolled` attribute, which `ChronoConfig` pauses
     Chrono on; otherwise clients would keep moving the root.
   - **Lifetime:** the body stays for `corpse_time` (3 s by default).
   - **Knockdowns (optional):** `knockdown = true` in the same table makes finishers, pushes and tackles
     ragdoll the living mob too, then stand it back up (see Finishers). While it is down,
     `Animation:SetLimp` stops every clip, so the Animator doesn't fight the posed bones; with no get-up
     clip it snaps upright.
   - **Knockdown arc:** the throw sets every segment to the launch velocity (`direction × speed + up × lift`)
     and tumbles it by `spin`. Until it lands (falling, with ground within `LandReach` under the first
     segment) it falls at the finisher's `gravity`, or `BoneRagdollService.Settings.AirGravity` (0.55, as
     RagdollR6's air profile) when none is passed. So a push throws a mob in the same arc it throws a
     player (about 2.2 studs high and 14–15 studs long), and a combo finisher (`gravity` 1) at full gravity, like a player.
   - **Which mobs:** the rabbit, frog, snake and MockingJay have `knockdown = true`. The wolf and the TrackerBee,
     the big ones, keep their ragdoll for death.
   - **A flying mob** knocked down drops out of the air; `Body/Movement/Flight` holds its lift at standing while it
     is limp, so it climbs again from the ground after it gets up.

7. **A passive mob (prey).** Use `Rabbit/` as the reference.

   - **Brain:** `tree = "Prey"` in `init.luau`, with `pounce`, `dash`, `pack` and `search` set to `false`.
   - **Behaviour modules:** `evade.luau` (who it runs from, how far, which mobs count as predators) and,
     if it sleeps, `sleep.luau` with its lie/loop/wake clip keys. Both are typed against
     `GlobalFunctions/Character/MobTypes`.
   - **Death and knockdowns:** `ragdoll.luau` as in step 6; the rabbit's is seven segments sized for its
     0.6 scale, with `knockdown = true` so hits and pushes ragdoll it.
   - **Scale is absolute** (`Model:ScaleTo`): a template authored at another scale (the rabbit's is 0.6)
     keeps its size with `scale` left out; setting it rescales from 1, not from the template.
   - **Konsole:** `mob Rabbit` spawns one group in front of you, so most bolt at once and some wake.

8. **A mob with a combat stance.** Use `Snake/` as the reference.

   - **Posture:** a `stance.luau` gives it a ground posture and a stance it shifts into within `range` (`enter`
     clip) and out of past `leave` (`exit` clip).
   - **Clips per posture:** `Engaged<Key>` animations are the stance set: idle, movement, dashes and flinches.
   - **Moves per posture:** `posture = "ground"` or `"stance"` on an ability.
   - **Paired clips authored with both roots together:** the victim's clip carries their body several studs
     off their root (the snake's ~7.8). Stand the attacker `Spacing` away, as when it struck, and `Victim.Shift`
     the victim's root forward onto the attacker's authored root (`Spacing` minus the mob root's offset from the
     authored one), so the body stays where it was hit. Measure each scene on the client: the snake's coils want
     `Attacker.Shift` 0.59 up, its latch doesn't.
   - **Chains:** a `follow_up` ability holds a second scene that only a `Then` reaches. A victim-only clip after
     a scene (the snake's seizing) is an outcome clip: `TimeoutOutcome` at the end of a fixed `Duration`, with
     `Outcomes.<name>.Victim`.

9. **A flying mob.** Use `TrackerBee/` (always hovering) and `MockingJay/` (lands and takes off) as references.

   - **Hovering at its authored height:** the TrackerBee's meshes hang above its root as animated, so it needs no `flight`; its hit lines take a negative `reach_height` (-3.5) because its root hovers above a player's.
   - **Taking off:** a `flight` config and a tree that sets `mob.Altitude` (`Alarm`'s `Flit` and `Land`); the flight clips are the `Engaged` set.
   - **Paired clips authored roots together, attacker hovering:** the scene already stands the mob at its own root height, so `Attacker.Shift` only needs the offset between the mob root and the authored `RootPart` on the ground plane (the bee latch: `(0, 0, 1.093)`).

A new *behaviour* (not a new mob) is a new state/condition/action module under `Brain/`, used from a tree.

---

## Morphs

A morph lets a tester play a mob first-hand, to line up its sounds, check its visuals and feel its
timings from the player's side. `morph Wolf` in the Konsole turns you into the wolf; `unmorph` (or
`morph off`) turns you back where the wolf stood, with the weapons you had.

| Piece | Where | Does |
|---|---|---|
| Entry | `Libraries/MorphLibrary/<Name>.luau` | Which mob it borrows from, its controls, test clips and morph-only tuning |
| Types | `GlobalFunctions/Character/MorphTypes.luau` | `Entry`, `Shot`, `Hold`, `ClientProfile`, `Ability`, `AbilityResult` and the bite/dash specs, shared by server, client and every entry |
| Server | `Services/Mobs/MorphService/` | `init` (Morph/Unmorph, remotes), `Profile` (entry + resolved mob config, cached), `Swap` (body, possession, weapon stash and guard, placement), `Strike` (checks and lands reported bites; shared swing gate and victim sweep), `Abilities` (ability tools and their server-run use), `Types` |
| Client | `Controllers/Character/MorphHandler/` | `Session` (one per morph), `Animator`, `Locomotion`, `Properties` (speed and jump under statuses), `Landing`, `Burst` (dash and leap mover), `Lunge` (soft-tracked bite lunges and leaps), `Input`, `Abilities` (tool clicks, miss follow-up, cooldown labels), `Hurt`, `Visuals`, `Targets`, `Types`, and `Actions/<Name>` found by name |

Morph modules are annotated (no `--!strict` header) and pass `luau-lsp analyze` with no errors (see "Type checking a morph").

How it works:

- **The body is the mob's own prototype** (`MobService:GetKind(...).Prototype`, via `Rig.Spawn`), so its
  collider, HipHeight, clips and scale are exactly what the AI wolf uses. It becomes `player.Character`
  and the player owns its physics, so Roblox's own controls move it, Space jumps (`jump` is the push), and
  Chrono replicates it like any player.
- **The human is destroyed, not parked.** Chrono destroys a player's previous character model when a new
  one registers, so the morph can't swap back to it. `unmorph` calls `LoadCharacter` and places the new
  body where the morph stood. Weapons wait in `ServerStorage.MorphStash.<userId>` in between.
- **Player systems step aside.** The character carries a `Morph` attribute (`CharacterService.MorphAttribute`).
  `Load` only runs `InitCharacter` on runners with `Morphs = true` (Camera, Position, Knockback,
  StatusDisplay, Morph), and `InputHandler` drops every action table without `Morphs = true`. Movement,
  combat and properties handlers don't touch a morph.
- **`LoadCharacterAppearance` resets every character to player defaults**, so the morph re-applies its
  body when `CharacterLoaded` (`CharacterProfile.LoadedAttribute`) is stamped.
- **Numbers come from the mob.** The server resolves the MobLibrary entry over `Defaults` (bite specs
  through `Attacks.Spec`, speed-scaled windups) and hands the client what it needs as JSON in the
  `MorphProfile` attribute. Walk and run default to the mob's, so footsteps match the AI's gait.
- **Bites go through the same server checks as a player's swing.** The client times each bite from its
  windup, finds victims along the reach line in `World.Live`, and reports them with its root (`PositionService.Pack`).
  `Strike.Swing` refuses while hit-yielded, opens the swing with `BlockService:BeginSwing` and fires
  `Swung`; `Strike.Land` takes only victims in `World.Live` that aren't hit-immune, accepts the reported
  root for lag compensation, checks `PositionService.SurfaceDistance` against reach + radius, then lands
  through `Attacks.Hit` (knockback or launch, damage, hit broadcast) and fires `Provoked`, so mobs react.
- **Visuals play through the mob's own visuals module**: locally at once, relayed to everyone else
  through `EffectService` (`SkipSender`). A shot's `hold` sets its attribute (e.g. `IsScreeching`)
  locally and on the server, so attribute-gated visuals like the screech shake run for everyone.
- **Statuses act on a morph as they would on a player, scaled to its own speeds** (`Properties`).
  `StatusLibrary` speeds are absolute human values (ShiftLock 10, IsSprinting 30), so each frame the morph
  resolves the same statuses at the player's base speeds twice: once with everything, once with only its
  own movement statuses (`Config.OwnStatuses`: ShiftLock, IsSprinting, IsAttacking). The ratio scales its
  own walk, run or step-in. A stun stops it, a guard break slows a walking wolf to 4/10, sprinting still
  outranks the guard break, and no jump while biting (IsAttacking's JumpPower 0).
- **Jumps share the player's cooldown** (`PropertiesHandler/Config.Jump.Cooldown`, 1.5 s).
  - Every jump is full power; then jumping is off until the cooldown ends.
  - It replaced the per-jump decay, which made spammed sprint jumps too weak to trigger the sprint-jump VFX (`FullJump.MinRise`), so the animation played without its effects.
- **Heavy landings root it like a player** (`Landing`, using `LandComponent/Config`): 3 s or more in the air
  sets `IsLanding`, shakes the camera (`HeavyLand`) and plays the entry's `land_animation`.
- **Actions stop like a player's attacks:** hit-yields, action locks and ragdoll cancel a bite or dash and
  block new ones; death halts every clip and mover.
- **The dash steers like a player's dodge.** It starts in the held move direction (back when standing
  still) and keeps turning toward whatever direction is held, at the player dive's `SprintTurnRate`
  (`DiveComponent/Config`). The clip follows: turning from right to left swaps `DashRight` for `DashLeft`
  at the same point in the clip.
- **Abilities are Tools that run the mob's own ability.** Every entry in the mob's `abilities` table
  (or the entry's `abilities` list) becomes a Tool in the hotbar, named from its key (`leap_grab` →
  "Leap Grab"). Clicking with one equipped uses it; M1 bites only while no ability tool is held.
  The server builds the spec with `Attacks.Ability`, the same call the AI's `Attack` state makes. It
  holds `ability_cooldown` per morph (shown as a countdown on the tool) and sets `IsAttacking` for windup
  + recovery. At the windup it sweeps the reach line and lands through `Attacks.Hit`, so a cinematic
  ability starts the mob's real `PairScene` (WolfGrab with its throw, WolfMaul with its hits). The client
  roots the morph's own walking for the swing, plays the clip, and on a miss crossfades into `miss_animation`
  from the same point, as the AI does.
- **Leaps carry the mob's momentum, capped for the morph** (`Lunge.Leap`, used by ability tools and the final
  bite). At `leap.delay` the client looks for a living target in `World.Live` within the spec's `range` and
  `Config.LeapCone` degrees of the morph's facing (so the camera aims it). With one, it aims `leap.lead`
  seconds ahead, stops `reach` short, and picks the speed to arrive in `Config.LeapArrival` of the airtime.
  With none it leaps straight ahead. Either way an ability covers at most the entry's
  `leap_distance[<ability>]` (the wolf: Leap Grab and Maul both 24); the AI's leaps are uncapped. While
  airborne it bends toward the target at `leap.track` degrees/s, the same soft track the AI uses. It faces
  where it is going under a `NoRotate` status (source `Config.LungeFacing`) until the bite lands; a miss or
  hit ends the leap, and an interrupt stops it dead. AI-only knobs stay skipped: `min_range`,
  `chance`/`retry`, `users` and the pack's `team_cooldown`.
- **Bites lunge and track** (`Lunge.Bite`, the entry's `bite` table). Each of bites 1-3 surges `lunge` studs
  (the wolf: 3) forward in the mob's `step_in_lead` before the hit, as the bite is thrown, easing in and out
  on the mob's `step_in_rise`/`step_in_ease` curve so it neither snaps forward nor carries past the bite. If a living target sits within
  `range` studs and `cone` degrees ahead, it turns toward it at `track` degrees/s and stops
  `Config.LungeDepth` of the reach short of it. In shift lock the camera turns it back once the bite lands.
- **The final bite is Bite4 with a short surge into the grab** (the mob's `combo[4]`): it surges at the mob's
  `leap` speed from `leap.delay`, stopping `reach` short of a target ahead, and a hit plays the WolfGrab and
  throw (`grab = "leap_grab"`, through a guard). It is uncapped by `leap_distance`; the surge is short.
- **Ability results.** The server answers each use with an
  `AbilityResult` (`Rejected`, `Interrupted`, `Missed`, `Landed`). An ability and a bite can't overlap,
  on the client (`Busy`) or the server (`Strike.Free`).
- **A morph can't hold weapons.** A Tool given while morphed goes to the stash; on unmorph the stashed
  weapon replaces the fresh StarterPack copy (a weapon is an identity, not a stack). Setting
  `player.Character` hands the player a new Backpack refilled from StarterPack, so the guard is connected
  after the swap and sweeps that backpack: a copy whose name the stash already holds is destroyed, so
  the original comes back on unmorph. Ability tools are exempt, and `RigCharacter` skips morphs, so equipping
  one never tries to rig a weapon.

Wolf controls: walk in any direction (it faces the camera in shift lock, and runs facing its travel),
**LeftShift** run, **Space** jump, **M1** bite combo (hold to keep biting; bites 1-3 lunge and track, the 4th surges into the leap grab's grab),
**Q** dash (left/right/back clip by direction, steered by the held keys; standing still hops back),
ability tools **1** Leap Grab (15 s) and **2** Maul (14 s), each used by clicking while equipped, and clips **3-0** Growl, Howl, Screech (with its shake), Inspect, Eat,
Maul combo, Grab n throw, Hurt. The tools take the first hotbar slots and the clip keys follow them
(`Config.ShotKeys`, up to 0).

Rabbit controls (`morph Rabbit`): walk (the hop), **LeftShift** run, **Space** jump; no bite, dash or
ability tools. Clips **1-4**: lie down, sleep loop, wake-up, flinch.

## Adding a morph

A morph needs a working mob first (see "Adding a mob"): it borrows the rig, clips, bites and visuals.

1. **Entry.** Copy `Libraries/MorphLibrary/Wolf.luau` to `<Name>.luau`. Keep the `MorphTypes.Entry`
   annotation so a typo in a key shows up in the type check:

   ```lua
   local MorphTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/MorphTypes")

   local entry: MorphTypes.Entry = {
       mob = "Bear",                 --@ MobLibrary entry it borrows from
       walk_speed = nil,             --@ nil keeps the mob's, so footsteps line up
       run_speed = nil,
       jump = 40,                    --@ JumpPower; 0 turns jumping off
       land_animation = nil,         --@ Clip on a heavy landing
       dash = { distance = 12, cooldown = 0.6 },
       controls = {                  --@ Action -> inputs; each action is MorphHandler/Actions/<Action>
           Bite = { Enum.UserInputType.MouseButton1 },
           Run = { Enum.KeyCode.LeftShift },
       },
       abilities = nil,              --@ Mob abilities as hotbar Tools, in this order; nil gives them all, sorted
       shots = {                     --@ Number keys after the tools, in order: clip (+ visual) for lining up SFX/VFX
           { animation = "Roar", visual = "Roar" },
           { animation = "Swipe2" },
       } :: { MorphTypes.Shot },     --@ The old solver needs this cast for an array of differently shaped shots
   }

   return entry
   ```

   - `Bite` plays the mob's `attack.animations` combo with its `attack.combo` timings, so a mob whose attack
     isn't a bite still uses `Bite`.
   - `Dash` needs the mob's `dash` table: `dash.animations` `Left`/`Right`/`Back` (and optional `Forward`).
     Leave `Dash` out of `controls` if the mob has no dash.
   - A shot's `animation` is an `animations` key or a raw clip name in `Storage.Animations.Mobs.<mob>`;
     `visual` is a method on the mob's `visuals` module; `hold = { attribute, from, to, visual }` sets an
     attribute between two markers (or for the whole clip) for attribute-gated visuals.
   - **A mob with no attack or dash** (the Rabbit): leave `Bite` and `Dash` out of `controls`, and leave out
     `bite`, `dash`, `leap_distance` and `land_animation`. `MorphLibrary/Rabbit.luau` is the small reference.
   - Abilities need nothing in the entry: each key under the mob's `abilities` becomes a Tool running
     that ability on its own spec, `leap` and cooldown. List names in `abilities` only to reorder them or leave
     some out; a name the mob lacks fails the morph with a message.

2. **Check the clips and tools.** `morph Bear`, then press each key and use each ability tool on a dummy. A missing clip warns once in the output
   (`[MorphHandler] Bear has no clip ...`) and a missing visual method warns from `ClientEffects`.
3. **A new kind of action** (a pounce, a grab, a howl that buffs) is a new module in
   `MorphHandler/Actions/` with `Began(session, argument)`, optional `Ended` and per-frame `Step`; bind it
   by its module name in an entry's `controls`. If it must hit, report victims to the server the way
   `Bite` does through a new `MorphService` remote, and check it there.
4. **No framework edits** for a new morph: `MorphService` and the `morph` suggestions list it by name.
5. **Type-check it** (below). A new action module types its `session` as `Types.Session` from
   `MorphHandler/Types`.

### Type checking a morph

The `luau-lsp` that ships with the VS Code extension can check from a shell. Build a sourcemap, then
analyze the morph folders:

```
argon sourcemap default.project.json -o sourcemap.json
"%USERPROFILE%/.vscode/extensions/johnnymorganz.luau-lsp-<version>-win32-x64/bin/server.exe" analyze --platform=roblox --sourcemap=sourcemap.json --definitions=@roblox="%APPDATA%/Code/User/globalStorage/johnnymorganz.luau-lsp/globalTypes.None.d.luau" src/ServerScriptService/Server/Services/Mobs/MorphService src/ReplicatedStorage/Modules/Client/Controllers/Character/MorphHandler src/ReplicatedStorage/Libraries/MorphLibrary
```

**ServerStorage is not in the project** (Jae: it's strictly per Studio). Argon never syncs it, so maps, archives and Studio-only scripts there are safe from it. Argon had been writing Studio-only scripts under ServerStorage back into the file as inline entries; applying the file then rebuilt those folders from what they listed and wiped the City map three times. Don't add it back, and edit `default.project.json` only while Argon is disconnected.

Rojo can't read Argon's `$keepUnknowns` key; if `default.project.json` has it, build the sourcemap from a
copy with it renamed to `$ignoreUnknownInstances`. It also reports errors in `MobService/Body/Rig` and
`Senses/Perception`; those are older and not the morph's. Two old-solver habits keep morph code clean: give a local its type
before iterating `x or {}` (`local shots: { Shot } = entry.shots or {}`), and cast arrays of differently
shaped tables.

---

## Player data

`Server/Services/Player/DataService` loads each player's save with ProfileService and replicates it to their client.

- **Lifecycle:** `GameService` drives it.
  - `DataService:Open(player, "Player")` runs on join and yields, so the character is built once data is in.
  - `DataService:Close(player, "Player")` runs on leave and at shutdown.
  - `DataService:Get(player, scope)` returns the live data table.
- **Stores live in `DataService/Config.Stores`**, keyed by scope.
  - Each store names its DataStore and its template (`DataLibrary/TempData`). Every profile is reconciled against the template on load, so new template keys reach old saves.
  - The key is `Config.Prefix .. UserId` (`Reaping0.0.1_<UserId>`). Changing the prefix starts everyone on fresh data.
  - A new scope is a new entry. An optional `DataService/Handlers/<Scope>` module, `(player, profile) -> ()`, runs once after that scope loads.
- **Replication** (`Mirror`): a store with `Replicate = "Data"` mirrors its data under `Player.Data` as Folders and Number/String/BoolValues.
  - The tree is built whole before it's parented, so clients never see it half-built.
  - **Server writes go through the Values.** Setting `.Value`, parenting a new Value or Folder, or removing one updates the profile.
  - Writing the table from `Get` directly saves but doesn't replicate.
  - Array entries are named by index and read back as number keys.
- **Session safety:**
  - The player is kicked with a message if their profile can't load, or if another server takes its lock.
  - Closing it yourself never kicks.
  - `Config.MockInStudio` points Studio at a throwaway mock store. It's off, so playtests read and write the real save.
- **JLoader name trap:** a service method named `Load`, `InitPlayer` or `InitCharacter` is called by JLoader on every service at boot. That's why these methods are `Open`/`Close`.

---

## Clothing

`Server/Services/Player/ClothingService` dresses players in 3D layered clothing: meshes welded over each R6 limb.

- **A set is a Model in `ServerStorage.Clothing`.**
  - It's worn by its name (`Set1F`, `Set1M`, `Set2F`, `Set2M`, `Invigilator`, `Peacekeeper`), or by its number in natural order. Numbers shift when a set is added (`Invigilator` is now 1, `Set1F` is 3); names, which is what gets saved, don't.
  - It holds one Model per limb, named after its slot: `Torso`, `Head`, `LeftArm`, `RightArm`, `LeftLeg` or `RightLeg`, or the limb itself (`Left Arm`).
  - Each limb model has a `Centre` part, standing exactly where that limb goes and sized like it (1×2×1, 2×2×1 for the torso), plus its pieces.
  - Several pieces may share a limb. `Set1F` wears a shirt and a belt, both on `Torso`.
- **Adding a set is adding a model.**
  - Dress an R6 rig in Studio with each limb model's `Centre` on its limb, the way the set should look (`Workspace.UpdatedClothing` holds the four sets on their `R6RigExample` rigs).
  - Drop the set in the folder and save the place. No code changes and no baking: it fits players exactly as it sits on that rig.
  - `Config.Slots` maps limb model names to character limbs. A new slot (a hat on `Head`) is one line there.
- **Where a piece sits** (`Layout`):
  - Each piece keeps its CFrame relative to its limb model's `Centre`, so it's welded to the limb exactly as authored.
  - Welds under a `Centre` are ignored; only the parts' CFrames matter.
  - A limb model that isn't a known slot, or that has no `Centre`, is skipped with a warning. The rest of the set is still worn.
- **Nothing is rescaled** (`Fit`): a piece is worn at its own size and its authored offset. The old mesh-measured widening (`Measure`, `FitScale`) is gone, since the authored fit is the intended one.
- **How it's worn** (`Dress`):
  - Each piece is welded to its limb at its offset from its `Centre`, so on a player it sits exactly where it sits on the example rig (checked: 0.0000 studs off on all four sets).
  - The pieces sit in a `Clothing` Model inside the character, named `Clothing<Piece>` so none shadows a limb.
  - Each is welded to its limb, so it follows animations and ragdolls.
  - Pieces never collide, aren't hit by queries or arrows, and add no mass.
- **Limbs stay visible** (`Config.HideLimbs = false`). Turn it on to hide covered limbs instead.
  - A hidden limb goes fully transparent, including its decals and textures.
  - The original value is kept in a `ClothingTransparency` attribute on that limb and restored when the set comes off or changes.
  - Set a `ShowLimb = true` attribute on a piece (say, a belt over a bare torso) to leave its limb visible.
  - Only the limb's transparency changes, so hitboxes and arrows still hit the body.
- **Helmets hide hair.** Set a `HideHair = true` attribute on a piece (`Peacekeeper`'s `Helmet` has it).
  - The wearer's hair goes transparent while the set is on, including hair that loads late, and comes back when it's off or changed.
  - Leave it off headgear that hair should show around (goggles, a headband).
- **Players' own avatars are stripped** (`Avatar`, `Config.StripAvatar`).
  - Every Accessory, Hat, Shirt, Pants and ShirtGraphic is removed on spawn, with or without a set. `Config.StripClasses` holds the list.
  - Hair stays: any accessory typed `Hair` (`Config.KeepTypes`), or older hair typed `Unknown` whose Handle has a `HairAttachment` (`Config.KeepAttachments`).
  - Any that load late are removed as they arrive. Morph bodies are left alone.
- **The choice is saved to player data** (`Saved`, `Config.Save`).
  - It lives at `Data.CharacterData.Outfit.Set` (a set name, or `""` for none), written through the mirrored Value so the profile follows.
  - A player who never chose wears `Config.Default` (`Set2M`). Nothing is written until they choose, so changing the default moves everyone who hasn't.
  - Each spawn waits for the player's data (up to `Save.Timeout`, 15 s) before dressing. The avatar strip doesn't wait.
  - It's re-applied on every respawn and after a morph turns back. Morph bodies are never dressed.
  - A saved set that's later removed from the folder warns and wears nothing.
- **Console:** `outfit <number|name|off> [player]` (aliases `clothing`, `wear`, `dress`).
  - Examples: `outfit peacekeeper`, `outfit 3`, `outfit set1m Sizzorsx`, `outfit off`.

---

## Combat

Flow of one light attack:

```
input -> CombatHandler:BeginBranch -> LightAttackComponent:Activate
      -> CombatConfig:ResolveAttackTiming      one resolve, everything scaled
      -> AttackService:SwapTrack               animation
      -> broadcastVisual                       weapon VFX, relayed
      -> AttackService:ScheduleHitbox          at impulse cue
      -> AttackService:ScheduleImpulse         lunge
```

`HitboxService` (Voided's library, vendored under `GlobalFunctions/Combat`) polls every
`PreSimulation` until `Dispose`, so lifetime is a scheduled `Dispose` rather than a one-shot query.
Two constraints worth knowing before calling it directly:

- **A whitelist is mandatory.** Its default is `workspace:WaitForChild("Living")`, and this place has
  no `Living` — that call never returns. Pass `workspace.World.Live`.
- **`ActivationTime` is unusable from outside**, since it compares against a clock internal to the
  module. Schedule with `task.delay` instead.

Detection runs on the **attacker's client**; the victim's knockback runs on the **server**.

The attacking client reports the hit to `CombatService` over `ReportHit`, carrying the victim, the
weapon id and the combo index — identifiers, not physics — plus its own root CFrame at the moment of
detection. The server resolves the knockback from the weapon config itself and applies it, so a
tampered client can lie about *who* it hit but not about how hard. It has to be server-side
regardless: the victim is not the attacker's to move, since an NPC is owned by the server and
another player owns their own character.

Reports are dropped if the victim is not a Humanoid Model inside `workspace.World.Live`, is the
attacker itself, is further than `MaxReportDistance`, or repeats within `ReportCooldown`.

### How a knockback moves

A knockback is **not physics**. It is a recipe the server decides once and every machine evaluates
for itself — a start, a finish, a curve and a server-time clock — so every client draws the same
motion at the same moment instead of one machine simulating it and everyone else watching a
delayed replica. This is how combat games keep hit reactions in step, and it is the thing physics
replication structurally cannot do.

`KnockbackService` is the whole of it, shared, so the server and every client run the same code:

- **`Build`** (server) turns a direction and the weapon's knockback config into a recipe. The start
  is the previous knockback evaluated at this instant if one is still running — a chain stays
  deterministic because a trajectory is a pure function of time and nobody has to be asked where
  the victim is — otherwise the reference position. The finish is `start + direction × distance`,
  **blockcast against the map before anyone is told**, so a wall clamps it once, on the server,
  and every client agrees; letting clients raycast locally would desync under StreamingEnabled
  where a far client may not have the wall loaded. `distance` comes from the per-weapon config or,
  absent that, from integrating the same `speed/duration/falloff/rampIn` curve the physics version
  used, so existing tuning carries over.
- **`Evaluate`** is the pure function: recipe + time → horizontal position and how far through the
  facing turn it is. The curve is integrated at a fixed `CurveSamples` on every machine, so every
  machine lands on identical numbers.
- **`Apply`** records the recipe and, where this machine should drive, moves the character every
  frame. Every client draws every victim. The server drives only NPCs, so it must own them: left to
  Roblox, a nearby player's client owns them and fights the server's writes. A one-time
  `SetNetworkOwner(nil)` does not hold. **Welding any part onto an assembly resets it to
  automatic**, and the nearest player takes the NPC a frame later. The ragdoll colliders built
  during adoption do this, and so does every weapon Tool equip. So `GameService` runs a Heartbeat
  guard that re-claims every NPC root in `Live` whose ownership has fallen back to automatic. Without
  it a fresh dummy "warms up": its first knockbacks come up short and wander off the path until its
  first ragdoll happens to re-claim it. Adoption also disables the Humanoid's `FallingDown` state
  on NPCs. A freshly cloned Humanoid often trips into it on its first frame and then won't walk for
  3 seconds. Nothing in the game uses that state, since the ragdoll uses `Physics`. How each side
  moves the character is the whole trick, below.

Three details are what make it hold together:

- **Server time, not packet arrival.** `startTime` is `workspace:GetServerTimeNow()` and every
  frame computes `elapsed` from it, so a client that gets the packet late *joins the motion in
  progress* rather than starting from zero. Start on arrival and every client is offset by its own
  latency — the original problem in a new coat.
- **X/Z only; Y stays live — except over rising ground.** Each write keeps whatever Y physics or
  replication has, so drops off ledges and gravity stay with physics and no client has to solve Y.
  The one exception is ground that rises under the push: with `WalkSpeed` at 0 the Humanoid's own
  step-up does not engage, so the drive probes the ground at each new X/Z and **lifts** the root to
  keep its standing height. It only ever lifts — level or falling ground returns nothing — and a rise
  taller than `MaxStepUp` in a frame is a wall the blockcast should already have stopped short of.
  The rig's standing height (`groundOffset`) is measured once in `Build` and shipped in the recipe,
  so every client follows the slope by the same amount; a victim hit while airborne gets no
  `groundOffset` and Y is left alone for that knockback. `FollowGround` turns it off.
- **The owner moves; everyone else tops up replication.** The owner steps the curve on top of
  wherever it actually is through a `LinearVelocity` constraint (`DriveForce`), with its own walk
  folded in by `VictimInfluence`, so a stunned victim can still shuffle at the stun's `WalkSpeed`,
  a push never yanks them back to the server's slightly stale start, and — because velocity is what
  replicates — other clients receive a smoothly moving body rather than CFrame snaps. Each step is
  blockcast like the lunge's; rising ground lends the constraint its Y axis for the lifting frame;
  the facing turn is an `AlignOrientation` (`FacingResponsiveness`) for the same replication reason.
  A non-owner **never writes the root**: a root a client writes stops receiving replication until
  the writes stop, which is what produced every release pop. It leaves the physical root to
  replication and offsets the *body* through the root `Motor6D` by
  `curve(t) − curve(t − ReplicationLag)`: before the push reaches the replicated stream that is the
  whole push so far, while it runs it is exactly the slice replication has not delivered, and once
  the push has fully arrived it is zero — so the owner's walking arrives through replication
  underneath, the push is drawn current, and there is no handoff to blend and nothing to pop at
  release. The only error is `ReplicationLag` being wrong for a pair of clients, which shows as a
  slight over- or under-draw *during* the push, never a jump at the end. The facing turn is drawn
  the same way, as a yaw offset that shrinks as the replicated rotation catches up.
- **Nothing welded onto a character may carry mass.** The attacker's replication was observed to
  stall for ~0.1s and then jump on every other client, only on swings whose weapon visual had a
  non-massless part: the visual is welded to the root, so the character's assembly mass changed
  mid-lunge. `EffectService:Weld` now forces every part of an effect it attaches to be massless,
  unanchored and non-colliding, so an authoring slip in an asset cannot do this again.
- **The owner's constraints persist.** The `LinearVelocity` (tagged `DriveAttribute`) and the
  facing `AlignOrientation` are created once per root, re-aimed by each recipe, and parked
  (`Enabled = false`, priority cleared) between drives rather than rebuilt, so a chained combo
  changes nothing about the assembly. Anything that reads `PhysicsService.GetImpulse` must check
  `Enabled`, as `LeanComponent` does. A foreign mover on the root — the dive's — is still cleared.

The facing turn is part of the recipe: yaw slerps toward the attacker over the first
`FacingPortion` of the duration. Arbitration survives — the drive stamps `knockback_priority` and
`knockback_until` on the root, and `ApplyImpulse` refuses an impulse at or below that priority
while they are live. The dive builds its own mover rather than going through `ApplyImpulse`, so it
asks `KnockbackService.Active` itself: it will not start while a knockback at or above its priority
runs, and a stun or knockback landing during its wind-up or dash ends it. `CombatConfig:ClearImpulse`
cancels only the character's own steered lunge, never a server knockback, so neither a dive nor a
weapon swap can escape one.

### The attacker's lunge is the same recipe

The forward step a light attack takes is the same recipe. `AttackService` schedules
`KnockbackService.Lunge`, which composes one from the weapon's impulse config and drives it on the
attacker's own client (or on the server, for an NPC it owns) through a `LinearVelocity` constraint
fed the curve's per-frame velocity.

**Everyone else is told too.** Physics replication of a client-owned character — 20Hz snapshots
through an interpolation buffer — cannot carry a 0.2–0.8s burst without stepping, however the
owner produces it; observers saw the attacker stand still and pop to where the step ended. So at the
cue the attacker's client reports `(weaponId, comboIndex, direction)` over `ReportLunge`;
`CombatService` rebuilds the impulse from the weapon config (identifiers only, never the client's
numbers), composes a **non-steered projection** from the attacker's reference position, and
`FireExcept`s it to every other client on the same `Knockback` channel a shove uses. Observers draw
it exactly as they draw a victim — the un-replicated slice of the projection on top of the
replicated position — so whatever steering the attacker actually did arrives through replication
underneath it. An NPC's lunge is broadcast by the server the same way.

The point is stud alignment. A knockback that names no curve of its own takes the attacker's
impulse curve wholesale — `speed`, `duration`, `falloff`, `rampIn`, `distance` — so the shove and
the step that delivered it integrate to the **same distance by construction**, sample for sample.
Attack speed scales `speed` up and `duration`/`falloff`/`rampIn` down on both sides together, which
leaves that distance invariant. A weapon that wants the shove longer than the step sets one on the
knockback explicitly.

The lunge is **steered**, and that is deliberate. Only the victim's shove has to be deterministic —
every client draws it. The lunge is drawn by one machine, the attacker's, so it is free to respond
to input: the curve's speed is spent along the character's *live* look each frame rather than a
line fixed at the cue, and their own walking is folded in by `influence` (walk velocity × the
weapon's factor). `AutoRotate` is left on for it, because the Humanoid turning the root toward the
move direction is exactly what steers it. Holding the attacker rigidly on a line for the swing read
as clunky, and an attacker who moves while attacking was never going to stand still to stay
aligned with their victim.

So the alignment claim is precise: with **no input**, step and shove cover identical studs. With
input, the attacker deviates by their own choice. A steered recipe has no fixed finish to clamp, so
it blockcasts the step it is actually about to take every frame instead; and because its path is
not a function of time, a knockback or lunge chained after it starts from the live root rather than
from an evaluation.

Arbitration between a lunge and a knockback on the same character goes by `priority`: equal or
higher replaces, lower is refused while the current one is still running. Server recipe ids only
order server recipes against each other, so a client-built lunge never blocks a knockback the
server sends for that character.

The attacker still learns of the *victim's* recipe one hop late. Because it is a pure function of
the attacker position, the victim position and the weapon config — all of which the attacker's
client has at detection — it could start the identical motion immediately and reconcile when the
server's copy lands; that is a follow-up once the base is verified in play, not part of this.

### Ruled out

Network ownership is **not** transferred. Three variants were tried, recorded here so they are not
tried again blind:

- **Handing the victim's root to the attacker** made the attacker's swing land immediately, but the
  handback jittered the victim, and a combo degraded further with every hit. Tightening the hold
  reduced it but could not remove it, because a client that does not own its own character will
  always fight the replication coming in.
- **Leading the victim ahead of their replicated position on the attacker's client**, on top of
  physics, did not measurably improve what the attacker saw. It had no agreed end state to
  reconcile against, which is exactly what the recipe above provides.
- **Physics knockback simulated by the victim alone** was the baseline. It was never the problem,
  only the thing the other two tried to improve on — and the reason the attacker saw every hit a
  full round trip late.

### Reference positions

Where the push is aimed is a separate question from who simulates it, and it comes from
**reference positions**.

`PositionService` (a GlobalFunctions module, so any controller can reach it) holds that. Every
client streams its own root CFrame over `CombatService.ReportRoot` — packed as six plain numbers,
throttled to `ReportInterval` and skipped entirely below `MinDelta` studs of movement. The server
accepts a report only if every number is finite and it lands within `MaxDrift` studs of the server's
own view of that root. `PositionService.Reference(character)` then returns the reported position if
it is younger than `Staleness`, and the live root otherwise, so a withheld, stale or rejected report
degrades to exactly the old behaviour.

This matters because the server's view of both characters lags each client's by their ping, and the
attacker is mid-lunge when the hit lands. Deriving the knockback direction from stale positions aims
the push slightly wrong. The reference positions fix the aim; they do not touch the round trip.

The gate is deliberately narrow: a report can only re-aim a push inside a `MaxDrift` envelope around
where the server already knows that character is. It cannot move anyone, pick victims, change
damage, or extend reach — the `MaxReportDistance` plausibility check still runs against the real
server roots, not the reported ones.

The mover is a `LinearVelocity` in World space with `ForceLimitMode.PerAxis`, so `MaxAxesForce`
carries the per-axis meaning `BodyVelocity.MaxForce` used to and `lockToHorizontal` still leaves Y to
gravity. `LinearVelocity` is a `Constraint`, not a `BodyMover`, and needs an `Attachment`:
`PhysicsService.ImpulseAttachment` prefers the rig's own (`RootAttachment` on R6,
`RootRigAttachment` on R15) and only creates one as a fallback, keeping it rather than troving it so
two systems cannot destroy each other's. Anything testing for an active impulse should ask
`PhysicsService.GetImpulse`, **not** `FindFirstChildWhichIsA("BodyMover")`, which no longer matches.

### Facing

A hit turns the victim to look at whoever threw it. `ApplyImpulse` takes a `facing` direction and
builds an `AlignOrientation` alongside the mover, sharing the same attachment, living exactly as long
as the impulse. It is flattened to horizontal, so it is yaw only and never tips anyone over, and it
suppresses `Humanoid.AutoRotate` while it runs — otherwise the Humanoid turns the character back the
moment they have any move input.

`PositionService.Aim` gives `CombatService` two directions. The throw follows the attacker's look, so
a hit goes where the swing was aimed however far off its centre the victim stood (a victim behind the
attacker is thrown along the attacker → victim line instead). The facing is the negated attacker →
victim line: the victim slides back while facing the attacker, which is what the hit reactions are
animated against. Per weapon and per combo, `face` turns it off and
`faceResponsiveness` controls how sharply the turn is taken — a lower number reads as a stagger, a
higher one as a snap.

`AutoRotate` is restored from an attribute rather than a captured local, and only by the last impulse
still standing. Overlapping hits would otherwise each save what the previous one left behind and
restore `false` forever.

Nothing calls `PhysicsService.ApplyImpulse` any more: knockback and the light-attack lunge are
recipes, and the **dive dash** builds its own `LinearVelocity`. It drives its falloff on
`RenderStepped` on a client and `Heartbeat` on the server, so it works on either side. It reads nothing off the controller but `.Character`, which
is why the client handler can pass a plain `{ Character = victim }` for a character it does not own
a controller for.

Damage and hit validation do not exist yet — `CombatService` is where they go.

### The attacking dummy

`Server/Services/Combat/DummyService.luau` gives any non-player model in `World.Live` a melee brain, so
stun, knockback and impulse numbers can be tuned against a victim that hits back without a second
person. It is off until asked for: set the model's `Aggressive` attribute (tick it in Explorer during
a playtest, or `aggro on` in the console), or author `combat.aggressive = true` in its NPCLibrary
entry.

The brain runs on the server and reuses the player pipeline end to end. The nearest player inside
`aggro_range` is chased with `MoveTo` (Humanoid `AutoRotate` steering); inside `attack_range` it
stops, turns onto them through an `AlignOrientation` on the root — never a CFrame write, which
replicates as a snap — and swings light attacks on `CombatConfig:ResolveAttackTiming`: same
animation, `AttackService` ease-out, weapon visuals broadcast, `HitboxService` volume and
`CombatService:ApplyKnockback` a player swing goes through. Hits chain at the player's own pace,
`max(duration, cooldown)`, through the weapon's full combo, then rest `attack_interval` after the
finisher; `ComboTimeout` resets it exactly as it resets a player. A stun or knockback on the dummy
interrupts its swing and holds it still, and its `WalkSpeed` follows `StatusLibrary` through
`StatusService:ResolveProperties`, so a stunned dummy slows exactly as a stunned player does.

**Weapons.** `combat.weapon` (or the `Weapon` attribute, swappable mid-fight) names a WeaponsLibrary
entry. The brain parents a Tool of that name into the character, so `ServerController` rigs it the
same way it rigs a player — the rigs are authored against R6 limbs, which is what the dummy is — and
`EquippedWeapon` resolves the animation set: `<Weapon>Attack<N>` per hit and `<Weapon>Idle` as its
stance between swings. Melee is unarmed, so it has no stance. A weapon missing an attack track warns
once and skips that hit rather than erroring.

Tuning lives in `Libraries/NPCLibrary/<Name>.luau` under `combat` (`weapon`, `aggro_range`,
`attack_range`, `attack_interval`, `chase`, `aggressive`). Each has a model attribute override —
`Weapon`, `AggroRange`, `AttackRange`, `AttackInterval` — read every frame, so a value can be
changed live in Explorer mid-fight. Left unset, `attack_range` is **derived from the next hit's
hitbox**: `|offset.Z| + half-depth` (radius for Sphere/Cylinder) minus `ReachMargin`, resolved per
combo index, so a wider finisher swings from further out and a per-weapon number never has to be
kept in step with the hitbox. Set it only to force a distance. It lunges with each swing
exactly as a player does — `KnockbackService.Lunge` runs on the server for a character it owns — so
the step and the shove cover the same studs and the target stays in reach through the combo.

### Finishers

The final hit of every combo (`timing.is_final`) is a finisher: instead of a knockback recipe it
**launches and ragdolls** the victim, player or NPC. `CombatConfig` gives every weapon
`DEFAULT_FINISHER` — `ragdoll` 1.5s, `speed` 40, `lift` 32, `spin` 540 — and a weapon's
`finisher = { ... }` overrides any key, while `finisher = false` turns it off. The launch is a
RagdollR6 fling: one impulse on the upper torso brings the body to the launch velocity, the limbs
trail on their own (relaxed muscles, limb drag), and `spin` then sets the torso tumbling backward at
that many degrees per second. `spin = 0` leaves the tumble to the off-centre hit.

- **A finisher falls at full gravity.**
  - RagdollR6's air profile (`Profiles.luau`, `AIR.gravity` 0.55) lifts every airborne ragdoll against gravity, which made finishers hang in the air.
  - `finisher.gravity` (default 1) is handed to `RagdollService.Ragdoll`. It stamps it on the rig as `RagdollGravityScale`, which RagdollR6 reloads live, and clears it when `IsRagdolled` ends.
  - At 1 the body also lands where the server's `TrajectoryService.PredictLanding` (full gravity) says it will.
  - Other ragdolls (push launches, mob throws, deaths) pass no gravity and keep the profile's 0.55.
  - Bone-ragdolled mobs (`ragdoll.knockdown`) follow the same rule through `BoneRagdollService.Knockdown`'s `gravity` (default `Settings.AirGravity` 0.55), so they arc like a player.

`CombatService:ApplyFinisher` cancels any push still running on the victim, applies `IsRagdolled`
for `ragdoll` seconds and `IsStunned` for the same `ragdoll` seconds (so every existing stun gate holds
through the ragdoll), and broadcasts `Launch(victim, velocity)` with `direction × speed + up × lift`.
A ragdoll is real physics, so only its physics owner can move it: the server launches an NPC itself
and the victim's own client applies the launch to a player (`KnockbackHandler:Launch`); everyone
else sees it through replication. A ragdolled victim cannot be hit at all — `StatusService:IsHitImmune`
(`StatusLibrary.HitImmune`) is checked by both hitboxes, the server report and `ApplyKnockback`.
Once the ragdoll ends the victim gets `IsRecovering`, also in `HitImmune`. It lasts the whole get-up
clip (`RecoveryService.LockTime`) plus the finisher's `recovery` seconds after it: they can swing or
dive but nobody can hit them, so they act first and the finisher can't be chained straight into
another combo. Mobs and dummies have no get-up clip, so they get only the `recovery` seconds. The
immunity ends early the moment one of their own hits is accepted (`CombatService:LandHit` removes `Settings.RecoveryStatus`), so it can't cover a whole
counter-combo, or the moment they dive.

- **Mobs (skinned rigs) can't use RagdollR6**, so a finisher, push or tackle takes one of two paths:
  - **Bone knockdown:** if the mob's `ragdoll` table has `knockdown = true` (the Rabbit's does),
    `CombatService:ApplyBoneLaunch` calls `BoneRagdollService.Knockdown`. It builds the death ragdoll's
    segments, throws them at the launch velocity and spin, and holds `IsRagdolled` and `IsStunned` for
    `ragdoll` seconds. `Recover` then stands the mob up where its hips landed, facing the way its body
    lay, and re-enables the joints and constraints the build turned off.
  - **Ground slide:** any other mob slides along the ground, stunned for at most its `launch_stun`.

**`IFrames` is the universal i-frame status.** It is in `HitImmune`, carries no movement overrides,
and anything that needs brief hit immunity applies it on the server with
`StatusService:ApplyStatus(character, "IFrames", true, seconds)` (`CombatService.Settings.IFrameStatus`)
instead of adding a status of its own. Applications stack, so overlapping sources keep the longest.

**Dive i-frames.** `DiveComponent:Activate` reports the dive (`AttackService:ReportDive` →
`CombatService:HandleDiveReport`). The server refuses a dead or yielded diver and anything faster than
the dive's `Cooldown` minus `Settings.DiveReportLeniency`, then removes `IsRecovering` and applies
`IFrames` for the dive config's `IFrames` seconds. After that the dash can be hit
like anything else, and a stun ends it through the dive's own interrupt. The window starts when the
server receives the report, so a hit the server processes first still lands.

The attacker's side is `StatusLibrary.HitYield` (`IsStunned`) through `StatusService:IsHitYielded`: a
yielded attacker spawns no hitbox, a live hitbox ignores contacts, and `ApplyKnockback` refuses the
hit, so in a trade whichever report the server takes first wins. The same moment interrupts the
swing (`CombatHandler:Interrupt` — track, lunge, `IsAttacking`, combo) and deletes the attacker's
swing and dodge visuals on every client: `VisualsCore.SpawnEffect` builds them as cancellable
EffectService objects on the `HitYield` list (`CancelOn` in a visual's settings or spec overrides it,
`false` opts out), and `VisualsCore.WatchInterrupt` stops the rest of that swing's timeline and clears
its afterimages.

**The ragdoll is RagdollR6** (`Libraries/RagdollR6`): ball sockets with soft limits, plus
`AnimationConstraint` muscles that pull each joint toward a relaxed pose, so a body lands and settles
like a body. `RagdollService` (GlobalFunctions) is the game's adapter onto it:

- `Setup` builds the rig once per R6 character when `ServerController` loads it (`RagdollR6.Setup`,
  profile `Settings.Profile`). Mobs and morphs that aren't R6 are skipped.
- `IsRagdolled` stays the one switch every system reads. The adapter mirrors it onto RagdollR6's
  `RagdollEnabled` attribute, except that a dead body never stands back up.
- The simulating machine runs the ragdoll: the server for an NPC, the player's own client for a
  player (`System/RagdollHandler` starts RagdollR6 on every client). The server splits its copy of a
  player's rig too and pins the parts to that player.
- Observers don't simulate a ragdoll. They play back the simulator's pose stream (root plus one
  rotation per joint, 20 Hz, jitter-buffered) with the joints rigid, so a body never tears at the
  hips. `Settings.Replication = "Native"` swaps that for plain physics replication, for A/B tests.
- `Soak` folds a body up where it lands: for `Settings.Soak.Time` (0.4 s) no limb may rise faster than
  `Rise` (2 studs/s). It is called where the body is simulated, by whatever dropped it (`FallHandler` for
  a player, `FallService` for an NPC).
- `Launch` flings on the simulating machine (`spin` in degrees per second); `Sever` removes a limb's
  sockets, muscles and motor; `Adopt` gives a copied body (a corpse) its own stream id.
- A pair scene that holds a ragdolled body (the wolf grab, its throw) pins it to an anchored root.
  The server holds its loose joints (`PairSceneService` `Config.LooseJoints`, the neck included)
  anchored at rest; the owner client unanchors them locally, lets them hang on their muscles, and
  pulls each one back onto its socket every frame by position only. On release it does that pull
  once more, lifts the body until no part sits below the floor (`Placement.Embedded`), and only then
  hands it to physics. It never snaps the limbs back to their rest pose there: they hang 120-170°
  away from it, and that one-frame snap read as a mid-air jitter. A thrown body is also kept above
  the floor for its whole flight. The owner client does this in `PreSimulation` (`FreeHeld`),
  because the server's unanchor can arrive before the next render step. An NPC is reseated at rest
  by the server, where its limbs were anchored at rest all along.
- A thrown player does not wait for the server to land them. The server's `land` comes
  `CarryGrace` plus a round trip after the client's own arc touches down, and waiting for it froze
  the body at the touchdown point for 0.2-0.4 s. The owner client lets go `TouchdownLead` before its
  own touchdown at the arc's velocity, keeps steering the unanchored body along the arc until
  touchdown (the first physics step after an unanchor barely moves it, which showed as a one-frame
  stall), then brakes the horizontal speed to `LandingCarry` over `LandingBrake` instead of in one
  frame.
- Whoever simulates a held or thrown body moves it; everyone else watches its ragdoll stream. That
  is the owner client for a player and the server for an NPC (`simulatesHere`). The server holds an
  NPC victim on the attacker's follow bone (the server does animate a morphed player's bones), flies
  it along the arc, and lets go at its own touchdown with the same steer and brake (`stepCarries`).
  A client never draws the arc for a streamed body it does not simulate (`streamed`). Before this,
  the server kept an NPC victim at the scene anchor through the throw. The stream showed that spot,
  and it beat the client's arc in `PreRender`, so a thrown Dummy snapped back to where it had been
  held, sat there for the flight, then zipped 20 studs to where the server landed it.

Three changes from the library as dropped into the place: only the six skeleton joints (`RootJoint`,
`Neck`, shoulders, hips) become ragdoll joints, so weapon pieces stay welded to their limb; only
skeleton parts get collision and mass while ragdolled; and the air model (lift and drag impulses)
stands down while the torso is pinned to an anchored root. Limbs hanging off an anchored body don't
simulate, and Roblox banks every `ApplyImpulse` on them until they do, so a three-second pair-scene
hold used to release with about 250 studs/s of stored lift and launch the body. Limbs collide (no-collision pairs keep them
off the torso and each other where they touch at rest). The Humanoid's limb-collision flip no longer
matters, because the limbs are meant to collide. Shift lock's per-frame root rotation stands down
while ragdolled.

### Push and the chokehold

Right-click with shift lock pushes. The numbers live in `Libraries/CharacterLibrary/PushLibrary`, and `PushService` judges each push.

- **A push from behind becomes a chokehold.** A push that lands inside `GrabArc` behind the victim starts the `PushGrab` pair scene (`PushLibrary.Grab`) instead of launching them. Both sides play the `Default` struggle minigame from `StruggleLibrary`.
- **The attacker walks while holding.**
  - Both bodies are locked for the grab intro. When the attacker's loop starts, `Grab.Attacker.Walk` unanchors the attacker and swaps their `InPairScene` for `IsCarrying`.
  - `IsCarrying` in `StatusLibrary.Types` is the carry speed knob: `WalkSpeed` 8 against the base 10, and no jumping. It sits in `ActionLock` and `HitImmune`, as `InPairScene` did, but the chokehold lifts its immunity (below).
  - The victim stays anchored, tethered to the attacker's `HumanoidRootPart` at the offset the intro placed them. The server and every client re-hold it each frame, so it tracks the attacker's root as each of them sees it.
  - Chrono keeps replicating the walking attacker, because `IsCarrying` isn't one of `ChronoConfig.PauseStatuses`.
  - The minigame keeps running while they walk. Its keys (Q E R F Z X) don't overlap WASD.
- **Commands while holding** live in `Grab.Commands`, one entry per command: `Input`, the `Outcome` it resolves, and an optional `Nudge`.
  - **G lets go.** It resolves `Release`, which plays the Draw release clips. Once the scene ends, the victim takes `Nudge`, a 1.5-stud knockback the way the attacker faces, so another push can retake them.
  - **Right-click shoves.** It resolves `Shove`: the attacker plays `Push`, and `ReleaseAt.Victim` (0.25 s) frees the victim and launches them with `PushLibrary.Launch`, ragdolled, like a push.
  - **Either one ends the minigame at once.** `StruggleService` aborts any struggle whose scene resolves from outside the minigame.
  - **Routing:** `CombatHandler` hands each command's input to `PushAttackComponent:Command` first. If the player isn't holding anyone, the key does what it normally does.
  - **To add a command,** add an entry and its outcome. A new key also goes in `KeybindsLibrary.WhiteList`.
- **The chokehold is the one pair scene whose members can be hit.**
  - **Statuses:** the holder carries `IsChoking` and the victim `IsChoked`. `StatusLibrary.HitExposed` maps each status to the `HitImmune` statuses it lifts (`InPairScene`, `IsCarrying`), and `StatusService:IsHitImmune` honours it. Ragdoll, recovery and i-frames still protect them. Every other pair scene stays immune.
  - **The victim shields the holder.** An arrow raycasts into whichever body it reaches first. A swing (`AttackService` hitbox) skips a target whose scene partner stands nearer the attacker and can be hit, so the nearer body takes it.
  - **What a hit does** is `Grab.Exposed`, per side: `Light` names the outcome any hit resolves and `Heavy` the one a ragdolling hit (a finisher or push) resolves. `CombatService` calls `PairSceneService:TakeHit` before applying knockback or a finisher.
  - **Holder hit or pushed:** `Broken` ends the scene and the minigame at once. The victim drops, ragdolled for 1.2 s (`Outcomes.Broken.Ragdoll`), and the holder takes the hit as usual.
  - **Victim hit:** a light hit lands its damage and hit effect but doesn't move them, and they stay held. A finisher or push resolves `Dropped`: the victim is let go at once and the hit throws them.
  - **To expose another pair scene,** give its sides statuses listed in `HitExposed` and give it an `Exposed` table with its own outcomes.
- **A victim escape locks both in place.** `AttackerLoses` carries `Lock = true`. On resolving it, the walk stops where the attacker stands: the attacker is anchored there with `InPairScene` back (no moving, turning or attacking), and the victim is pinned at the carried spot. The escape then plays out like any other pair scene.
- **Walking is a PairScene feature.**
  - Any side with `Walk = { Status, Part? }` walks free once its loop starts, carrying its partner on `Part` (the root by default).
  - An outcome with `Lock = true` ends the walk the moment it resolves, so its clips play from a fixed spot.
  - A `Follow` target can be a BasePart as well as a Bone.
  - When the scene ends, a followed member settles from where it was carried, not from where the scene began.
- **Paired clips are placed, not followed.** When both sides' clips were authored together (one clip already tracks the other's body), seat the members once instead of giving them a `Follow`.
  - **`Shift`:** a side's `Shift = CFrame` moves its placed root in its own frame, after the ground and clearance checks. Use it to undo the gap between where a rig stood when its clip was authored and where `Facing`/`Spacing` and its standing height put it.
  - **`LoopWith`:** `LoopWith = "Victim"` (or `"Attacker"`) restarts the other side's loop every time that side's loop wraps, so two loops of different lengths stay in step.
  - **`Track`:** a side's `Track = { Bone, Part, Point, Pivot, Angle, Slide }` keeps its own `Bone` on the partner's `Part` at `Point` (part-local) every frame.
    - It turns the held root about `Pivot` (anchor-local; yaw then pitch, so it never rolls), at most `Angle` degrees, and slides it at most `Slide` studs along the line.
    - Use it when one clip moves the body and the other doesn't follow. The snake's `Snake LatchOn` holds its head still while `Player LatchOn` struggles and slumps, so the jaw tracks the torso's front: 0.01 studs off on average (0.56 with a fixed placement).
    - It runs where `Follow` runs (`followFrame`): the server and every client each track the partner as they see it.
  - **Scene hits:** every `Struck` (a `Hit` marker or `HitTimes` tick) and every lurk nip goes through `CombatService:SceneStrike(target, hit, attacker)`.
    - It applies the damage, then broadcasts the `Combat.Hit` effect flagged `Still`. The victim gets the highlight and the shake, but no particles (they'd spawn at the root, which a `Victim.Shift` carries off the body) and no reaction clip.
    - `Hit.Weapon` / `Hit.Combo` pick the effect (default `Melee` / 1). Callers without an attacker (throw impact, gnaw, tackle) stay damage-only.
  - **Camera in a scene:** `CameraHandler` frames the blend of both torsos (`DynamicLibrary.Scenes.<Name>.Blend`). A partner with no Torso falls back to its root, so the snake's scenes set `Blend = 0`.
    - With no partner left in the scene (the snake leaving during the seizure), it frames the player's own torso, not the root.
  - **Chained intros:** a side's `Intro` can be a list of clips, played in order before its `Loop` (the snake's `Snake Constrict Dash` into `Snake Constrict Wrap`, over the player's `Player Constrict Bit` into `Player Constrict Wrap`).
  - **`StartAt`:** seconds into each side's first clip the scene starts at. Use it when the attack clip already played up to the contact frame (the snake's dash hits at its `bite` frame, 0.283).
  - **`LoopHold`:** with `LoopWith`, the following side's shorter loop holds its last frame until the leader wraps, instead of restarting early on its own and then snapping back to 0 at the leader's wrap. The snake's 3.96s floor-choke loop over the player's 4.71s one was 0.75s out of step every cycle without it.
  - **Outcome `Shift`:** `Outcomes.X.Shift = { Attacker = CFrame }` with `ShiftTime` moves that member's held placement by the offset (in its own frame) once the outcome resolves, eased over `ShiftTime` (0 jumps).
    - Use it when the outcome clip carries the body somewhere else from the loop it replaces. The snake's `Coil Up Idle` sits round its root while the floor wrap sits ~8 studs ahead, so `crush` jumps the root to keep the coil on the seizing player, slightly back.
    - Make the jump instant: on clients the switch to the outcome clip lands at once, so a slow ease left the coil sliding off the player for half a second.
  - **Outcome `LeaveAt`:** `LeaveAt = { Attacker = seconds }` frees that member early (`PairSceneService:Free`) while the scene plays on for the other. `PairSceneService.Left` fires, and `Attacks.Grab` settles the mob then (its `Retreat` or `Then`) instead of at scene end. The snake backs away 0.25s into the seizure. Retreats back away from the victim's torso, not its root, which a `Victim.Shift` can carry off the body.
  - **Outcome `EndWith`:** `EndWith = "Victim"` (or `"Attacker"`) ends the scene when that side's outcome clip finishes, not when the longest one does (the snake's 12.5s idle under the 4.71s seizure).
  - **Server clips are preloaded.** The server fetches a clip the first time it plays one, so that track starts ~0.25s late while clients start theirs on time: a paired scene's first run was out of step until the next wrap. `AnimationPreloadService` fetches every clip under `Storage.Animations` at boot, so every server track starts on time.
  - **Server loops replicate as loops.** `AnimationTrack.Looped` set on the server never reaches clients, so a clip whose asset isn't marked looped plays once there and freezes. The server re-seeks every scene loop each time it wraps, which does replicate.
  - **Finding the numbers:** pose both clips in Edit (`Animator:StepAnimations`, with bones composed as `CFrame * Transform` up the chain), then fit one fixed placement that holds the contact points together (palms on the face, the tongue on the neck) across the whole loop. A mob's real root is the rig builder's, not the authored `RootPart`; the frog's sits at `RootPart * (0, -0.05, -0.32)`.

### Blocking

Holding **F** raises a guard. The numbers live in `Libraries/CharacterLibrary/BlockLibrary`, which
both sides require.

**The server owns the guard.** `IsBlocking` is set on the client, so it never reaches the server.
It still gates the local client (walk speed, no sprinting or attacking) the moment F goes down.
`BlockComponent` reports raise and lower to `BlockService` (`ReportBlock`), which applies the
replicated `IsGuarding` status (`StatusLibrary.HitGuard`, read through `StatusService:IsGuarding`).
A dead or yielded character can't raise it, and neither can one under `GuardBroken`.

**Block health.** Characters spawn with `BlockHealth` and `MaxBlockHealth` attributes (100, seeded
from `AttributesLibrary`). `CombatService:ApplyKnockback` asks `BlockService:Absorb` right after the
immunity and yield checks, unless the hit is unblockable (the bow's arrows, thrown weapons, the wolf's grab bite). A guarded victim takes no knockback, stun or finisher, and
loses `HitCost` (20) block health instead, so the fifth blocked hit breaks the guard: `IsGuarding`
is removed and `GuardBroken` applied for `BreakLockout` seconds, after which block health is full
again. Otherwise block health refills at `RegenRate` per second, starting `RegenDelay` seconds
after the last blocked hit. The server keeps the unrounded value and publishes the rounded one, so
a UI only has to read `BlockHealth`.

**Animations.** The guard holds `{Weapon}BlockIdle` at Action2, or `UniversalBlock` for a weapon
without one. The server tells the blocker's own client about each blocked hit through `Guard`
(`Absorbed`, `Broken`, `Refused`), and that client plays `{Weapon}BlockReaction1..n` in turn at
Action3 (1 → 2 → 1 …), starting at 1 each time the guard goes up. A weapon without reactions plays
none. Because the owner plays them, everyone sees them through replication. `Broken` lets the last
reaction finish while the guard drops; `Refused` drops it straight away. An attacker's hitbox doesn't
play its predicted hit effect on a target that's guarding.

A stun drops the guard on the client (`CombatHandler`'s yield watch), and changing weapon while
guarding swaps the idle. **F is a held input**: while it stays down the raise is retried every
frame, so the guard comes back by itself after a stun, a break's lockout or a swing that was still
running when F went down. A raise the server refuses waits `RetryDelay` before asking again. While blocking, `IdleComponent` suspends the weapon's `{Weapon}Idle` so
the block idle plays alone; the weapon idle comes back once the character is idle and not
blocking. `BlockComponent` keeps its tracks in its own scope, not AttackService's, so a dive's
`ReleaseSpentSwings` can't stop them. While blocking, the only dive allowed is a back dive
(`DiveComponent/Config.BlockingDirections`); the guard stays up through it, and the block idle
shows again as the dive track ends.

**A broken guard can't act.** `GuardBroken` is in `StatusLibrary.HitYield` with `IsStunned`, so for
`BreakLockout` it gets everything a stun does: the swing is interrupted, no hitbox spawns, the server
refuses its hits and its dive i-frames, and the guard can't go back up. It also has `JumpPower` 0
and `WalkSpeed` 4, and its own client plays `BlockLibrary.Animations.Break` (`UniversalGaurdBreak`)
in place of the last reaction, at whatever speed makes the track end with the lockout. Attacks, sprint, crouch, dive and block all gate on `StatusService:IsHitYielded` rather than
`IsStunned` alone. The server relays `Combat.Daze` (`Effects/Combat/Daze`) to every client. That
holds `Storage.Particles.CombatVFX.Hit.Daze` on the victim's head, spinning, until `GuardBroken`
clears, then fades it out (`FadeOutAll` + `SetRemoval`). `Info.Until` is the lockout's end in
server time, because the relay can arrive before the attribute replicates.

**Counter priority.** A guard remembers who it last absorbed a hit from. Lowering that guard
(not a break) opens a `CounterWindow` (0.5s). A swing started inside it (`LightAttackComponent` →
`AttackService:ReportSwing` → `CombatService:HandleSwingReport` → `BlockService:BeginSwing`)
outranks that attacker for the swing's duration: `ApplyKnockback` refuses their hits on the
blocker (`BlockService:HasPriority`, logged in debug mode). It covers only the first swing, and
only against that attacker. Raising the guard again clears it.

### Trajectory debug and landing prediction

`TrajectoryService` (GlobalFunctions) does two jobs.

**Landing prediction.** `TrajectoryService.Arc(origin, velocity, size)` steps a launch under
`workspace.Gravity` every `Step` seconds and blockcasts each step with a root-sized box against
everything collidable except `World.Live` and `World.Visuals` — what the ragdoll will physically hit,
terrain and loose world parts outside `World.Map` included. The first hit becomes a landing:
`Position`, `Center` (where the root is at
contact), `Normal`, `Instance`, `Material` (by name, terrain included), `Surface` (`Floor`, `Wall` or
`Ceiling`, split at `FloorSlope`), `Slope`, `ImpactAngle` (90 is head-on), `Speed`, `Velocity` and
`Time` of flight. A finisher predicts on the server before launching, stamps `At` (the server time of
contact), sends it with `Launch`, and `TrajectoryService.Landed:Fire(victim, landing)` runs at that
moment on the server and on every client — on a client, `ObserverLag` later for anyone but its own
character, because that is when replication shows them arriving. That signal is the hook for impact visuals — craters, dust
by material, wall slams by surface — so they play on contact with no extra networking. It is a
prediction: a ragdoll tumbles, so the real body can settle slightly off the point, and the debug
label reports by how much.

**Debug ray** (client only, behind the `debug` toggle). Every knockback, lunge and launch a client
sees is drawn as **one part per character**, `workspace.@trajectory_debug.@trajectory_ray`, read like
a raycast debug line: it starts at the body's root and reaches to where the planned path puts the
body `RayLookAhead` (0.2) seconds from now. So it points the way they are heading, and its length is
their speed times the look-ahead. Knockbacks (red) and lunges (yellow) are planned with
`KnockbackService.Evaluate`, which `KnockbackService.Apply` passes in. A launch (red) is planned on
the ballistic arc from the server's launch time, pushed back `ObserverLag` for anyone but your own
character so it lines up with what replication shows.

The look-ahead is clamped to the path's end, so the ray shrinks to nothing as the body arrives. For
`DebugLifetime` after the path ends it keeps pointing at the end point: any leftover length is how
far the body finished from the plan (for a launch, the landing error). Then the ray is removed. A new
path on the same character reuses its ray. `RayLookAhead = math.huge` makes it a ray to the path's
end instead.

**Landing marker.** Where a hit lands the victim, a ball (`@trajectory_landing`, `MarkerSize`) marks
the spot. For a knockback it sits at the recipe's finish, in the knockback colour. For a launch it
sits at the predicted contact point on the surface, in `Colors.Landing`, with a stick along the
surface normal (`NormalLength`). Lunges get none. Each marker lasts until its path ends plus
`DebugLifetime`. With `DebugHud`, the landing label hangs off a launch's marker: surface, material,
slope, impact angle, speed and flight time, then `landed Δ`.

A launched body touches down within 1–2 studs of its marker, but it still carries the launch's
horizontal speed (around 40 studs/s), so it skids another 2–10 studs past it. That's momentum, not
friction: setting the limb colliders to 0.2, plastic or 1.0 friction changed the skid less than the
variation between runs. To stop a body near the marker, bleed its horizontal velocity on touchdown
from the owner's `Landed` hook.

### Getting up

- **One clip for every get-up.** `GlobalFunctions/Character/RecoveryService` plays `Storage.Animations.Universal.UniversalRecoveryAnimation` on the local character.
  - The owner plays it and the Animator replicates it, so everyone sees it.
  - It holds `IsGettingUp` (WalkSpeed 0, JumpPower 0, no auto-rotate, and listed in `StatusLibrary.ActionLock`) until `Release` seconds before the clip ends.
  - A new ragdoll while it plays stops it, and the next ragdoll end plays it again.
- **Triggers are sources, found by name** in `RecoveryService/Config.Sources`. Each source sets its own fade-in (and optionally its speed).
  - `Ragdoll`: `RecoveryService.Start` (from `RagdollHandler`) watches the local character's `IsRagdolled` status. When it ends (alive, not a morph), the clip plays. Pair-scene releases that ragdoll the victim get up this way too.
  - `TackleMiss`: a missed tackle skids, holds the `TackleMiss` pose for `Miss.ProneHold`, then cross-fades into the clip (`TackleLibrary.Recovery` names the source). Without the clip it falls back to the old `Miss.GetUpFade`.
- **Adding a trigger:** add a source entry and call `RecoveryService.Play(character, "<Source>")` where the fall ends.
- **Observers see it on the ground because the ragdoll tail is cut.**
  - RagdollR6's pose stream carries joint rotations only. Its after-exit tail (0.8 s by default) would hold the clip's torso drop at standing height on other screens.
  - `RecoveryService.Start` sets `RagdollTail = 0` on the local character, so the stream ends at exit and observers play their own copy of the clip.
  - NPCs keep the default tail.
- **The clip is IsGettingUp; the immunity is IsRecovering.** `IsGettingUp` only locks the player. `CombatService` keeps them hit-immune with `IsRecovering`, which lasts `RecoveryService.LockTime` plus the finisher's `recovery`.
  - Without this, the immunity ran out mid-get-up and the attacker could restart the combo on a player who couldn't act yet.
- **Every get-up is shielded from melee** (`Combat/GetUpService`, server). Whenever a player's ragdoll ends, from any source (mob attacks, tackles, falls, scenes), they hold `IsRecovering` for `LockTime` (about 1 s). A finisher's longer one is kept.
  - **Melee only:** `IsRecovering` is in `StatusLibrary.MeleeImmune`, not `HitImmune`. Melee checks use `StatusService:IsMeleeImmune` (`CombatService:HandleReport`, `AttackService`, `DummyService`, `MorphService/Strike`). Mobs already wait it out (`TargetOpen`).
  - **Everything else breaks it:** a shot or throw that `LandHit` accepts, a grab (`PairSceneService.Started`), or a new ragdoll calls `GetUpService:Break`. That clears `IsRecovering` and stamps `RecoveryBroken`, and the owner's `RecoveryService` stops the get-up clip (`BreakFade` 0.1 s).
  - **Measured:** while getting up the player was melee-immune but not hit-immune. A shot landed and broke it, the clip stopped on the client, and a grab broke the next get-up.

---

## Effects

Server broadcasts a payload; every client dispatches it through
`ReplicatedFirst/Modules/ClientEffects` by dotted path:

```lua
{ Effect = "Combat.Hit", Method = "Emit", Info = { ... } }
```

`Effect` is the module's path under `Modules/Effects`, case-insensitive. Function-style modules
(`return function(Info)`) need no `Method`; method-style ones do.

**Payloads are distance-culled on arrival** — see `ClientEffects/CullingConfig.luau`, default 50
studs. This is unrelated to StreamingEnabled and much tighter. The cull measures from whichever of
`CullingConfig.OriginKeys` your `Info` carries (`Character`, `Char`, `Target`, …), so **name the key
that says where the effect renders**, or it fails open and plays everywhere.

The decision is made once, on arrival: a long-lived effect started while a viewer was out of range
does not begin playing if they walk into range.

**A payload may carry `SkipSender = true`.** `EffectService` then broadcasts with `FireExcept` rather
than `FireAll`, and the firing client is expected to have played it locally already. Set it only when
the sender has genuinely played it itself, or that client sees nothing at all.

**What a client may relay** (`System/EffectService`; visuals the server sends are not checked):

- **Only listed effects:** `Config.Effects` by path, or any module in a `Config.Folders` folder (`Combat.Weapons`, `Combat.Mobs`), so a new weapon or mob needs nothing.
  - **A new client effect** outside those folders needs an entry, or only the sender sees it. Studio warns once: "A client relayed …, which Config doesn't list".
- **Only its own body** (`Anchor = "Character"`), or a point within `Distance` (100 studs) of it (`Anchor = "Position"`). Mob visuals need the sender to be morphed.
- **Only listed fields:** `Relay` rebuilds the payload. Numbers are held to a range; a field missing from `Fields` is dropped.
- **At a limited rate:** 20 a second, 40 at once (`Rate`).

**What a client may send at all** (`GlobalFunctions/Utility/Net`):

- **64 arguments** at most in one event or call. The count arrives from the sender, so it is never trusted.
- **Real channels only:** the server buffers early events just for channels a service made (`Net.declare`, from `RemoteServer.new`).

**Hit effects are server-relayed on acceptance, not client-relayed.** The attacker's client plays its
own hit at once (`AttackService:PlayHit`), and only reports it. `CombatService:LandHit` sends
`Combat.Hit` to everyone else (`FireExcept` the reporting player; `FireAll` for a dummy) only after
`ApplyKnockback` accepts it, with the effect name resolved from weapon config rather than taken from
the client. A hit refused as immune or yielded therefore shows nowhere but, at most, the attacker's
own screen.

### Rolls

- **`RollHandler`** (`Controllers/Character/RollHandler`: `init`, `Motion`, `Config`, `Types`): the forward roll
  out of a landing (`DiveForward` stands in), carrying the landing speed down to `ExitSpeed`, facing locked.
- **Two ways in:**
  - **`Arm(heading)`:** the swim's land leap; it always rolls on touchdown, and the facing is held along
    the path in the air too.
  - **Catching a run's fall** (`Catch`): a sprint jump (`IsRunJumping`), or a sprint off an edge
    (`IsSprinting`), is watched. Once it has fallen `Height` (`FallLibrary.Safe`, 16 studs) from its peak or
    been up `Airtime` (1.1 s), the roll is due (`IsLandRolling` goes on mid-air, so LandComponent skips) and
    the touchdown rolls.
  - **What it saves:** 14 studs of the fall (see "Falling"). Past `Most` (`FallLibrary.Limp`, 40 studs) nobody
    rolls: the body goes limp.
  - **Measured:** a flat sprint jump down a slope (0.91 s, 13 studs) lands normally; one off a 28-stud ledge
    (24.9 studs) rolls with no landing clip.
- **Sounds** (Jae): the landing, then clothes, a shoulder and the back over the ground, timed to the clip (see Footsteps → Landing).
- **AutoRotate:** PropertiesHandler never applies a status's `AutoRotate`, so the roll turns it off while
  holding the facing and back on when it ends (it used to stay off after a land leap without shift lock).
- **Stops** on `Refused` (ragdoll, pair scene, swimming, stun) or death; the rigid `AlignOrientation` and
  `NoRotate` (source `LandRoll`) go with it.
- **Room to roll** (`Room`, `Config.Room`): every frame the floor is followed `Look` (10) studs ahead in 1-stud probes. Where it falls more than `Drop` (2.5) studs from one probe to the next, the roll's speed is capped so it stops `Margin` (1.5) studs short of that edge, then finishes in place. Slopes still carry it.
  - **Why:** the roll forced its speed (14 studs/s or more, down to 12) for up to 0.9 s whatever was ahead, so a swim leap onto a rock rolled straight off it.
  - **Measured** on a 16-stud pad, landing 7 studs from the edge: without the check the roll carried to 10.7 and fell off; with it, it stopped at 5.5.

### Movement afterimages

- **One rule** (`GlobalFunctions.Afterimage`): every emitter named `Recolor` in a movement effect is the
  afterimage, tinted to the body's `Torso` colour (`Afterimage/Config`).
- **Where:**
  - **Dodge:** `Movement.DodgeVisuals`, through VisualsCore's `Recolor` spec.
    - **Ground smoke:** the `Smoke` emitters only play when the dodge starts on the floor (`DodgeVisuals.Settings.Ground`: a ray `Reach` 4 studs down from the root as the dodge begins, through `World.Live` and `World.Visuals` and anything that doesn't collide). Started in the air, they're dropped from the kit through VisualsCore's `Strip` spec, which removes named emitters before the effect plays. Measured: ground dodges kept 3 `Smoke`, a dodge mid-jump (root 5.5 up) kept none and all 17 other emitters.
  - **Sprint jump:** `StumbleRunJump`, played by AnimationVisualsHandler (`UniversalSprintJump`).
    AnimationVisualsHandler tints every effect it spawns; before this, the jump showed the authored skin tone.
  - **Swim dive leap:** the same `StumbleRunJump` on `SwimDive2` (`FullJump`, so only the leap's rise
    fires it, not the ordinary plunges on that clip).
- **Cut short:** a sprint or swim jump's afterimages end when a clip in `AnimationVisualsHandler` `Airborne.CutBy` plays: a hang or a vault. It reads the clip, so every client sees them end (measured 0.11 s after the catch).
- **Measured:** all three tinted the same (204,142,105, the Torso colour), with none on an E plunge.

### Smear frames

- **One client handler** (`SmearHandler`): a fast limb is replaced, for one held moment, by torn slashes along the path it took, like a drawn smear frame. It sits on top of the movement afterimages, which are unchanged.
- **Fighting only** (`Config.Moves.Movement.On = false`, 2026-12-25): playtesters took the movement smears for a dropped frame rate, and they did not suit the game's style. The clips and their numbers are kept, so the switch brings them back.
- **Three steps a swing**, taken from Jae's reference clip:
  - **`Teeth`:** past `Floor` studs a second, the limb's trailing edge tears. The teeth are at most 0.5 stud, stiff, and kept 1/24 s a set.
  - **`Slash`:** just past its fastest point, the limb goes (`Hide`) and slashes fill its path. They are drawn once and held 0.045 s.
  - **The limb is back** at its new pose, with teeth until it slows.
- **Nothing stretches.** Earlier versions stayed joined to the limb and sprang back to it, which Jae read as "stretching gum". A drawing must never change shape while it shows.
- **Speed decides, not timing** (`Swing`): a limb earns a drawing by its peak speed (`Slash`) and the studs it swept (`Least`). Slower limbs then join in (`Join`), so the body smears as one.
- **Which clips** (`Config.Moves`, by clip name), in groups with an `On` switch:
  - **`Fighting`** (on): the six melee hits, pushes and tackles.
  - **`Movement`** (off): sprint, jumps, landings, dodges, slide, swim dashes and dives, and the recovery.
  - **Adding one** is a line in a group's `Clips`; `{}` takes the defaults. `Floor`, `Slash` and `Most` set when teeth start, when a drawing is earned and how long a path it covers.
  - **`Calm`** is for clips that loop (sprint, sprint fall). The limb never vanishes, and it keeps one set of teeth a swing in its true colour. Drawings on every stride flickered, with the limb's shadow going too.
  - **Calm teeth show side-on only** (`Teeth.SideOn`): pointed at the camera they were a flat panel flashing on the arm.
  - **`Leap`** lists moments of a clip that all four limbs are drawn, along their path through the air, body travel included. The sprint jump uses it at 0.08 and 0.2 s, because its limbs barely move; the jump out of a slide plays the same clip.
  - **Weapon swings are left out**: their smear is in the weapon's own VFX. `Under` names the limbs that still smear while a weapon clip has the rest.
- **How a drawing is made:**
  - **`Poses`** keeps 0.32 s of joint poses, so it bends along the real arc, back to where the stroke began.
  - **Slivers:** 12 rows in 3 ragged patches, pointed at both ends, with gaps. Two thin crescents (`Arcs`) trace the limb's end.
  - **`Sheet`** writes it to one of 5 fixed-size EditableMeshes; a sixth character smearing at once gets none.
- **Colour matches the player** (`Tint`): each strip takes the colour of the very spot it is torn from, on the side it trails from. A white collar smears white, a navy sleeve navy, a bare hand in that player's own skin.
  - **`Colours`** holds what each outfit looks like: 12 bands down each limb, two across, on four sides. A live game can't read a texture, so these are measured ahead.
  - **`Shade`** (on `Slash` and `Teeth`) brightens each strip without changing its hue, so neighbours show apart.
  - **`Color.Material`** is matt. SmoothPlastic reflects the sky and turned a burgundy sleeve's strips navy.
  - **New clothing:** add its set name to `tools/smear-colours.luau`, run it in Studio's Edit mode and paste its lines into `Colours`. One colour, or 12 (one a band), also works, and so does a `SmearColor` attribute on the piece. With none, it takes the piece's `Color`.
  - **Peacekeeper and Invigilator** can't be read by script (no permission), so theirs were measured from an evenly lit screenshot. The same method on Set2M landed within 6 of 255 of its texture (median).
- **Hidden** in first person and in stealth (`Hidden`), and past `Range` (90 studs).
- **Measured** in Studio, one character: 0.24 to 0.41 ms a frame on average while sprinting or jumping, 2.1 ms at worst (the frame a drawing is made).

### Mob visual kits

- **Where:** `Storage.Particles.CombatVFX.Mobs.<Mob>`, one Model per effect, each with a `RootPart` PrimaryPart standing where the authoring rig's root stood, so `VisualsCore` sets it on the mob's own `RootPart` (`Settings.Host`).
- **Timelines:** `Combat.Mobs.<Mob>Visuals`; each `OneShots` entry's `Frame` is the Moon marker frame at 60 fps.
- **`Ground = <studs>`** on a one-shot drops the asset's pivot that far above the floor under it (a ray that ignores `World.Live` and the effect itself). With `Weld = false` it stays where it landed (the MockingJay's `Land`). Otherwise it follows its host along the floor every frame instead of welding, so it neither trails behind a flying mob nor sinks as it lands (the MockingJay's `WingFlap`).
  - **No dust over water:** when that floor lies under water, nothing is thrown up. One already following its host waits at the shore (`VisualsCore.Grounded`).
- **Already-scaled kits:** a kit authored round a rig at its own scale wants `ScaleWithCharacter = false` (the TrackerBee's, at 1.83).

### Footsteps

`Client/Controllers/Character/FootstepHandler` puts a footprint puff under every planted foot, and kicks pebbles up behind sprinters. Each client draws it for every player body near its camera; nothing is networked. `FootstepHandler.Planted` fires with the character, leg and speed on every plant.

- **Other players' steps** need no remote. Each client watches every player's character within `Range` (120 studs) and plays its prints and sounds from the leg. The sounds roll off from 8 to 90 studs, so `Range` covers all of it. This uses only what reaches every client anyway: the replicated root velocity and the leg motion from the replicated animation.
  - **On the ground:** the player's own body uses its `FloorMaterial`. Another player's body counts as grounded while its lower foot is within `Airborne` (1) stud of the floor under it. Their `Humanoid` isn't simulated on this client, so its `FloorMaterial` stays Air and used to stop every step.
  - **Not yet verified with two clients;** the Studio tools run one. The 2026-12-10 stand-in (a server-owned walker) read fine, which is why this was missed.

- **When a foot plants** (`Stride`): the moment it touches down. The lowest corner of a leg that has lifted `Lift` (0.15) studs off the floor comes back to `Contact` (0).
  - The player clips carry no foot markers, so the leg itself is watched. A walking leg lifts ~0.25 studs mid-swing and lands ~0.08 s before its forward swing peaks.
  - Measured against touchdown in play: steps now sound within a frame of it, walking forward or backing up. The old reach trigger (the end of the forward swing) was ~0.11 s late and sounded off-beat.
  - Works for any clip at any speed, backwards and strafing too, and gives one step per lift. `Contact` above 0 sounds a touch earlier.
  - **Low swings** (`Config.Swing`): the crouched bow walks keep the feet low, and some swings peak only 0.01–0.13 studs off the floor (strafing left while firing, under 0.04), so `Lift` missed about half their steps. A foot also counts as swinging once it is `Gap` (0.12) above the other foot while within `Sink` (0.05) of the floor. It plants at `Contact`, or `Drop` (0.06) below its peak when that peak is under `Contact`.
  - **Only while crouched** (`Swing.When`: `IsCrouching` on its own client, or the server's replicated `Sneaking`). Standing on an uneven floor, one foot reads higher than the other and faked low swings.
  - **Against the body, not just the floor** (Jae, 2026-12-17: steps spammed when the surface under a player kept changing): the floor height is read under each foot every frame, so slats, ledges, props or gaps under a foot looked like lifts and touchdowns.
    - **Lift:** a foot now arms only when its leg has really lifted against the body (lowest edge minus the root's height) by `Rise` (0.25; `Swing.Rise` 0.1 when crouched) from its lowest point since its last step.
    - **Touchdown:** it plants only once the leg is back down within `Land` (0.15) of that point.
    - **Rate:** no foot steps twice within `Rest` (0.12 s).
    - **Measured walk:** a leg swings 0.5 above its low point against the body, stands at 0.12–0.23, and touches down at 0–0.1.
    - **Measured** (walking, 10 studs/s, 4 s each): flat 8 steps, 1.2-stud slats alternating 0.5 in height 8 (it was 45 in 3.5 s, 13 a second), random 0.2–0.8 steps 8.
    - **Not measured:** sprinting and the crouched walks with these settings (forcing sprint speed left the character standing in the test setup).
    - A planted foot can't swing again until it has dropped to the other foot's height (or clears `Lift`), so the body's bob can't count a step twice.
    - **After a slide** (Jae, 2026-12-20: no footsteps or sounds once a slide ended, until the player stopped): the slide rides the root higher than a stand, and its 0.3 s blend back to the run reaches 0.1–0.2 studs lower against the body than any stride. That low point became the foot's mark, so every later touchdown fell short of `Land`.
      - **Fix:** under any `Still` status (`IsSliding`) and for `StillGrace` (0.35 s) after it, the feet don't step and start over.
      - **Other players:** this client can't see their slide status, so a lifted foot that hasn't touched down within `Stale` (1.2 s) starts over too.
      - **Measured** sprinting through a slide: steps every 0.29–0.30 s before it, the first 0.46 s after standing up, then every 0.3 s again. Before the fix: none in 5 s of sprinting.
    - Checked frame by frame on a rig against every walk, strafe, sprint and crouch clip: their steps land on exactly the same frames as before, and every crouched bow walk (and firing while walking) now steps on both feet.
  - **Step files start at their impact.** A take's `StartAt` attribute skips the file's near-silent lead-in, less 10 ms. Without it the impact lagged touchdown by 0.05–0.09 s, which is most noticeable at a sprint's 0.37 s cadence.
  - Measured in play: every step fires within 0.013 s of its touchdown, and with SoundService's resident copies (see Sounds → Preloading) its audio starts 0.005–0.02 s after that.
- **Driving movement in Studio tests** (`MovementHandler`, Studio only): `DevMove` (a Vector3 on the character) moves it as if the keys were held, applied just after the control script each frame. `DevSprint` / `DevCrouch` = true/false press and release Shift / C, through `Posture` like the keys. MCP and command-bar code can't send input to the game, so this is how a sprint gets measured.
  - Only while moving faster than `MinSpeed` with a floor under the humanoid. Bodies without both R6 legs (morphs) are skipped.
- **What's under it** (`Ground`): one raycast at the foot gives the floor's material, colour and normal.
  - `Config.Materials` maps materials to a kind (`Grass`/`LeafyGrass` → grass, `Sand` → sand); anything else is `Fallback` (ground).
  - **The colour is what the floor looks like, not its bare part colour.** Most floors here get their colour from a MaterialVariant or SurfaceAppearance texture.
    - Example: StylizedSand parts are a grey-white (212,213,220) that draws as tan.
    - Game scripts can't read those textures (`ColorMap` needs Plugin capability), so `FootstepHandler/Surface/Textures` stores each texture's measured average colour.
    - **Variants:** part colour × the variant's colour, which is how Roblox draws it (checked side by side on StylizedDirt). Sand prints come out tan (159,119,83), dirt brown (46,37,23), grass green (35,73,12).
    - **SurfaceAppearance floors:** `Textures.Surface` (the map's rock maps average) × the appearance's `Color`.
    - **A new floor texture** is a line in `Textures.Variants`. A variant that isn't listed falls back to the part colour.
    - **One-off override:** a `FootstepColor` Color3 attribute on a part (`Config.ColorAttribute`) sets its print colour outright.
  - **Pebbles** keep the bare part colour (`Paint`). They copy the floor's material and texture, so the texture already tints them.
  - **A wet floor gives off nothing dry** (`Wet`: more than `Config.Wet`, 0.2 studs, of water over it): no print, mark or pebble. The step's sound still plays, and `Wade` draws its crest. The dodge's smoke, the dash's debris, the slide's dust and a limp landing's dust follow the same rule.
- **The print** (`Prints`): that kind's part under `Storage.Particles.MovementVFX.Footstep` (`grass gray`, `sand gray`, `ground gray`) is recoloured to the floor's colour and emitted through ForgeVFX.
  - The parts are authored in grey; each emitter keeps its shade relative to the brightest emitter in its part.
  - `PrintPool` copies per kind are used in turn, so recolouring one never repaints prints still fading on another floor.
- **Footprints** (`Marks`): soft ground keeps a faint print of each planted foot.
  - **Where:** floors whose material is in `Config.Marks.Materials`: Sand (which includes the StylizedRock gravel paths), Pebble, Ground (dirt), Mud, Snow and Salt. Grass, rock and wood keep none. A new soft ground is a line there.
  - **Shape:** the planted leg's sole (`leg.Size` X × Z, so 1 × 1 for R6, scaled by `Scale`), facing the way the foot points, lying flat on the floor. It's a rounded `SurfaceGui` frame on a 0.05-thick invisible part, so no art asset is needed.
  - **Look:** always dark black (`Color`, 10, 10, 10) whatever the floor, at `Transparency` 0.75. It holds `Hold` 4 s, then fades over `Fade` 3 s.
  - **Pool:** `Pool` 60 prints per client, oldest reused first. They live in `World.Visuals`, which the floor raycast ignores.
- **Pebbles** (`Pebbles`): at `Pebbles.Speed` studs/s or more (sprint runs at 30; sprint status is client-only, so speed stands in for it), each plant flicks 2–3 tiny blocks cut from `DashGroundDebree.Ground`, in the floor's material and colour, back and up behind the runner. They arc under light gravity, spin, and shrink away within half a second. Pooled with `PartCache`.
- **A new ground** is a new part under `Footstep` plus lines in `Config.Kinds` and `Config.Materials`.
- **What it sounds like** (`Surface/Surfaces`): the floor's surface name picks the sounds, apart from the print's kind.
  - **Surfaces:** Grass, Dirt, Gravel, Stone, Sand, Mud, Snow, Wood, Metal, Grate, Vehicle, Tile, Glass, Carpet.
  - **Order:** a `FootstepSurface` attribute on the part, then the part's name (only parts drawn by a `SurfaceAppearance`), its MaterialVariant, its material, and last `Fallback` (Stone).
  - **By texture:** StylizedDirt and StylizedDirt_2 are Mud (Jae), StylizedRock is Gravel (loose stones).
  - **A new surface** is a folder of takes under `FootstepsSfx` and a line in `Config.Surfaces`.
- **Landing** (`Landing`): a body coming back down on its feet, in place of a step.
  - **Which:** the surface's own folder under `LandSfx` (Grass, Dirt, Stone). Gravel shares Dirt's. Every other surface plays one of its own footsteps.
  - **Weight** (Jae: "too light to be a human body"): the surface plays deeper (`Rate` 0.86), with a soft thud and the clothes over it (`Layers`). A hop keeps them faint.
  - **Rolled out of** (`Landing.Roll`): cues follow the roll's clip on every client. A dodge plays that clip with no landing before it, so it gets none.
  - **How loud:** by the drop from the highest point, 1.5 studs (none under it) to 16.
  - **Not while** swimming, climbing, limp, in a pair scene or in the opening. A limp body's landing is `FallHandler`'s, which plays the surface's sound at its own pitch under two more.
  - **Measured:** 16 floors, each landing one sound, within 0.004 s of touchdown. Stairs and ramps make steps only.
  - **Not tested:** a second real player's landings, a drop off a climb, a landing in shallow water.

### Sounds

Every sound effect lives in `Libraries/SoundLibrary` or as a Sound instance under `Storage.Sounds`, and plays through `GlobalFunctions.SoundService` (`Effects/SoundService/`). Gameplay plays them from the places below, on every client, so nothing extra is networked.

- **Studio sounds** (`Storage.Sounds`, place-only): authored Sound instances, played as clones, so every property and effect child is what the producer set in Studio.
  - **Paths:** a Sound is its own path (`Environment.GrassInteractSfx`). A Folder with the `Variants` attribute (true) is one path whose Sound children are its takes (`Movement.FootstepsSfx.Grass`, 13 takes), picked like a library entry's ids. Sounds in one folder that share a name are takes of one path too (`Environment.Projectiles.ArrowWhiz`).
  - **Attributes:** `Pitch` (on the folder or a Sound) strays each play's pitch either way; `StartAt` starts a play that far in; `Lasts` fades it out after that many seconds. A Sound's own wins over its folder's.
    - `ClothSfx` has `Lasts` 0.5: `JacketMovement4` rustled on for up to 2.6 s, long after the move (Jae).
  - **Precedence:** a Studio path overrides the same library path. Play options still apply: `Volume` replaces, `Gain` multiplies the authored volume.
  - **Footsteps:** `Storage.Sounds.Movement.FootstepsSfx.<Surface>`, 14 folders of 6 to 17 takes, replaced 2026-12-25 from Jae's `Workspace.__FOOTSTEPS`. Pitch 0.08, roll-off 8–90, volumes levelled by measured loudness.
  - **Landings:** `Storage.Sounds.Movement.LandSfx.<Grass|Dirt|Stone>`, pitch 0.06.
  - **The old steps** are in `ServerStorage.Archive`, "FootstepsSfx 2026-12-25".

- **The library** is folders of modules, found by path: folders, module name and keys joined by dots.
  - `Weapons/Dagger.luau`'s `Hit` is `Weapons.Dagger.Hit`; the bow's `Impact.Rock` is `Weapons.Bow.Impact.Rock`.
  - Categories: `Weapons` (keyed like `WeaponsLibrary`, so the fists are `Melee`), `Abilities` (`Push`, `Grab` = the chokehold, `Tackle` = the dive), `Movement` (`Land.Heavy`), `Mobs` (keyed like `MobLibrary`), `Environment` (`Arenas.<Arena>`: an arena's looped track, named by its `Sounds`).
- **Adding a sound for something already wired** is data only. For example, `Hit` in `Mobs/Wolf.luau` would play at once on the wolf's bites. A new clip cue is a line in `AnimationVisualsHandler/Config.Sounds`.
  - An entry is `{ Ids = { … } }` plus optional `Volume`, `PlaybackSpeed`, `Pitch`, `Looped`, `StartAt`, `Trim`, `Region` (the stretch of the file a loop keeps to), `RollOffMinDistance`, `RollOffMaxDistance`, `Cycle` (`SoundTypes.Entry`).
  - **`Pitch = 0.08`** makes each play's `PlaybackSpeed` stray up to 8% either way at random (0.92–1.08×, on top of any set speed), so repeats don't sound identical. Player footsteps use it.
  - **`Trim = { [assetId] = seconds }`** starts one variant that far in, for an upload with dead air before its sound (Dagger whiff 2's swoosh lands ~0.4 s in, so it starts at 0.36). Trident hit 3 starts at 0.25 (silent for its first 0.28 s). `StartAt` does the same for every variant.
  - **Picking a variant:** by default each play picks one id at random and never repeats the last one.
    - `Cycle = true` plays them in listed order instead (1, 2, 3, 1, …), for sets made as a sequence. Footsteps (player and wolf) are random by design: the sound engineer made them to be picked at random.
    - Each model keeps its own place in the cycle: the model the sound is parented into, or `Owner` in the play options.
    - `Number` in the play options plays the variant with that number (weapon sounds pass the combo index). Ids count 1, 2, 3… unless the entry lists their own `Numbers` (e.g. `{ 1, 2, 4, 5 }` for "Staff whiff 1, 2, 4, 5"). A number with no sound of its own wraps round the list.
- **Adding sounds** is data only: an id in a list, a key in a module, or a new module or folder. The service finds it by name.
- **The utility** (`SoundService:<Method>`):
  - `Play(path, options?)` returns the `Sound`. Options: `Parent` (plays from that part), `Position` (from a point in the world), neither (2D), `Variant`, `Volume`, `Gain` (times the entry's or Sound's own volume), `PlaybackSpeed`, `Rate` (times its own speed, so under 1 is deeper), `Looped`, `StartAt`, `FadeIn`.
  - `Get(path)` (the entry), `Paths(prefix?)` (browse the library), `Ids(path)`.
  - `Find(prefix?, scope?)` returns the sounds this machine is playing under a path prefix, optionally only those inside `scope` (a character).
  - `Stop`, `Pause`, `Resume`, `IsPlaying`, and `Tune(target, { Volume, PlaybackSpeed }, fade?)` take a `Sound`, a list from `Find`, or a path prefix. `Stop` takes an optional fade.
  - `StopAll(scope?, fade?)`; `TuneGroup(category, volume, fade?)`.
  - `TryPlay(path?, options?)` is `Play` that stays silent when the path isn't in the library. Convention lookups use it, so a weapon with no `Hit` list yet just plays nothing. `Has(path)` checks.
- **Where each sound is played:**
  - **Footsteps:** `FootstepHandler/Sounds` plays `Movement.FootstepsSfx.<Surface>` from the planted leg. There is no walk and run set: a step grows from 0.4 of its volume at 6 studs/s to all of it at 26.
  - **Landings:** the same module, see Footsteps → Landing.
  - **Roblox's own** `Running` and `Landing` sounds (`Config.Sounds.Mute`) go to a silent SoundGroup, so ours aren't doubled. Zeroing the volume wasn't enough: Roblox's script sets it back on a hard landing.
  - **Mob steps:** a `footsteps` gait's optional `sound` plays from the mob on every strike (`StepShakeHandler`).
    - The wolf has a gait for every moving clip: walk, both strafes and backing off play `Mobs.Wolf.Walk`; the gallop and its three dashes play `Mobs.Wolf.Run`.
    - Gaits sharing a path share one sound entry, so giving that entry `Cycle = true` carries one numbered order across directions.
    - Strike shares are measured where a paw (`Fingers3` front, `BackToes3` hind) drops into its lowest quarter in the clip.
  - **Weapon swings and hits** go through `Effects/Combat/CombatSounds`.
    - `VisualsCore.Attack` plays `Weapons.<WeaponId>.Whiff` from the attacker on the swing VFX frame, every swing.
    - `Hit.Emit` plays `Weapons.<WeaponId>.Hit` at the contact point, or the victim.
    - Both pick by the attack's combo index (`Number`), so attack 3 plays whiff 3 and hit 3, and a combo reset starts the sounds again at 1.
    - Whiffs sit at volume 0.4 under the 0.5 default, so a landed hit stays the louder of the two. A mob attacker plays `Mobs.<Name>.Hit` instead, and `HitOverrides` sends `Push` to `Abilities.Push.Hit`.
    - Still (scene) strikes play nothing here; their clips carry their own. A predicted hit the server retracts stops its sound.
  - **Bow:** `projectile.sounds` in `WeaponsLibrary.Bow`.
    - `draw` on Drawing, `reload` on Reloading. Firing plays `charged` when it leaves Holding, `quick` when it fires straight out of the draw.
    - The draw is timed to its sound. `projectile.speeds.draw` (1/3) stretches the 0.5 s `BowAim` to 1.5 s, where the Charge creak peaks as the string reaches full.
    - A tier's `draw` multiplier speeds the clip and plays the draw and reload sounds at the same `PlaybackSpeed`, so they stay together.
    - **Cut short with the action:** a cancel (RMB, stun, unequip) fades out the draw and reload sounds (`SoundCancelFade`, 0.08 s). Loosing the string ends the draw creak too. Shot sounds always ring out.
      - Other archers: going Idle from Drawing/Holding, or from Reloading before its clip ends, counts as a cancel (`Observe`).
    - Shots landing on the world play their look's `Impact.Sound` + the struck surface's `Sound` (`ProjectileLibrary`; see "Projectiles in flight").
    - The archer plays these from `ProjectileAttackComponent/Shooting/Cycle`, others from `Observe` (phase changes under `SoundFreshness` old) and `Shot`.
  - **Throws:** `throw.sounds.release` plays the weapon's own whiff as it leaves the hand, on every client. Hits on a body play its `Hit` 1, and hits on the world play the bow's impacts, pitched to the weapon, until thrown weapons have their own.
  - **Clip-cued sounds** (push whiffs, tackle miss, face punch and slam, the chokehold, the wolf's bites, shake and mangle): `AnimationVisualsHandler/Config.Sounds`, keyed by clip like `Visuals`.
    - `Number` on a cue plays that numbered variant. The wolf's `M1s_M1 1–4` each play their own `Mobs.Wolf.Bite`, started so the sound's peak lands on the bite's contact frame at the combo's 1.2 speed.
    - `Mobs.Wolf.Shake` (2.23 s) plays over the grab scene's `M1s_Grab n throw` (2.27 s), the clip whose jaw swings side to side until the throw. A fourth bite that lands reaches it after the 1 s `Grab` hold, so it always follows the bite's 0.81 s sound. `InScene = true` keeps it silent when the clip plays outside a pair scene (the morph's `GrabThrow` shot).
    - `Mobs.Wolf.Mangle` loops from the wolf for as long as the maul's `ClawingBitingCombo` plays.
    - `Mobs.Wolf.Eat` loops from the first frame of `EatingLoop`, which both feeding and gnawing play. It stops with the clip the moment the wolf moves on.
    - `Mobs.Wolf.Screech` (2.25 s) starts at frame 132 of `M1s_Screech`, the screech visual's frame and the `Begin` marker, not at the clip's start. The clip ends 1.32 s later, and the sound fades over `Fade = 0.6` from there. That holds for the AI's low-health rally and the morph's screech alike.
    - `Mobs.Wolf.Dash` plays a random one of Dash 1–3 at frame 10 of `M1s_DashL`/`R`/`B`, with the takeoff dust.
    - `At` (seconds, or a list) or `Marker` cue a `Sound`; `Anchor = "Partner"` plays it from the scene partner.
    - `Hold = true` stops the sound with the clip. Alone it plays from the clip's start (the choking loop). `Fade` on the cue replaces `HoldFade` (0.2 s) for that sound.
    - `Hold` with `At` replays it at that time on every loop, cutting off the previous take.
    - `Hold = "Scene"` plays from the clip's start and stops when the character's pair scene ends, through every intro and loop after it. The dive grapples use it: Face punch (6.15 s) from `TackleHitAttacker`'s first frame, Face slam (6.46 s) from `TackleHitAttackerBack`'s. Both play from the diver, whose client starts them on its predicted intro. These two takes are the only sounds cued on the grapples (scene strikes are `Still` hits, which play no hit sound).
    - **Check a sound's length before cueing it per beat.** A take that already holds every hit, cued on each `Hit` marker, stacks up to five copies at once.
- **Clean-up:** a one-shot destroys itself (and any world-position holder) when it ends. A looped one plays until stopped.
- **Mixing:** each top-level category plays through a `SoundGroup` of that name in `SoundService`, client-side only (`Config.Groups` volumes). A group already placed there is used instead of making one.
- **Preloading:** `PreloadHandler` adds `SoundService:PreloadList()` to its batch, so every library id loads with the rest of `Storage`. `Splashes.PreloadList` does the same for the splash sheets, and keeps them drawn in a corner pixel: an image never drawn before comes up a frame or more late.
  - **Hand it instances, not ids:** `PreloadAsync` fails on a bare image id and loads the same one from an `ImageLabel`.
  - **Resident copies keep sounds on time.** A fresh `Sound` of an id with no other copy alive reloads its file and starts ~0.23 s late, two-thirds of a sprint step.
    - So each client keeps one silent, never-played copy of every id in `SoundService.Resident` (`Config.Resident`): the preloaded ones, plus any id the first time it plays.
    - With a copy held, a new `Sound` starts within a frame (0.005–0.02 s).
    - A copy has to sit in the game tree: one held in a script with no parent, or preloaded and then dropped, doesn't help.
- **Server or client:** it runs on either. A server-played sound replicates to everyone, while a client-played one is heard only by that client. `Find` only sees what its own machine started.
- **Trying one:** `sound Weapons.Dagger.Hit` in the console plays it on you; `sound stop` silences them.

---

## The console

Konsole is vendored at `ReplicatedStorage/Utilities/Konsole` and is **not edited** — add commands
through its public API from `Server/Services/System/KonsoleService.luau`. Open it in game with `;` or `F2`.

```
give <weapon> [target]     spawn [npc] [weapon] [count]
clearweapons [target]      clearnpcs
debug [on|off|toggle]      aggro [on|off|toggle]
arm <weapon>               mob [name] [count]
ai [section|verb] [all]    morph <mob|off> [target]
unmorph [target]           outfit <set|off> [target]
pickup <kind> <item> [tier]      tributes [cannon]
loadmatch [arena]          opening [all] [seconds] | opening stop
carrier [aggro]            slain [name]
archer [miss|hit|fire|off] [count]
fire [camp|me|arrow|off]
noise [kind] [loudness%] [seconds]
disaster [kind|stop] [1-12|here]
fall [studs]
```

`spawn Dummy Sword 2` drops two sword dummies; `arm` re-equips every NPC in `World.Live` (Melee
disarms) and `aggro` flips their `Aggressive` attribute — see "The attacking dummy".

`fall 45` lifts the caller 45 studs and lets go, and says what that fall costs with and without a roll.
It is 30 when no number is given, and it refuses with a roof overhead.

`course [name]` (also `parkour`) puts a test course up over the map and takes the caller to it; `course off` takes it
away and puts everyone back. A course is any Model with a `PrimaryPart` (where you arrive) in
`ServerStorage.Courses` (place only), found by name. `Parkour` has walls from 8 to 26 studs, ledges, rough rock and
gaps to fall short of.

`debug` drives everything debug-gated at once — hitbox volumes, the per-swing hit report and the
status UI (including the mob brain line any server system can set through the `DebugService.Settings.Overhead`
attribute) — through `DebugService`, which is a replicated attribute on `ReplicatedStorage`. Unset it
falls back to `DebugService.Settings.Default`, which is `false` (Jae, 2026-12-14: debug overheads off by
default, in Studio too), so `debug` turns it on. Read it with
`controller.DebugService.IsEnabled()` and follow it with `.Changed(fn)`.

Access is a name → userId whitelist in `KonsoleService.Settings`; both must match.

`Konsole.host()` is called exactly once and merges the library's own built-ins (`clear`, `cmds`,
`ranks`, `kick`, `ban`, `kill`, `bring`, `tp`), so do not redeclare those. The library resolves its
internals with Luau string requires, which makes its directory layout load-bearing — never flatten
it.

---

## Known rough edges

Real, current, and worth knowing before you trip over them:

- **Weapon config keys are not validated** — typos fall back silently.
- **`--!strict` is on 4 of 173 authored files.**
- **`selene.toml` exists but `selene` is not in `aftman.toml`**, so lint cannot run.
- **`CharacterService` reads `Controller._IsPlayer`**, which nothing assigns — that branch is dead.
- **`Workspace.WeaponIdles`** holds roughly 40k `Pose`/`Keyframe` instances that clone into every
  playtest. It is animation authoring data with no runtime use.
