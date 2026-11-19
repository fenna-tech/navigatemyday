Slice: B9-1   Base: ac312ed   Budget: 3   Planned: 3

File: test/data/eta/caching_eta_estimator_test.dart (unit). All cases must FAIL on current code.
Origin is always `etaOrigin` (a "lat, lng" pair, so the origin never hits the geocoder); only destinations are geocoded.

| ID | Level | Target | Covers | Risk | Given | When | Then | Data/doubles |
|----|-------|--------|--------|------|-------|------|------|--------------|
| 1 | unit | CachingEstimator._resolve / geocodeMissTtl; test name `B9-R1: a failed lookup is remembered for 2 minutes, then retried` | B9-R1 | A transient miss hides the ETA for 1 h | Default `geocoder` has no entry for 'Nowhere Road'. First `ask(destination: 'Nowhere Road')` returns null (1 lookup). | `clock.advance(1m59s)`, ask again: still null, `coordinatesCalls` length 1. Then `clock.advance(1s)` (total 2:00), then `geocoder.coordinateResults['nowhere road'] = (latitude: 49.31, longitude: -123.01)`, ask again. | Third ask returns the source's minutes (20, the FakeRouteTimeSource default, as in the other tests); `coordinatesCalls` length 2. Current code: still null with 1 call (miss TTL is 1 h). | Existing `geocoder`, `clock`, `source`. No new hook. |
| 2 | unit | CachingEstimator._geocode; `B9-R2: geocoder lookups run one at a time in FIFO order; identical destinations share one` | B9-R2 (serialize, FIFO, share) | Parallel geocodes trip Apple's rate limit | Gated geocoder (see hook). Fire at once, without awaiting: ask('A St'), ask('B St'), ask('C St'), plus ask('A St', mode: walking) (identical to the first). | `await pumpEventQueue()`; then complete A's gate with a point, pump; complete B's gate, pump; complete C's gate, pump; `await Future.wait` on all asks. | After first pump: `startedOrder == ['a st']` only (one in flight). After A completes: `['a st','b st']`. After B: `['a st','b st','c st']`. `maxInFlight == 1` throughout; 'a st' looked up once (the walking ask shared it). All four asks return 20. Current code: all three start at once (startedOrder length 3 after first pump, maxInFlight 3). | New test-local class in the test file (like the existing `_ThrowingGeocoder`), NOT a change to lib/ fakes. |
| 3 | unit | CachingEstimator._geocode slot release; `B9-R2: a thrown or null lookup releases the slot` | B9-R2 (release) | A failure leaves the lock held and all later geocodes hang | Same gated geocoder. Fire ask('A St'), ask('B St'), ask('C St') at once. | Pump. Fail A's gate with an error (throw); pump. Complete B's gate with null; pump. Complete C's gate with a point; pump; await all. | After the A failure, 'b st' starts; after B's null, 'c st' starts; `maxInFlight == 1`. Results: A null, B null, C 20. Also assert `startedOrder == ['a st']` after the first pump (fails on current code, which starts all three). A test timeout would show a leaked slot. | Same gated geocoder. |

## Hook for cases 2 and 3 (test-local, in the test file)
`class _GatedGeocoder extends FakeAddressGeocoder` overriding `coordinates(String text)`:
- `final List<String> startedOrder` : trimmed lowercase text appended when a lookup starts.
- `int inFlight`, `int maxInFlight`: increment on start (update max), decrement in a `finally` when the lookup ends.
- `final Map<String, Completer<GeoPoint?>> gates`: created on start per text; the lookup awaits `gate.future`.
- Test completes with `gates['a st']!.complete(point)` / `.complete(null)` / `.completeError(StateError('x'))`.
Use `pumpEventQueue()` (flutter_test) between steps. A thrown lookup is swallowed by the estimator, so the geocoder may throw. Note `maxInFlight` counts only calls into the geocoder, so on the current code it hits 3.
Destinations need no real addresses; the geocoder double returns the point, and `source` returns 20.

## Existing test to replace
`'a failed lookup is remembered for one hour'` (group 'CachingEtaEstimator geocode cache', line ~177) asserts 59 min cached then 60 min retried. It contradicts B9-R1: DELETE it and put case 1 in its place (same group).
Also update the doc comment in lib (`[geocodeMissTtl] (1 h)` -> 2 min) when the code is fixed.

## Already covered
- Identical concurrent geocodes share one lookup: 'identical concurrent geocodes share one lookup' (line ~196); case 2 only re-asserts it inside the gated flow.
- A thrown lookup is not cached: 'a thrown lookup is not cached'.
- `source.minutes` concurrency/FIFO/slot release (maxConcurrent): group 'CachingEtaEstimator concurrency'. It does not cover the geocoder, hence cases 2 and 3.

## Not tested, why
- Platform geocoder timeout/error mapping (PlatformAddressGeocoder): outside B9-1 rules; needs a platform channel.
- Retrying a thrown lookup after the miss TTL: thrown lookups are already uncached.
- Cap value inside the geocoder queue being configurable: not specified (fixed at 1).

## Over budget
None.
