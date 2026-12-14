# SM6115 Linux NCE experiment

Under Nintendo 3DS > game-specific advanced options > Azahar RF > CPU Backend,
NCE is the default on SM6115 when the installed runner is available. Use JIT
for a game that fails to start or hangs. Other ROCKNIX devices stay on JIT.
If NCE initialization fails, the emulator falls back to JIT; this does not
automatically recover an in-game hang after NCE started.

The helper is built from the pinned Azahar RF source with the hardened runner
and self-tests backported from upstream 9399f2793. No BananaOS or Android
runtime is required or included. Docker provides the freestanding ARM GNU
compiler. For manual builds use gcc-arm-linux-gnueabi (or RF_NCE_ARM_CC).

Use trusted dumps for this experiment. Verify the actual backend in the log,
check both screens and clean ES return, and compare the same warm race segment.
The three experimental Vulkan shortcuts are separate and default to Off.

## Source update and MK7 Vulkan copy

RF is pinned to 9399f2793. The existing ROCKNIX display, profile, Vulkan
and Linux NCE changes are rebased in 0001; upstream runner and runner self-test
sources are kept as shipped by RF. The installed runner path is unchanged.

Duo Lite's Vulkan launcher enables the native tile-copy candidate. The
emulator additionally requires MK7 title ID 0004000000030A00 and validates the
copy geometry, format and surface ownership before use. It retains the normal
copy fallback and does not turn on any of the three skip options. The GPU-copy
patch does not include the Ports output-size experiments or profiling counters.
