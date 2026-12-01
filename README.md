# Dungeon Deck — ECE241 FPGA RPG

Dungeon Deck is a roguelike deck-building role-playing game (RPG)
developed in Verilog HDL for the DE1-SoC FPGA as an ECE241 course
project at the University of Toronto.

The game combines tile-based exploration, NPC dialogue, turn-based
card combat, and enemy AI. Players explore different environments,
interact with characters, enter the dungeon, and defeat enemies
using cards with different abilities.

The game logic and graphics rendering are implemented in hardware
using Verilog, with a PS/2 keyboard for input and a VGA monitor
for graphical output.

## Features

### Map Exploration

- Tile-based movement on a 20 x 15 grid.
- Multiple explorable environments, including a town, two houses,
  and a dungeon.
- Player movement and directional sprite rendering.
- Map boundary and collision handling.
- Interactive entrances, exits, and NPCs.
- Scene-dependent player position management.

### NPC Dialogue

- Interactive NPCs with predefined dialogue.
- Multiple dialogue pages.
- Keyboard-controlled dialogue progression.
- Dialogue text stored in ROM using ASCII encoding.
- Dialogue boxes rendered over the existing game scene.

### Turn-Based Card Combat

- Player and enemy turn management.
- Health, energy, and defensive block systems.
- Card drawing, selection, and execution.
- Attack, defense, healing, and special effect cards.
- Energy-based card affordability checking.
- Enemy AI with automatic card selection.
- Victory and defeat detection.

### Graphics and User Interface

- Pixel-art backgrounds and character sprites.
- Start, exploration, battle, victory, and defeat screens.
- Dialogue text and graphical overlays.
- Battle UI displaying health, energy, turn information,
  and selected cards.
- ROM-based graphical resources.
- VGA output using 9-bit RGB color.

## Hardware and Software Requirements

### Hardware

- DE1-SoC FPGA development board
- PS/2 keyboard
- VGA monitor
- VGA cable
- USB-Blaster programming connection

### Software

- Intel Quartus Prime Lite Edition
- ModelSim
- Icarus Verilog (optional)
- Git

## Game Controls

The game is primarily controlled using a PS/2 keyboard.

### Exploration Controls

| Key | Action |
|-----|--------|
| W / Up Arrow | Move up |
| S / Down Arrow | Move down |
| A / Left Arrow | Move left |
| D / Right Arrow | Move right |
| Enter | Interact or confirm |
| Escape | Return or exit |
| R | Restart the game |

### Dialogue Controls

| Key | Action |
|-----|--------|
| Enter | Advance or complete dialogue |
| Escape | Close dialogue |

### Combat Controls

| Key | Action |
|-----|--------|
| Card selection keys | Select a card from the player's hand |
| Enter | Play the selected card |
| Escape | End the player's turn |

### Hardware Reset

`KEY[0]` is used as the active-low hardware reset.

## Gameplay

### Exploration

The game begins at the start screen. Press Enter to enter
the town.

The player can explore the town, enter houses, interact with
NPCs, and travel to the dungeon.

Player movement is based on a 20 x 15 tile map. The exploration
system manages player coordinates, movement restrictions,
interaction locations, and scene transitions.

### NPC Interaction

Approach an NPC and press Enter to initiate a dialogue.

Press Enter to advance through the dialogue pages or Escape
to close the dialogue.

Interacting with the dungeon enemy initiates the encounter
that leads to combat.

### Combat

Combat is based on a turn-based card system.

The player selects and plays cards using available energy.
Different cards provide different abilities, including dealing
damage, gaining defensive block, restoring health, drawing
additional cards, and gaining energy.

After the player ends their turn, the enemy AI selects and
plays available cards according to its decision rules.

The battle continues until either the player or the enemy
runs out of health.

Defeating the enemy leads to the victory screen, while losing
all player health leads to the defeat screen.

## Combat System

### Combat Parameters

| Parameter | Value |
|-----------|-------|
| Player maximum HP | 100 |
| Enemy maximum HP | 50 |
| Energy per turn | 3 |
| Maximum energy | 15 |
| Maximum hand size | 4 |

### Card Categories

The combat system supports three main card categories:

- **Attack:** Deal damage to the opponent.
- **Defense:** Gain defensive block to reduce incoming damage.
- **Effect:** Restore health, draw cards, or gain energy.

Card attributes are stored in a shared card ROM.

### Enemy AI

The enemy AI evaluates the cards in its hand and selects
a valid card according to its available energy.

The AI generally prioritizes cards in the following order:

