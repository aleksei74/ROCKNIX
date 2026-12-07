# SM6115 Linux NCE experiment
Use Nintendo 3DS > game-specific advanced options > Azahar RF > Linux NCE.
Off (JIT) is the default; On requests NCE for that launch only. Other devices
do not build or install the helper. If execution or sandbox initialization
fails, the existing RF session falls back to JIT.
The helper is built from the pinned Azahar RF source with the hardened runner
and its self-tests backported from upstream 9399f2793. No BananaOS or Android
runtime is required or included. Docker provides the freestanding ARM GNU
compiler. For manual builds use gcc-arm-linux-gnueabi (or RF_NCE_ARM_CC).
Use trusted game dumps on this experimental branch. Verify the NCE startup
and fallback messages, lower touch, upper orientation and clean ES return
before comparing warm JIT/NCE race clocks, frame times and audio. Do not
infer successful native execution from a successful game launch.
