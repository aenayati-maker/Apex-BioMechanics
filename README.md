# Apex BioMechanics — Low-Cost EMG-Controlled Prosthetic Hand

E164 project by **APEX Mechanics**: Dylan Adili, Amy Enayati, Alex Bilello.

A prosthetic hand that performs a grab when the user flexes their forearm. We built this hand for under $105 using a MyoWare 2.0 muscle sensor, a Teensy 3.2 microcontroller, and four SG90 servos (one per finger).

## Repository structure
```
Apex-BioMechanics-/
├── README.md
└── apex_hand/
    └── apex_hand.ino   # Teensy firmware (Arduino IDE requires the sketch to sit in a folder of the same name)
```

## How it works
1. Gel electrodes on the forearm pick up muscle signals; the MyoWare 2.0 amplifies, filters, and rectifies them.
2. The Teensy samples the signal at 1 kHz and smooths it with a 100 ms moving average.
3. Calibration: the user relaxes, then fully flexes, so the signal is scaled 0–100% for that person.
4. Above 20% the hand closes; below 15% it opens (the gap prevents flickering).
5. The servos pull the finger tendons; elastic cords return the fingers when they release.

## Hardware
- Teensy 3.2
- MyoWare 2.0 Muscle Sensor + gel electrodes
- 4 SG90 micro servos
- 5–6 V power supply for the servos
- Pushbutton for recalibration (optional)

## Wiring
| From | To |
|---|---|
| MyoWare ENV | Teensy pin 14 (A0) |
| MyoWare + | Teensy 3.3V (not 5V — the Teensy ADC reads 0–3.3 V) |
| MyoWare − | Teensy GND |
| Servo 1–4 orange (signal) | Teensy pins 2, 3, 4, 5 |
| Servo red (all) | Supply + (5–6 V battery) |
| Servo brown (all) | Supply − |
| Supply − | Teensy GND (shared ground) |
| Recalibrate button (optional) | Teensy pin 12 ↔ GND |

Don't power the servos from the Teensy — four SG90s can draw more current than its regulator supplies.

## Running the code
1. Install the Arduino IDE and Teensy support (Teensyduino).
2. Open `apex_hand/apex_hand.ino`, select **Tools → Board → Teensy 3.2**, and upload.
3. Open the Serial Monitor (115200 baud) and follow the relax/squeeze calibration.
4. Flex your muscles to close the hand, relax to open.

### Calibration and status
- The on-board LED blinks during the 3-2-1 countdowns and stays lit while you squeeze.
- **5 quick flashes** = calibration done. **Fast flicker** = flex barely differed from rest; check electrode placement and it will retry.
- While running, the LED is on whenever the grip is active.

### Serial commands
| Key | Action |
|---|---|
| `c` | Recalibrate (do this at the start and if muscles fatigue) |
| `r` | Toggle raw ADC counts instead of Serial Plotter data |

Open **Tools → Serial Plotter** to see the signal, thresholds, grip state, and hand position live.

## Settings you can tune (in `apex_hand.ino`)
- `OPEN_ANGLE` / `CLOSED_ANGLE` — servo angles for open and closed, set per finger (depending on how you position the motors)
- `ON_THRESHOLD` / `OFF_THRESHOLD` — flex level that closes / reopens the hand
- `MAX_CLOSE_RATE` — how fast the hand moves
- `PROPORTIONAL_MODE` — stretch goal: grip closes in proportion to how hard you flex instead of all-or-nothing

**Safety:** while electrodes are on someone, run the laptop on battery (unplugged from the wall).
