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
