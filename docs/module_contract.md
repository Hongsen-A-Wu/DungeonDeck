# Dungeon Deck: Module Interface Contract

## Project Overview

Dungeon Deck is an FPGA-based role-playing game (RPG) featuring
map exploration, NPC interaction, dialogue, turn-based card
combat, and enemy AI.

- Platform: DE1-SoC FPGA
- Language: Verilog HDL
- System Clock: 50 MHz
- Input Device: PS/2 Keyboard
- Output Device: VGA Monitor
- Top-level Module: `game_top`

## 1. Scene IDs (3-bit)

All game scenes are represented using a shared 3-bit scene
identifier, `scene[2:0]`.

| Scene ID | Binary | Scene |
|----------|--------|-------|
| 0 | `3'b000` | Town |
| 1 | `3'b001` | House 1 |
| 2 | `3'b010` | House 2 |
| 3 | `3'b011` | Dungeon |
| 4 | `3'b100` | Battle |
| 5 | `3'b101` | Victory |
| 6 | `3'b110` | Defeat |
| 7 | `3'b111` | Start |

All modules must use the same scene ID definitions.

The `game_fsm` module is responsible for managing the current
scene and all scene transitions.

The game initializes in the START scene after a system reset.

### Scene Transitions

- START -> TOWN: Player confirms the start screen.
- TOWN -> HOUSE1: Player interacts with the House 1 entrance.
- TOWN -> HOUSE2: Player interacts with the House 2 entrance.
- TOWN -> DUNGEON: Player interacts with the dungeon entrance.
- HOUSE1 -> TOWN: Player exits House 1.
- HOUSE2 -> TOWN: Player exits House 2.
- DUNGEON -> TOWN: Player returns from the dungeon.
- DUNGEON -> BATTLE: Player interacts with the enemy and
  completes the required dialogue.
- BATTLE -> VICTORY: Player defeats the enemy.
- BATTLE -> DEFEAT: Player loses the battle.
- VICTORY -> TOWN: Player returns to town.
- DEFEAT -> TOWN: Player returns to town.

Other modules must not independently modify the current scene.

## 2. Exploration Mode Coordinate System

### 2.1 Tile-based Coordinate System

The exploration system uses a tile-based map shared by the
game logic and rendering modules.

- Map width: 20 tiles.
- Map height: 15 tiles.
- `player_x[4:0]`: Horizontal player coordinate, ranging from
  0 to 19.
- `player_y[4:0]`: Vertical player coordinate, ranging from
  0 to 14.
- Coordinate origin: Top-left corner of the map.
- Positive x-direction: Right.
- Positive y-direction: Down.

Player movement must remain within the valid map boundaries
and respect the collision rules of the current scene.

### 2.2 Display Coordinate System

The project uses a 160 x 120 logical VGA canvas.

| Parameter | Value |
|-----------|-------|
| Map dimensions | 20 x 15 tiles |
| Logical canvas | 160 x 120 pixels |
| Logical tile size | 8 x 8 pixels |
| Background asset resolution | 320 x 240 pixels |
| Physical VGA resolution | 640 x 480 pixels |
| Physical tile size | 32 x 32 pixels |
| Color depth | 9-bit RGB |

Each logical tile occupies an 8 x 8 pixel region.

Each tile in a 320 x 240 background image occupies a
16 x 16 pixel region.

The rendering module is responsible for mapping background
image coordinates to logical VGA coordinates.

The logical canvas is scaled to the physical VGA display
by the VGA Adapter.

### 2.3 Interaction Locations

The exploration module manages interaction locations,
including:

- House 1 entrance: `(4,6)`
- House 2 entrance: `(4,13)`
- Dungeon entrance: `(10,12)`
- Dungeon enemy interaction area.
- House exit locations.
- NPC interaction areas.

Interaction coordinates must match the corresponding
background images and collision rules.

The exploration module is responsible for determining
whether the player is at or near a valid interaction point.

### 2.4 Player Position Management

The exploration module is responsible for:

- Updating the player's position.
- Detecting map boundaries.
- Handling movement restrictions and collisions.
- Detecting interaction locations.
- Updating the player's facing direction.
- Storing return positions when entering another scene.
- Restoring appropriate player positions when returning
  to a previous scene.

Rendering modules must not modify the player's coordinates.

## 3. Input Events

### 3.1 PS/2 Keyboard Input

The PS/2 keyboard controller receives keyboard scan codes.

The `input_decoder` module converts valid keyboard events
into game control signals.

