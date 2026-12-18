# Shadow Maze Game

A 3D first-person maze game in a spring-green aesthetic built in Godot. The player explores the environment, moves through the maze, and progresses toward the goal.

## Progress (Semester 1)

- [x] Base player scene (`Player.tscn`) and movement/input script (`Player.gd`)
- [x] Title/intro screen (`IntroScreen.tscn`)
- [ ] Full maze layout and room/corridor progression
- [ ] Enemy waves and final boss encounters
- [ ] Sound effects, UI polish, and level completion flow

## Screenshots

![Screenshot 1](screenshot1.png)
*Description for Screenshot 1: intro screen / starting view of the game.*

![Screenshot 2](screenshot2.png)
*Description for Screenshot 2: first-person view inside the maze environment.*

## Working Component Breakdown: Player Script (`Player.gd`)

* **File & role:** `Player.gd` (attached to `Player.tscn`, extending `CharacterBody3D`).
* **Execution & lifecycle:** Runs when the player scene is active and processes player input and movement state in Godot's loop.
* **What the player experiences:** First-person movement and controls with configurable `walk_speed`, `sprint_speed`, `jump_velocity`, combat/energy stats, and light range.
* **Effect of changing a parameter:** Adjusting `walk_speed` or `sprint_speed` under `@export_group("Movement")` directly changes how fast the character moves through the level.

## Plans for Semester 2

| Feature | Description | Priority |
| --- | --- | --- |
| Maze Levels | Complete the maze layout, corridors, and progression | High |
| Enemies & Boss | Implement enemy behaviors and the final boss fight | High |
| Combat & Pickups | Refine attacks, collectibles, and rewards | Medium |
| UI & Audio | Add menus, HUD prompts, and sound effects | Medium |
| Visual Polish | Improve lighting, visual effects, and environment details | Low |
