// Shared helpers for the opensim-core harnesses: every public loader takes a FILE PATH and
// dispatches on the extension, so each input is written to a scratch file with the right suffix.
#pragma once
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <string>
#include <unistd.h>
#include <sys/stat.h>
#include <OpenSim/Common/Logger.h>

namespace osimfuzz {
// Per-process scratch dir under $TMPDIR (default /tmp): never the read-only image dir.
inline const std::string& scratchDir() {
    static const std::string dir = [] {
        const char* t = getenv("TMPDIR");
        std::string d = std::string(t && *t ? t : "/tmp") + "/osimfuzz-" + std::to_string(getpid());
        mkdir(d.c_str(), 0700);
        return d;
    }();
    return dir;
}
// Writes the input to <scratch>/input<ext>; the file is overwritten for every input.
inline std::string writeInput(const uint8_t* data, size_t size, const std::string& ext) {
    std::string path = scratchDir() + "/input" + ext;
    FILE* f = fopen(path.c_str(), "wb");
    if (!f) abort();
    if (size) fwrite(data, 1, size, f);
    fclose(f);
    return path;
}
// Logging off once, at init: no input can change the log level (process-global state).
inline void quiet() { OpenSim::Logger::setLevel(OpenSim::Logger::Level::Off); }
}  // namespace osimfuzz
