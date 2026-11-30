#!/usr/bin/env bash
# mayhem/build.sh — build opensim-core's osimCommon (sanitized) + the fuzz harnesses, and a separate
# normal-flags osimCommon + known-answer test program for mayhem/test.sh.
set -euo pipefail
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH
: "${SANITIZER_FLAGS=-fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer}"
: "${DEBUG_FLAGS:=-g -gdwarf-3}"
: "${CC:=clang}" ; : "${CXX:=clang++}" ; : "${LIB_FUZZING_ENGINE:=-fsanitize=fuzzer}"
: "${MAYHEM_JOBS:=$(nproc)}"
: "${COVERAGE_FLAGS=}"
export SANITIZER_FLAGS DEBUG_FLAGS CC CXX LIB_FUZZING_ENGINE MAYHEM_JOBS COVERAGE_FLAGS
cd "$SRC"

# Simbody, pinned and prebuilt static by mayhem/Dockerfile (upstream's superbuild would fetch it).
SIMBODY_HOME=/opt/toolchains/deps/simbody

# Common OpenSim configure options: static libs, API only, no wrappers/tests/Moco, no log file.
# Only the libraries the harnesses link are built (osimCommon .. osimTools, and vendored Lepton).
OSIM_OPTS=(
  -DSIMBODY_HOME="$SIMBODY_HOME"
  -DBUILD_SHARED_LIBS=OFF -DBUILD_API_ONLY=ON -DBUILD_TESTING=OFF -DBUILD_API_EXAMPLES=OFF
  -DBUILD_JAVA_WRAPPING=OFF -DBUILD_PYTHON_WRAPPING=OFF -DOPENSIM_WITH_CASADI=OFF
  -DOPENSIM_WITH_TROPTER=OFF -DOPENSIM_DISABLE_LOG_FILE=ON -DOPENSIM_C3D_PARSER=None
  -DOPENSIM_ENABLE_WARNINGS=OFF -DOPENSIM_BUILD_INDIVIDUAL_APPS=OFF
)

# SanCov on the library AND the harness TUs: $LIB_FUZZING_ENGINE only instruments what it links, so
# without -fsanitize=fuzzer-no-link Mayhem records 0 edges. Unconditional (also when SANITIZER_FLAGS="").
FUZZ_CFLAGS="-fsanitize=fuzzer-no-link"

# 1) Sanitized + coverage-instrumented OpenSim libraries (build dir is gitignored by upstream's `/build*`).
cmake -S . -B build-fuzz "${OSIM_OPTS[@]}" -DCMAKE_BUILD_TYPE= \
  -DCMAKE_C_FLAGS="-O1 $FUZZ_CFLAGS $SANITIZER_FLAGS $DEBUG_FLAGS" \
  -DCMAKE_CXX_FLAGS="-O1 $FUZZ_CFLAGS $SANITIZER_FLAGS $DEBUG_FLAGS"
cmake --build build-fuzz -j"$MAYHEM_JOBS" --target osimTools

INC=(-I"$SRC" -I"$SRC/OpenSim" -I"$SRC/Vendors/lepton/include" -I"$SIMBODY_HOME/include/simbody")
SIMBODY_LIBS="$SIMBODY_HOME/lib/libSimTKsimbody.a $SIMBODY_HOME/lib/libSimTKmath.a $SIMBODY_HOME/lib/libSimTKcommon.a -llapack -lblas -lpthread -ldl -lm"
LIBS_FUZZ=""
for l in osimTools osimAnalyses osimActuators osimSimulation osimCommon osimLepton; do
  LIBS_FUZZ+=" build-fuzz/lib$l.a"
done
LIBS_FUZZ+=" $SIMBODY_LIBS"

# 2) Harnesses: libFuzzer binary + standalone reproducer each, LSan off.
$CXX $SANITIZER_FLAGS $DEBUG_FLAGS -c mayhem/lsan_off.cc -o build-fuzz/lsan_off.o
$CC $SANITIZER_FLAGS $DEBUG_FLAGS -c "$STANDALONE_FUZZ_MAIN" -o build-fuzz/standalone_main.o
for h in mayhem/harnesses/fuzz_*.cpp; do
  n=$(basename "$h" .cpp)
  $CXX -std=c++20 -O1 $FUZZ_CFLAGS $SANITIZER_FLAGS $DEBUG_FLAGS "${INC[@]}" -c "$h" -o "build-fuzz/$n.o"
  $CXX $SANITIZER_FLAGS $DEBUG_FLAGS $LIB_FUZZING_ENGINE "build-fuzz/$n.o" build-fuzz/lsan_off.o \
    $LIBS_FUZZ -o "/mayhem/$n"
  $CXX $SANITIZER_FLAGS $DEBUG_FLAGS "build-fuzz/$n.o" build-fuzz/standalone_main.o build-fuzz/lsan_off.o \
    $LIBS_FUZZ -o "/mayhem/$n-standalone"
done

# 3) Test oracle: upstream's own Catch2 unit tests for the fuzzed readers (osimCommon), built with
#    normal flags in a separate tree; mayhem/test.sh runs them through ctest.
#    With static Simbody, upstream's test link lines lack the SimTK libs (they use the shared-only
#    Simbody_LIBRARIES); CMAKE_CXX_STANDARD_LIBRARIES appends them at the end of every link line.
cmake -S . -B build-tests "${OSIM_OPTS[@]}" -DBUILD_TESTING=ON -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_CXX_STANDARD_LIBRARIES="$SIMBODY_LIBS" \
  -DCMAKE_C_FLAGS="$COVERAGE_FLAGS" -DCMAKE_CXX_FLAGS="$COVERAGE_FLAGS"
cmake --build build-tests -j"$MAYHEM_JOBS" --target \
  testStorage testSTOFileAdapter testTRCFileAdapter testMarkerData testDataTable testFunctions testSerialization
