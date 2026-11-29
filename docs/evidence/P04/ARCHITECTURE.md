# P04 simulation architecture and economy

## Data and clock

WorldData contains a versioned simulation payload of people, households, stores, jobs, construction progress, employment, stock ledger and timers. Game art consumes these records. Character assets and GLB scale have no effect on capacity, rates or worker speed. Every villager has a stable ID and a generic fictionalized display name. No historical claims, births, aging or irreversible mortality are modeled.

The clock defaults to 5 fixed ticks per real-time second at 1×. One simulation second represents one in-game minute. The clock supports pause, 1×, 2× and 4×. Movement accumulates in world cells with fractional positions, and the actor layer interpolates those positions independently. Needs evaluate once per simulation second. The scheduler rotates through workers and caps route starts per frame.

## Jobs and navigation

The job scheduler selects construction and delivery assignments based on priority, stock, distance, availability and outstanding reservations. Jobs hold a worker, source, destination, direction, quantity, progress and retry information. Outbound reservations are indexed from outstanding job records, and are released on pickup, cancellation or removal. An unsuccessful job waits before retry and keeps an actionable reason in the inspector. Cargo stays on the worker if a job fails after pickup and can be returned to storage. Jobs beyond the retry window are released.

WorldGrid provides shared passability and road weights for both P03 and P04. The navigation service surveys a settlement catchment and builds a reusable local AStar grid, falling back to a query-local grid outside that area. Terrain, occupancy, grades, bridge decks, fences and gates reuse P03 rules. Foundations refresh affected cells and nearby slopes. Network connectivity changes invalidate the local cache. One depleted or regrown tree updates its cell directly. Water draw locations on either bank use the same finite river deposit, so a camp need not cross a river just to drink from its own bank. Resource pathfinding targets walkable interaction cells.

## Inventory and ledger

`resources/world/settlement_rules.tres` records provisional defaults and the recipe. The standard scenario starts with 12 adults and four households, 60 food, 60 water, 30 timber, 22 stone, 16 clay and four tools. The carry limit is eight units. Movement defaults to 2.5 m per simulation second. Named building definitions continue to own costs and capacities.

Every physical delivery has a source pickup, an individual inventory while travelling, and destination drop-off. Construction consumes its required material bundle at the foundation and advances subsequent stages with labor. Workers bring timber, stone, clay, wild food and water from finite source records. A depleted tree updates Terrain3DInstancer and schedules regrowth after three in-game days if unobstructed. Regrowth enters the standing-resource ledger and becomes inventory only through harvesting. Needs consume stored food and water, and villagers rest at their assigned home or camp. Demolition clears assignment and records lost site stock while unrelated stores remain intact.

The workshop consumes two timber per unit of worked timber, and accumulated outputs are transported to storage. The automatic workshop shift can be disabled in the inspector. The inventory conservation check reconciles opening stock, gathering, production, consumption, construction and losses. Transfers count as throughput and add zero net stock.

## Save format and art

World save schema 3 reads legacy schemas 1 and 2 and stores simulation state alongside the generated base and construction edits. Active job and reservation references validate against restored IDs. The worker positions, cargo, needs and job phase persist. Navigation routes rebuild on demand from the saved positions. Earlier slots remain separate from the P04 slot.

The five reused worker GLBs contain no skins or animation clips. Temporary procedural pose, tilt, facing, scale and a carried bundle distinguish movement and activity. Nearby actors interpolate. Distant actors skip pose updates. The terrain, building and vegetation artwork were kept in use.

## Current boundaries

Roads, bridge plans and fence plans retain P03 placement semantics. Physical deliveries and labor drive buildings. There is no farming or livestock production yet. Source availability depends on the starting valley and local access. Exploratory population cases deliberately exceed the capacity of the default supplies and economy. The workshop output is stored for later construction recipes. There is no trading or full production chain beyond this recipe. The existing close-zoom grass and some water margin artifacts remain on the art track.

## Baseline and dependencies

P04 retains Godot 4.6.3, Terrain3D v1.0.2-stable and its instancer, the pinned Waterways snapshot, the existing Material Maker exports, and the orthographic camera. It adds no runtime addon. The P03 rollback archive is `.local/P03-checkpoint.tar`. Its SHA-256 is `234F63F1D31B3D141924E48BBAE3854E281A343EA1B90254144B7B7D60F65C92`. The inherited Terrain3D deprecation and detached Node3D exit warnings are visible in Godot logs. The latter also reproduces in a pre-P04 P02 standalone smoke log.

## Long-running result

The default-seed headless scenario ran 2,500 ticks after the basic clock checks, equivalent to about eight in-game hours. It saved with active jobs at tick 105 and resumed from the restored positions, inventories and work phases. At tick 2504 the yard, Jhupro and workshop were complete. The ledger recorded 22 construction and production deliveries, 12 completed labor stages, 42 gathering jobs, 108 drinks, 83 meals, 53 rests, 23 production jobs and five output hauling jobs. No path failure was logged in this scenario. Later assertions exercised demolition with active assignments, regrowth, water and gate restrictions, a validated bridge and visual replacement. Every stocked resource finished with a zero reconciliation difference.
