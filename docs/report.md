# Traffic Lights in VHDL

Project report, CMP3025 Microprocessors and Embedded Systems (B), Ankara University

Tunar Mammadli, Ahmet Faik Ozsoy

26 December 2026

[Video](https://www.youtube.com/watch?v=blZQYmrpp5U) | [PDF version](report.pdf)

## 1. The problem

Two roads cross, one from north to south and one from west to east. Each road has a red, a yellow and a green lamp. The lamps have to change by themselves, and cars from the two roads must never get a green light together. The only thing we have for measuring time is a clock signal.

The last [VHDLwhiz tutorials](https://vhdlwhiz.com/basic-vhdl-tutorials/) solve this with eight states. Green takes 60 s and every other state takes 5 s, so one cycle is 150 s. We kept this cycle and these times, but we wrote the code again with our own structure and added two things:

- a button for pedestrians, who get 10 s to cross and 5 s more to finish,
- a night mode, where both roads flash yellow. The button also works at night.

## 2. Our design

The design has four files and a testbench:

| File | |
| --- | --- |
| [`traffic_pkg.vhd`](../src/traffic_pkg.vhd) | lamp values, phase times, and `ToCycles`, which changes seconds into clock cycles |
| [`input_sync.vhd`](../src/input_sync.vhd) | two flip-flops for a signal from outside |
| [`traffic_fsm.vhd`](../src/traffic_fsm.vhd) | state machine, timer, and the memory for the button |
| [`traffic_top.vhd`](../src/traffic_top.vhd) | connects two `input_sync` blocks and the state machine |
| [`traffic_tb.vhd`](../sim/traffic_tb.vhd) | testbench |

![State machine](state_machine.png)

*Figure 1: State machine. States without a time take 5 s, except Night, which lasts until the switch goes off or someone presses the button.*

Figure 1 shows all the states. The two lower rows are the cycle from the tutorial. The other three states are ours. We only leave the normal cycle from `NorthNext`, when both roads are red. Because of this the button can never cut a green light, and night mode always starts from red.

All states use one counter. The procedure below compares it with the time limit and changes the state, so most states need only one line in the `case` statement:

```vhdl
procedure ChangeStateAfter(Seconds : integer; NextState : t_State) is
begin
    if Counter = ToCycles(Seconds, ClockFrequencyHz) - 1 then
        State   <= NextState;
        Counter <= 0;
    end if;
end procedure;
```

The lamps are in a second process. It first sets both roads to red, and then each state changes only the lamp it needs. If we forget something in a state, the road stays red.

The button and the night switch are not connected to our clock, so both go through two flip-flops first (`input_sync.vhd`). A press can be very short, so the state machine remembers it in `PedWaiting` until the walk phase starts.

## 3. Simulation

We simulated the design with GHDL and looked at the waves in GTKWave. The testbench uses a 100 Hz clock, because 600 s of traffic with a fast clock would take too long. It goes through five cases.

| | What we do | What happens |
| --- | --- | --- |
| 1 | Reset, then one normal cycle | Every phase has the right length |
| 2 | Press the button 20 s into north green | Green stays 60 s, walk starts 125 s after the press |
| 3 | Turn on night mode during green | The cycle finishes, then both roads flash |
| 4 | Press the button at night | All red at once, walk after 5.04 s |
| 5 | Reset in the middle of green | All red, the saved press is deleted |

![Whole simulation](waveform.png)

*Figure 2: The whole simulation in GTKWave. The first row is the case number.*

The testbench does not only make the inputs. The procedure `Expect` checks which lamps are on and measures how long they stay on. Another process checks on every clock edge that a road never has green while the other one is open, and that no car can move while the walk lamp is on. In the final version there are no errors.

Figure 3 is the end of the first phase. The counter goes to 499 and then back to 0, which is 500 clock cycles of 10 ms, so exactly 5 s. The state and the lamps change on the same clock edge.

![First state change](waveform_zoom.png)

*Figure 3: The first state change, zoomed in.*

In case 4 (Figure 4) the wait is 5.04 s and not 5 s. The extra 0.04 s is four clock periods: two for the flip-flops, one to save the press and one to leave the `Night` state.

![Button at night](waveform_night.png)

*Figure 4: Button pressed at night. The flashing stops, people cross, and then it continues.*

We also wanted to know if the testbench can really find a mistake, so we broke the code on purpose. Without the `- 1` in `ChangeStateAfter` it reports 24 errors, and the first one is a phase of 5.01 s. When the press is not saved, it reports 4 errors. When north is green during `Walk`, it reports an error on each of the 1000 clock edges of that phase.

## 4. What we learned

The biggest difference from normal programming was signals. A signal gets its new value only when the process pauses, not on the line where we write it. This is why we can write `Counter <= Counter + 1` at the top of the process and still set it to 0 later. The last assignment wins.

Hardware cannot just wait for some seconds. `wait for` works in the testbench, but in the design we have to count clock edges. We count from 0, so 500 cycles end at 499. One missing `- 1` makes every phase 10 ms too long, and nobody would see that in a 60 s wave.

We also saw why the tutorials spend time on functions and procedures. Without `ChangeStateAfter` we would have the same `if` block in almost every state.

For Tunar the most interesting part was the button. The press is short, but the system has to remember it and wait for a safe moment, so one button needed new states and a memory. For Ahmet the hardest part was deciding which solution is the best one and which one is the simplest. He also learned that writing the design is only half of the work, because a testbench finds mistakes that we would miss by looking at the waves.

## 5. Ideas to improve

The wait for pedestrians is too long. In case 2 it was 125 s, and in the worst case it is about 155 s. If someone is waiting, the green could end earlier, for example after 20 s.

An empty road still gets 60 s of green. With a car sensor on each road, the controller could skip it or make it shorter.

The timer has a limit too. 60 s at 50 MHz is 3 000 000 000 cycles, and this does not fit in a 32-bit integer. Now the design gives an error above about 35 MHz. A one-second tick and a small counter for the seconds would solve it.

We have only simulated the design. The next step is a real FPGA board with LEDs, a button and a switch. For that, the lamp outputs should come from flip-flops, so they cannot flicker when the state changes.

## Reference

VHDLwhiz, *Basic VHDL Tutorials*, https://vhdlwhiz.com/basic-vhdl-tutorials/