Game logic modules must consume decoded input signals
instead of interpreting raw PS/2 scan codes independently.

### 3.2 Exploration Input Signals

| Signal | Width | Description |
|--------|-------|-------------|
| `move_up` | 1 bit | Move upward |
| `move_down` | 1 bit | Move downward |
| `move_left` | 1 bit | Move left |
| `move_right` | 1 bit | Move right |
| `confirm` | 1 bit | Confirm or interact |
| `back` | 1 bit | Return or exit |
| `restart` | 1 bit | Restart the game |

Movement is controlled using WASD or the supported arrow
keys.

The Enter key is used for confirmation and interaction.

The Escape key is used for returning, exiting, or ending
a combat turn, depending on the current game state.

### 3.3 Combat Input Signals

| Signal | Width | Description |
|--------|-------|-------------|
| `in_battle` | 1 bit | Indicates combat mode |
| `player_selected_index` | 2 bits | Selected card index |
| `play_card_pulse` | 1 bit | Play the selected card |
| `end_turn_pulse` | 1 bit | End the player's turn |

The selected card index ranges from 0 to 3.

The input decoder must interpret keyboard events according
to the current game mode.

Exploration movement commands must not move the player
while the game is in the battle scene.

### 3.4 Input Processing Rules

- Action events are represented as single-clock-cycle
  pulses.
- Each valid pulse triggers its corresponding action once.
- Keyboard break codes must not trigger additional actions.
- Extended keyboard scan codes must be handled correctly.
- Persistent state signals, such as the selected card
  index, are not single-clock-cycle pulses.
- Input events must be interpreted according to the
  current scene and game state.
- Holding a key must not be interpreted as a new action
  on every system clock cycle.

## 4. Game FSM Interface

The `game_fsm` module is the central controller responsible
for scene management.

### Inputs

The game FSM receives:

- System clock and reset.
- Confirmation and return events.
- Valid interaction events.
- House entrance detection signals.
- House exit detection signals.
- Dungeon entrance detection signals.
- Enemy interaction events.
- Dialogue completion events, where applicable.
- Battle victory and defeat signals.

### Outputs

| Signal | Width | Description |
|--------|-------|-------------|
| `scene` | 3 bits | Current game scene |

### Responsibilities

- Initialize the game in the START scene.
- Process valid scene transition requests.
- Prevent invalid scene transitions.
- Enter the battle scene when the required enemy
  interaction is completed.
- Enter the victory or defeat scene according to the
  combat result.
- Coordinate scene changes with the exploration and
  rendering systems.

The game FSM does not directly render VGA pixels or
calculate combat damage.

## 5. Dialogue System

The dialogue system is divided into three main modules:

- `dialogue_controller`
- `dialogue_rom`
- `text_printer`

### 5.1 Dialogue Controller

The `dialogue_controller` module manages dialogue
activation, page progression, and dialogue completion.

#### Inputs

| Signal | Width | Description |
|--------|-------|-------------|
| `clock` | 1 bit | System clock |
| `resetn` | 1 bit | Active-low reset |
| `start_allowed` | 1 bit | Allows a dialogue to begin |
| `start_dialogue_id` | 2 bits | Requested dialogue ID |
| `confirm_pulse` | 1 bit | Confirm or advance dialogue |
| `back_pulse` | 1 bit | Exit dialogue |

#### Outputs

| Signal | Width | Description |
|--------|-------|-------------|
| `dialogue_active` | 1 bit | Indicates an active dialogue |
| `dialogue_id` | 2 bits | Current dialogue ID |
| `dialogue_page` | 2 bits | Current dialogue page |
| `dialogue_finished_pulse` | 1 bit | Dialogue completion event |

### 5.2 Dialogue IDs

| Dialogue ID | Character |
|-------------|-----------|
| 0 | No dialogue |
| 1 | House 1 Elder |
| 2 | House 2 Scholar |
| 3 | Dungeon Goblin |

Each dialogue currently supports two pages.

The player advances the dialogue using the confirmation
input.

The completion pulse is used to notify the top-level
game logic that the dialogue has ended.

### 5.3 Dialogue ROM

The `dialogue_rom` module stores predefined dialogue text
and provides ASCII character data to the text renderer.

#### Inputs

| Signal | Width | Description |
|--------|-------|-------------|
| `dialogue_id` | 2 bits | Current dialogue ID |
| `page` | 2 bits | Current dialogue page |
| `char_index` | 6 bits | Requested character index |

