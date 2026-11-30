// MarkerData(file): the legacy .trc / .sto marker readers (readTRCFile, readStoFile), unit
// conversion and conversion to Storage. First byte selects the extension, the rest is the file.
#include "fuzz_common.h"
#include <OpenSim/Common/MarkerData.h>
#include <OpenSim/Common/Storage.h>
#include <OpenSim/Common/Units.h>

extern "C" int LLVMFuzzerInitialize(int*, char***) { osimfuzz::quiet(); return 0; }

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
    if (size < 1) return -1;
    const char* ext = (data[0] & 1) ? ".sto" : ".trc";
    std::string path = osimfuzz::writeInput(data + 1, size - 1, ext);
    try {
        OpenSim::MarkerData md(path);
        md.convertToUnits(OpenSim::Units(OpenSim::Units::Meters));
        OpenSim::Storage s;
        md.makeRdStorage(s);
        if (md.getNumFrames() > 0) {
            md.averageFrames(0.0, md.getStartFrameTime(), md.getLastFrameTime());
        }
    } catch (const std::exception&) {
    }
    return 0;
}