1. Attack cards.
2. Effect cards.
3. Defense cards.

Among affordable attack cards, cards with higher damage
are prioritized.

The enemy AI selects actions, while the combat controller
executes card effects and updates battle state.

## System Architecture

The project follows a modular hardware architecture that
separates input processing, game logic, combat logic,
dialogue management, and graphics rendering.

```mermaid
flowchart TD
    A[PS/2 Keyboard] --> B[PS/2 Controller]
    B --> C[Input Decoder]

    C --> D[Game FSM]
    C --> E[Exploration]
    C --> F[Dialogue Controller]
    C --> G[Combat Controller]

    E --> D
    F --> D
    G --> D

    H[Card ROM] --> G
    H --> I[Enemy AI]
    I --> G

    D --> J[Graphics Renderer]
    E --> J

    F --> K[Dialogue Text Renderer]
    L[Dialogue ROM] --> K

    G --> M[Battle UI Renderer]
    H --> M

    J --> N[Rendering Layer Selection]
    K --> N
    M --> N

    N --> O[VGA Adapter]
    O --> P[VGA Monitor]
```

The top-level module connects the individual subsystems,
distributes control signals, and combines graphical output
before passing pixel data to the VGA Adapter.

Game logic modules are responsible for updating game state,
while rendering modules display the corresponding state
without modifying it.

## Game Scenes

All game scenes are represented using a 3-bit scene ID.

| Scene ID | Scene | Description |
|----------|-------|-------------|
| 0 | Town | Main exploration area |
| 1 | House 1 | First indoor environment |
| 2 | House 2 | Second indoor environment |
| 3 | Dungeon | Enemy encounter area |
| 4 | Battle | Turn-based card combat |
| 5 | Victory | Successful battle result |
| 6 | Defeat | Unsuccessful battle result |
| 7 | Start | Game start screen |

The game FSM manages transitions between these scenes.

## Project Modules

### Input and Game Logic

| Module | Description |
|--------|-------------|
| `game_top.v` | Top-level integration of the complete game |
| `button_pulse.v` | Hardware button synchronization and pulse generation |
| `input_decoder.v` | PS/2 scan code decoding and game input generation |
| `game_fsm.v` | Game scene management and transitions |
| `exploration.v` | Player movement, coordinates, and map interaction |
| `player_fsm.v` | Player state management |

### Dialogue System

| Module | Description |
|--------|-------------|
| `dialogue_controller.v` | Dialogue activation, progression, and completion |
| `dialogue_rom.v` | NPC dialogue text storage and ASCII character lookup |
| `text_printer.v` | Dialogue box and text rendering |

### Combat System

| Module | Description |
|--------|-------------|
| `combat.v` | Combat state machine and card effect execution |
| `card_rom.v` | Card attributes and ability definitions |
| `enemy_ai.v` | Enemy card evaluation and selection |

### Graphics Rendering

| Module | Description |
|--------|-------------|
| `printer.v` | Background and player sprite rendering |
| `text_printer.v` | Dialogue overlay rendering |
| `battle_text.v` | Battle information and text rendering |
| VGA Adapter | Framebuffer management and VGA output |

## Graphics Specifications

| Parameter | Specification |
|-----------|---------------|
| Logical resolution | 160 x 120 pixels |
| Physical VGA resolution | 640 x 480 pixels |
| Background asset resolution | 320 x 240 pixels |
| Map dimensions | 20 x 15 tiles |
| Logical tile size | 8 x 8 pixels |
| Player sprite resolution | 16 x 16 pixels |
| Color depth | 9-bit RGB (RGB333) |
| Font glyph size | 5 x 7 pixels |
| Character cell size | 8 x 8 pixels |

Background images and character sprites are stored using
Memory Initialization Files (MIF).

The rendering system combines background graphics, character
sprites, dialogue overlays, and battle UI elements.

Each RGB color channel uses three bits, allowing up to
512 different colors.

## Project Structure

```text
DungeonDeck/
├── data/           # Background images, sprites, and MIF resources
├── docs/           # Project documentation and module contracts
├── port/           # Hardware interface and support files
├── quartus/        # Quartus project and configuration files
├── rtl/            # Verilog RTL implementation
├── sim/            # Simulation files and testbenches
├── .gitignore
└── README.md
```

## Getting Started

### Clone the Repository

```bash
git clone https://github.com/Hongsen-A-Wu/DungeonDeck.git
cd DungeonDeck
```

### Open the Quartus Project

