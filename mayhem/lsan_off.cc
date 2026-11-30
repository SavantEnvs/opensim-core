// Leaks are not the bug class fuzzed here; keep ASan/UBSan, turn LeakSanitizer off at build time.
extern "C" int __lsan_is_turned_off() { return 1; }
