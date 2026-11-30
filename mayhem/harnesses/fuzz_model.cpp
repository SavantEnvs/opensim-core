// OpenSim .osim model loader: Model(file) -> XML deserialization of every registered component
// (Object::updateFromXMLNode, Property parsing, sockets) -> finalizeFromProperties -> initSystem.
#include "fuzz_common.h"
#include <OpenSim/Simulation/Model/Model.h>
#include <OpenSim/Simulation/RegisterTypes_osimSimulation.h>
#include <OpenSim/Actuators/RegisterTypes_osimActuators.h>
#include <OpenSim/Common/RegisterTypes_osimCommon.h>

extern "C" int LLVMFuzzerInitialize(int*, char***) {
    osimfuzz::quiet();
    // Static libraries drop the self-registering objects; register the types explicitly.
    RegisterTypes_osimCommon();
    RegisterTypes_osimSimulation();
    RegisterTypes_osimActuators();
    return 0;
}

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
    std::string path = osimfuzz::writeInput(data, size, ".osim");
    try {
        OpenSim::Model model(path);
        model.finalizeFromProperties();
        model.initSystem();
    } catch (const std::exception&) {
    }
    return 0;
}