1. Launch Intel Quartus Prime.
2. Open `quartus/game_top.qpf`.
3. Ensure `game_top` is selected as the top-level entity.
4. Verify that all required Verilog source files and MIF
   resources are included.
5. Verify the target FPGA device and pin assignments.

The target FPGA device is the Cyclone V FPGA on the
DE1-SoC development board.

### Compile the Project

In Quartus Prime, select:

```text
Processing > Start Compilation
```

Ensure that compilation completes without errors before
programming the FPGA.

### Program the FPGA

1. Connect the DE1-SoC board to the computer.
2. Connect the PS/2 keyboard and VGA monitor to the board.
3. Open the Quartus Programmer.
4. Select the USB-Blaster programming hardware.
5. Add the generated `.sof` file.
6. Enable the Program/Configure option.
7. Click Start to program the FPGA.
8. Reset the game using `KEY[0]`.

The game start screen should appear on the VGA monitor
after successful programming and initialization.

## Simulation and Testing

Individual RTL modules can be simulated using ModelSim
or Icarus Verilog.

Testbenches are located in the `sim/` directory.

### Game FSM Simulation

```bash
iverilog -g2005-sv -s tb_game_fsm \
    -o /tmp/tb_fsm \
    rtl/game_fsm.v \
    sim/tb_game_fsm.v

vvp /tmp/tb_fsm
```

### Exploration Simulation

```bash
iverilog -g2005-sv -s tb_exploration \
    -o /tmp/tb_explore \
    rtl/exploration.v \
    sim/tb_exploration.v

vvp /tmp/tb_explore
```

### Input Decoder Simulation

```bash
iverilog -g2005-sv -s tb_input_decoder \
    -o /tmp/tb_ps2 \
    rtl/input_decoder.v \
    sim/tb_input_decoder.v

vvp /tmp/tb_ps2
```

### Card ROM Simulation

```bash
iverilog -g2005-sv -s tb_card_rom \
    -o /tmp/tb_card_rom \
    rtl/card_rom.v \
    sim/tb_card_rom.v

vvp /tmp/tb_card_rom
```

For modules with additional dependencies, include the
required RTL source files when compiling the testbench.

### Verification

Module-level and system-level verification cover:

- Scene initialization and transitions.
- Player movement and coordinate management.
- PS/2 keyboard input decoding.
- NPC dialogue progression.
- Card attribute lookup.
- Combat state transitions.
- Enemy card selection.
- Battle UI rendering.
- VGA display output.
- System reset behavior.

## Technical Specifications

| Parameter | Specification |
|-----------|---------------|
| Development board | DE1-SoC |
| FPGA family | Intel Cyclone V |
| Hardware description language | Verilog HDL |
| System clock | 50 MHz |
| Input interface | PS/2 |
| Output interface | VGA |
| Game control architecture | Finite State Machines |
| Graphics storage | ROM / MIF |
| Reset convention | Active-low |

## Design Principles

- Modular hardware architecture.
- Separation of game logic and graphics rendering.
- Shared module interface definitions.
- Single-clock-cycle input events.
- Finite state machine-based control.
- ROM-based graphical and textual resources.
- Independent module verification.
- Hardware-oriented implementation.

Detailed module interface specifications are available
in the `docs/` directory.

## Acknowledgements

Dungeon Deck was developed as a team project for ECE241
at the University of Toronto, Faculty of Applied Science
and Engineering.

The project uses course-provided FPGA resources, including
the VGA Adapter and PS/2 keyboard controller.

## License

This project is provided for personal, non-commercial
educational and reference purposes only.

Commercial use and unauthorized redistribution are prohibited.

See [LICENSE](LICENSE) for details.

## Academic Integrity

This repository contains an ECE241 course project developed
at the University of Toronto.

The source code and documentation are intended for educational
reference and portfolio demonstration only.

Students must not copy, reproduce, or submit any part of this
project as their own academic work.

Users are responsible for complying with the academic integrity
policies of their respective institutions.

## Third-Party Notices

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)
for information regarding third-party components and
their licensing terms.

## Contributors

| Contributor | Main Contributions |
|-------------|-------------------|
| [Hongsen Wu](https://github.com/Hongsen-A-Wu) | Game logic, exploration, input decoding, combat system, enemy AI, NPC dialogue, and documentation |
| [Zicheng Jiang](https://github.com/zacjiang77-ai) | VGA rendering, graphical assets, map design, battle graphics, deck management, and random number generation |

Both contributors collaborated on system design,
hardware integration, debugging, and optimization.

See [AUTHORS.md](AUTHORS.md) for detailed contributions.
