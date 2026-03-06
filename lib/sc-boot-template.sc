(
s.options.numBuffers = 1024 * 16;
s.options.memSize    = 8192 * 16;
s.options.maxNodes   = 1024 * 4;
s.reboot;
s.waitForBoot {
    s.latency = 0.3;
    ~dirt = SuperDirt(2, s);
    @@SAMPLES_LINE@@
    ~dirt.start(57120, 0 ! 12);
    "SuperDirt: ready on port 57120".postln;
};
)