#### Outputs

| Signal | Width | Description |
|--------|-------|-------------|
| `ascii_code` | 8 bits | ASCII code of the requested character |

Each dialogue page contains:

- Two lines of text.
- 18 characters per line.
- A maximum of 36 characters per page.
- 8-bit ASCII encoding for each character.

The dialogue ROM is responsible only for text storage
and character lookup.

### 5.4 Text Printer

The `text_printer` module renders dialogue text and the
dialogue box over the existing scene.

#### Inputs

| Signal | Width | Description |
|--------|-------|-------------|
| `dialogue_active` | 1 bit | Dialogue visibility |
| `dialogue_id` | 2 bits | Current dialogue ID |
| `dialogue_page` | 2 bits | Current dialogue page |
| `pixel_x` | 8 bits | Current logical pixel x-coordinate |
| `pixel_y` | 7 bits | Current logical pixel y-coordinate |

#### Outputs

| Signal | Width | Description |
|--------|-------|-------------|
| `overlay_valid` | 1 bit | Indicates a valid dialogue overlay pixel |
| `overlay_color` | 9 bits | RGB color of the overlay pixel |

The text printer is responsible for:

- Rendering the dialogue box background.
- Rendering the dialogue box border.
- Displaying ASCII characters using the font system.
- Determining whether the current pixel belongs to the
  dialogue overlay.
- Providing the overlay color to the top-level renderer.

When `overlay_valid` is asserted, the dialogue overlay
takes priority over the underlying exploration graphics.

The text printer must not modify dialogue state.

## 6. Combat System

The combat system implements turn-based card combat
between the player and the enemy.

### 6.1 Combat Parameters

| Parameter | Value |
|-----------|-------|
| Player maximum HP | 100 |
| Enemy maximum HP | 50 |
| Energy per turn | 3 |
| Maximum energy | 15 |
| Maximum hand size | 4 |
| Card ID width | 4 bits |
| Card selection index width | 2 bits |

### 6.2 Combat Controller

The `combat` module is responsible for managing the
complete battle state.

#### Control Inputs

| Signal | Description |
|--------|-------------|
| `start_battle` | Initialize a new battle |
| `play_card_pulse` | Play the selected card |
| `end_turn_pulse` | End the player's turn |
| `player_selected_index` | Selected card index |

#### Combat State

The combat controller manages:

- Player health.
- Enemy health.
- Player energy.
- Enemy energy.
- Player block.
- Enemy block.
- Current turn.
- Selected card validity.
- Selected card affordability.
- Card effects.
- Victory and defeat conditions.

#### Control Outputs

| Signal | Description |
|--------|-------------|
| `player_turn` | Indicates the player's turn |
| `victory` | Indicates that the player has won |
| `defeat` | Indicates that the player has lost |
| `selected_card_id` | ID of the selected card |
| `selected_card_valid` | Indicates a valid selected card |
| `selected_card_affordable` | Indicates sufficient energy |

The combat module is the authoritative controller of
combat state.

Other modules must not independently modify health,
energy, block, or combat results.

### 6.3 Combat State Machine

The combat controller uses a finite state machine to
manage battle progression.

The major combat states include:

- `S_IDLE`: Waiting for a battle to begin.
- `S_PLAYER_PREP`: Preparing the player's turn.
- `S_PLAYER`: Processing player actions.
- `S_PLAYER_WAIT`: Waiting for player card operations.
- `S_ENEMY_PREP`: Preparing the enemy's turn.
- `S_ENEMY`: Processing enemy actions.
- `S_ENEMY_WAIT`: Waiting for enemy card operations.
- `S_FINISHED`: Battle completed.

### 6.4 Combat Rules

- Each battle initializes the required health, energy,
  hand, and turn states.
- Only valid cards may be played.
- A card may only be played if sufficient energy is
  available.
- Playing a card consumes its required energy.
- Card effects are determined by the card ROM.
- Damage is processed according to the current block
  and health values.
- Healing must not exceed maximum health.
- Energy must not exceed the maximum supported value.
- The player may only perform combat actions during
  the player's turn.
- The enemy may only perform combat actions during
  the enemy's turn.
- Victory occurs when the enemy's health reaches zero.
- Defeat occurs when the player's health reaches zero.
- Combat results remain available until the battle
  state is reset or reinitialized.

## 7. Card ROM

The `card_rom` module stores the attributes of all
supported cards.

### 7.1 Card Interface

