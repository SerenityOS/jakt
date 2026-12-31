# Use the bundled AK and Debug.h without configuring the snapshot's copied CMakeLists.txt.
set(JAKT_AK_SOURCE_DIR "${JAKT_RUNTIME_DIRECTORY}/AK")
set(runtime_include_dirs "${JAKT_RUNTIME_DIRECTORY}")

include("${CMAKE_CURRENT_LIST_DIR}/../cmake/jakt-runtime.cmake")
