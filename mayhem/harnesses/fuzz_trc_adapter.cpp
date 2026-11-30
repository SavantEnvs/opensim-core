// TRCFileAdapter (the newer .trc reader, separate from MarkerData's): TimeSeriesTableVec3(file).
#include "fuzz_common.h"
#include <OpenSim/Common/TimeSeriesTable.h>
#include <OpenSim/Common/TRCFileAdapter.h>

extern "C" int LLVMFuzzerInitialize(int*, char***) { osimfuzz::quiet(); return 0; }

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
    std::string path = osimfuzz::writeInput(data, size, ".trc");
    try {
        OpenSim::TimeSeriesTable_<SimTK::Vec3> t(path);
        (void)t.flatten();
    } catch (const std::exception&) {
    }
    return 0;
}