The card ROM receives a 4-bit card ID and outputs the
corresponding card attributes.

| Signal | Description |
|--------|-------------|
| `card_valid` | Indicates a valid card ID |
| `card_type` | Card category |
| `energy_cost` | Energy required to play the card |
| `damage` | Damage dealt by the card |
| `block` | Defensive block provided by the card |
| `heal` | Health restored by the card |
| `draw_count` | Number of additional cards drawn |
| `energy_gain` | Additional energy provided |
| `card_name` | ASCII-encoded card name |

### 7.2 Card Categories

Cards are divided into three main categories:

- ATTACK: Deals damage to the opponent.
- EFFECT: Provides healing, card drawing, energy,
  or other supported effects.
- DEFENSE: Provides defensive block.

### 7.3 Card Definitions

| ID | Name | Energy Cost | Effect |
|----|------|-------------|--------|
| 0 | STRIKE | 1 | Deal 6 damage |
| 1 | HEAL | 1 | Restore 4 HP |
| 2 | BLOCK | 1 | Gain 5 block |
| 3 | DOUBLE | 2 | Deal 10 damage |
| 4 | BASH | 2 | Deal 8 damage |
| 5 | SHIELD | 2 | Gain 10 block |
| 6 | CHARGE | 0 | Gain 1 energy |
| 7 | DRAW2 | 1 | Draw 2 cards |
| 8 | HEAVY | 3 | Deal 16 damage |
| 9 | GUARD | 1 | Gain 6 block |

The card ROM is the shared source of card attributes
for the combat controller, enemy AI, and battle UI.

Card attributes must not be independently duplicated
with conflicting values in other modules.

## 8. Hand and Deck Interface

The player and enemy each have a hand of up to four
cards.

Each card is represented using a 4-bit card ID.

A complete four-card hand can be represented using
a 16-bit packed signal.

| Signal | Description |
|--------|-------------|
| `player_hand` | Player's current hand |
| `enemy_hand` | Enemy's current hand |
| `player_hand_count` | Number of valid player cards |
| `enemy_hand_count` | Number of valid enemy cards |

The hand count ranges from 0 to 4.

Card indices range from 0 to 3.

### Hand Management Events

The combat controller communicates with the hand and
deck management logic using events including:

- Player turn start.
- Enemy turn start.
- Player card draw request.
- Enemy card draw request.
- Player card used event.
- Enemy card used event.

Card draw requests must include the required number
of cards.

Card used events must include the corresponding
card index.

Hand management logic must maintain consistent card
counts and card positions after drawing or using cards.

## 9. Enemy AI

The `enemy_ai` module determines which card the enemy
should play during its turn.

### Inputs

| Signal | Width | Description |
|--------|-------|-------------|
| `enemy_hand` | 16 bits | Enemy's packed card hand |
| `enemy_hand_count` | 3 bits | Number of valid cards |
| `enemy_energy` | 4 bits | Available enemy energy |

### Outputs

| Signal | Width | Description |
|--------|-------|-------------|
| `selected_valid` | 1 bit | Indicates a playable card |
| `selected_index` | 2 bits | Selected hand index |
| `selected_card_id` | 4 bits | Selected card ID |

### Card Selection Rules

The enemy AI follows the priority order:

1. ATTACK
2. EFFECT
3. DEFENSE

Among affordable attack cards, the AI prioritizes
the card with higher damage.

The enemy AI must:

- Ignore invalid cards.
- Ignore cards outside the valid hand range.
- Ignore cards that require more energy than available.
- Return a valid card selection whenever an appropriate
  playable card exists.
- Indicate an invalid selection when no card can be
  played.

The enemy AI only recommends a card.

The combat controller is responsible for executing
the selected action and updating combat state.

## 10. Rendering Architecture

Game logic and graphical rendering must remain separate.

### 10.1 Game Logic Responsibilities

Game logic modules manage:

- Current game scene.
- Player position and direction.
- Interaction state.
- Dialogue state.
- Player and enemy health.
- Player and enemy energy.
- Player and enemy block.
- Card hands and card selection.
- Combat turn state.
- Victory and defeat conditions.

Game logic modules must not directly generate VGA
pixel colors.

### 10.2 Rendering Responsibilities

Rendering modules are responsible for:

- Selecting the correct background image.
- Rendering the player sprite.
- Rendering scene-specific objects.
- Rendering dialogue boxes and dialogue text.
- Rendering battle information and card attributes.
- Generating pixel colors for the VGA output system.

