// Lepton math expressions as embedded in OpenSim XML (ExpressionBasedFunction, ExpressionBased*
// forces): parse, optimize, differentiate and evaluate through the public Function API.
#include "fuzz_common.h"
#include <OpenSim/Common/ExpressionBasedFunction.h>

extern "C" int LLVMFuzzerInitialize(int*, char***) { osimfuzz::quiet(); return 0; }

extern "C" int LLVMFuzzerTestOneInput(const uint8_t* data, size_t size) {
    std::string expr(reinterpret_cast<const char*>(data), size);
    try {
        OpenSim::ExpressionBasedFunction f(expr, {"x", "y"});
        SimTK::Vector v(2);
        v[0] = 0.5; v[1] = -1.25;
        (void)f.calcValue(v);
        (void)f.calcDerivative({0}, v);
        (void)f.calcDerivative({1, 0}, v);
    } catch (const std::exception&) {
    }
    return 0;
}
