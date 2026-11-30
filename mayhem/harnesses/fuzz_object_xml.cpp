// Generic OpenSim XML object loader: Object::makeObjectFromFile picks the type from the root
// element (tool setups, FunctionSet, ControlSet, MarkerSet, ScaleSet, IK task sets, models...).
#include "fuzz_common.h"
#include <memory>
#include <OpenSim/Common/Object.h>
#include <OpenSim/Common/RegisterTypes_osimCommon.h>
#include <OpenSim/Simulation/RegisterTypes_osimSimulation.h>
#include <OpenSim/Actuators/RegisterTypes_osimActuators.h>
#include <OpenSim/Analyses/RegisterTypes_osimAnalyses.h>
#include <OpenSim/Tools/RegisterTypes_osimTools.h>

extern "C" int LLVMFuzzerInitialize(int*, char***) {
    osimfuzz::quiet();
    RegisterTypes_osimCommon();
    RegisterTypes_osimSimulation();
    RegisterTypes_osimActuators();
    RegisterTypes_osimAnalyses();
    RegisterTypes_osimTools();
    return 0;
}

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
    std::string path = osimfuzz::writeInput(data, size, ".xml");
    try {
        std::unique_ptr<OpenSim::Object> obj(OpenSim::Object::makeObjectFromFile(path));
        if (obj) {
            std::unique_ptr<OpenSim::Object> copy(obj->clone());
            (void)copy->dump();
        }
    } catch (const std::exception&) {
    }
    return 0;
}