Rendering modules consume game state but must not
modify it.

### 10.3 VGA Adapter

The project uses the VGA Adapter-based framebuffer
architecture.

The VGA Adapter is responsible for:

- Receiving logical pixel coordinates and color data.
- Writing pixels into the framebuffer.
- Reading the framebuffer.
- Generating physical VGA output signals.

The rendering system calculates the appropriate
pixel color according to the current logical
pixel coordinates and game state.

The resulting pixel data is passed to the VGA Adapter
through its write interface.

## 11. Background and Sprite Rendering

### 11.1 Background Images

Background images are stored in ROM using Memory
Initialization Files (MIF).

Background resources include:

- Start screen.
- Town map.
- House 1 map.
- House 2 map.
- Dungeon map.

Additional scene-specific graphics may be used for
battle, victory, and defeat screens.

The rendering system selects the appropriate image
according to the current scene.

### 11.2 Color Format

All graphical resources use a 9-bit RGB color format.

```verilog
color[8:6]  // Red
color[5:3]  // Green
color[2:0]  // Blue
```

Each color channel contains three bits.

All background images, sprites, text colors, and
rendering modules must use the same RGB format.

### 11.3 Player Sprite

The player sprite is stored as a 16 x 16 pixel
graphical resource.

The rendering module determines the player's display
position using `player_x` and `player_y`.

Sprite sampling must be consistent with the logical
canvas resolution.

The player's facing direction is provided by the
exploration module.

The sprite renderer must not modify the player's
position or movement state.

### 11.4 Scene Synchronization

Background selection, ROM addressing, and pixel color
output must remain synchronized during scene changes.

Scene transition control must prevent incorrect
background data from being displayed when changing
between scenes.

ROM read latency must be considered when combining
background and sprite pixel data.

## 12. Battle UI

The `battle_text` module renders combat information
during the battle scene.

The displayed information includes:

- Player HP.
- Enemy HP.
- Available energy.
- Current turn.
- Selected card name.
- Selected card information.

The battle UI uses the shared ASCII font rendering
system.

Text is rendered using 5 x 7 character glyphs within
8 x 8 character cells.

The battle renderer receives combat state from the
combat controller and card attributes from the card ROM.

It must not directly modify combat state.

Battle UI elements must only be displayed when the
current scene is BATTLE.

## 13. Rendering Layer Priority

The top-level rendering logic is responsible for
combining graphical layers.

The general rendering priority, from highest to
lowest, is:

1. Active dialogue overlay.
2. Active battle UI overlay.
3. Player sprite and scene-specific objects.
4. Scene background.

Overlay modules provide:

- A validity signal indicating whether the current
  pixel belongs to the overlay.
- A 9-bit RGB color signal.

The top-level rendering logic selects the color of
the highest-priority valid layer.

Overlays must only be enabled in their corresponding
game scenes or states.

## 14. Clock and Reset Conventions

### 14.1 System Clock

The main game logic operates using the 50 MHz system
clock provided by the DE1-SoC board.

Sequential game logic must use the system clock unless
a module explicitly requires a separate clock domain.

### 14.2 Reset

The main reset signal uses the active-low convention:

```verilog
resetn
```

- `resetn = 0`: Reset asserted.
- `resetn = 1`: Normal operation.

Sequential modules must initialize their internal
state to valid values during reset.

Reset behavior includes:

- Resetting the scene FSM.
- Initializing player coordinates.
- Clearing active dialogue state.
- Clearing combat results.
- Initializing required control signals.
- Clearing transient action pulses.

### 14.3 Sequential and Combinational Logic

Sequential logic should use non-blocking assignments:

```verilog
always @(posedge clock or negedge resetn) begin
    if (!resetn) begin
        state <= INITIAL_STATE;
    end
    else begin
        state <= next_state;
    end
end
```

Combinational logic should use blocking assignments:

```verilog
always @(*) begin
    output_signal = default_value;

    // Combinational logic
end
```

Combinational blocks must provide default assignments
where required to avoid unintended latch inference.

## 15. Top-level Integration

The `game_top` module integrates the complete game
system.

Major components include:

| Module | Responsibility |
|--------|----------------|
| `game_top` | System integration |
| `input_decoder` | Keyboard input decoding |
| `game_fsm` | Scene management |
| `exploration` | Player movement and interaction |
| `dialogue_controller` | Dialogue state management |
| `dialogue_rom` | Dialogue text storage |
| `text_printer` | Dialogue graphics rendering |
| `combat` | Combat state management |
| `card_rom` | Card attribute storage |
| `enemy_ai` | Enemy card selection |
| `battle_text` | Battle UI rendering |
| `printer` | Background and sprite rendering |
| VGA Adapter | Framebuffer and VGA output |

