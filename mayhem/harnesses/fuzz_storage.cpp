// Storage(file): the legacy .sto/.mot reader (header + column labels + StateVector rows), with
// fallback to the FileAdapter readers. First byte selects .sto / .mot.
#include "fuzz_common.h"
#include <OpenSim/Common/Storage.h>

extern "C" int LLVMFuzzerInitialize(int*, char***) { osimfuzz::quiet(); return 0; }

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
    if (size < 1) return -1;
    const char* ext = (data[0] & 1) ? ".mot" : ".sto";
    std::string path = osimfuzz::writeInput(data + 1, size - 1, ext);
    try {
        OpenSim::Storage s(path);
        (void)s.getColumnLabels();
        if (s.getSize() > 1 && s.getSize() < 10000) {
            double t0 = s.getFirstTime(), t1 = s.getLastTime();
            if (t1 > t0 && (t1 - t0) / 0.01 < 10000) s.resampleLinear(0.01);
        }
    } catch (const std::exception&) {
    }
    return 0;
}
