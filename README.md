# Traffic lights in VHDL

Project for CMP3025 Microprocessors and Embedded Systems, Ankara University.

Tunar Mammadli, Ahmet Faik Ozsoy

A traffic light controller for two crossing roads. We started from the last
project of the [VHDLwhiz basic tutorials](https://vhdlwhiz.com/basic-vhdl-tutorials/)
and added a pedestrian button and a night mode.

Video: https://www.youtube.com/watch?v=blZQYmrpp5U

Report: [read it here](docs/report.md) or [download the PDF](docs/report.pdf)

## How it works

Green is 60 s and every other step is 5 s, so one cycle is 150 s.

- If someone presses the button, the press is saved. The next time both roads
  are red before the north green, pedestrians get 10 s to cross, plus 5 s to
  finish.
- At night both roads flash yellow. The button still works.

A green light is never cut short, except by reset.

![States](docs/state_machine.png)

## Files

| File | |
| --- | --- |
| `src/traffic_pkg.vhd` | lamp values and phase times |
| `src/input_sync.vhd` | two flip-flops for the button and the night switch |
| `src/traffic_fsm.vhd` | state machine and timer |
| `src/traffic_top.vhd` | connects everything |
| `sim/traffic_tb.vhd` | testbench |

## Running it

You need [GHDL](https://github.com/ghdl/ghdl), and GTKWave to see the waves.

    sh run_ghdl.sh
    gtkwave build/wave.ghw wave.gtkw

The last line should be `ALL CASES FINISHED at 600 s`, with no errors before it.

`run.do` is for ModelSim, but we have only used GHDL so far.

## Test cases

1. Reset and one normal cycle
2. Button pressed while north is green
3. Night mode
4. Button pressed at night
5. Reset in the middle of green

The testbench measures how long every phase takes and gives an error if it is
wrong. It also checks that the two roads are never open together.

![Waveform of all five cases](docs/waveform.png)

## Known limits

- In the worst case a pedestrian waits about 155 s.
- The timer is a 32-bit integer, so the clock can be about 35 MHz at most.
- We have not tried it on a real board.