The top-level module is responsible for:

- Connecting module inputs and outputs.
- Distributing clock and reset signals.
- Routing input events according to the current scene.
- Coordinating exploration, dialogue, and combat.
- Generating scene-entry events.
- Combining graphical rendering layers.
- Connecting the final pixel output to the VGA Adapter.

The top-level module should coordinate existing modules
rather than duplicate their internal functionality.

## 16. Verification and Testing

Each major module should be verified independently
before full system integration.

### 16.1 Scene FSM Testing

The scene FSM testbench should verify:

- Initial START scene.
- START to TOWN transition.
- House entrance and exit transitions.
- Dungeon entrance and exit transitions.
- Battle entry.
- Victory transition.
- Defeat transition.
- Return transitions.
- Reset behavior.

### 16.2 Exploration Testing

Exploration testing should verify:

- Movement in all four directions.
- Map boundary restrictions.
- Collision detection.
- Interaction location detection.
- Scene-dependent movement behavior.
- Player return position restoration.

### 16.3 Dialogue Testing

Dialogue testing should verify:

- Correct dialogue activation.
- Correct dialogue ID selection.
- Dialogue page progression.
- Dialogue cancellation.
- Dialogue completion pulse.
- Correct ASCII character lookup.
- Correct overlay visibility.

### 16.4 Combat Testing

Combat testing should verify:

- Battle initialization.
- Player and enemy turn transitions.
- Valid card execution.
- Rejection of unaffordable cards.
- Damage calculation.
- Block calculation.
- Healing.
- Energy updates.
- Card drawing.
- Enemy card selection.
- Victory and defeat detection.
- Combat reset behavior.

### 16.5 Card ROM Testing

The card ROM testbench should verify:

- Valid card IDs.
- Card categories.
- Energy costs.
- Damage values.
- Block values.
- Healing values.
- Additional card effects.
- ASCII card names.
- Invalid card handling.

### 16.6 Rendering Testing

Rendering testing should verify:

- Correct background selection.
- Correct sprite position.
- Correct RGB color format.
- Dialogue overlay rendering.
- Battle text rendering.
- Correct rendering layer priority.
- Scene transition synchronization.
- VGA output on the DE1-SoC board.

## 17. Project Directory Structure

```text
DungeonDeck/
├── quartus/
│   ├── game_top.qpf
│   └── game_top.qsf
├── rtl/
│   ├── game_top.v
│   ├── game_fsm.v
│   ├── input_decoder.v
│   ├── exploration.v
│   ├── dialogue_controller.v
│   ├── dialogue_rom.v
│   ├── text_printer.v
│   ├── combat.v
│   ├── card_rom.v
│   ├── enemy_ai.v
│   ├── battle_text.v
│   ├── printer.v
│   └── ...
├── sim/
│   ├── tb_game_fsm.v
│   ├── tb_card_rom.v
│   ├── tb_battle_text.v
│   └── ...
├── data/
│   ├── start.mif
│   ├── town_refined_320x240_rgb333.mif
│   ├── house1_320x240_rgb333.mif
│   ├── house2_320x240_rgb333.mif
│   ├── dungeon_320x240_rgb333.mif
│   ├── player_16x16.mif
│   └── ...
└── README.md
```

- `quartus/`: Quartus project files and hardware settings.
- `rtl/`: Verilog hardware implementation.
- `sim/`: Simulation files and testbenches.
- `data/`: Graphical resources and ROM initialization files.

## 18. Module Integration Rules

All team members must follow the following rules:

- Use consistent scene ID definitions.
- Use consistent signal names and signal widths.
- Maintain the shared coordinate system.
- Maintain the shared 9-bit RGB color format.
- Keep game logic separate from rendering logic.
- Use single-clock-cycle pulses for action events.
- Assign each persistent game state to one authoritative
  module.
- Avoid multiple modules driving the same state signal.
- Avoid duplicating card attributes across modules.
- Ensure all module outputs have defined reset behavior
  or valid combinational defaults, as appropriate.
- Verify individual modules before integrating them.
- Update this interface contract whenever a module
  interface changes.
- Communicate interface changes to affected team members
  before merging changes into the main branch.
  