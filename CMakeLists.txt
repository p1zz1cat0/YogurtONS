cmake_minimum_required(VERSION 3.16.3)
project(onsyuri)

set(CMAKE_CXX_STANDARD 23)
set(ONSYURI_CODE
    src/onsyuri/graphics/AnimationInfo.cpp
    src/onsyuri/text/coding2utf16.cpp
    src/onsyuri/archive/DirectReader.cpp
    src/onsyuri/graphics/DirtyRect.cpp
    src/onsyuri/text/FontInfo.cpp
    src/onsyuri/text/gbk2utf16.cpp
    src/onsyuri/script/EncodingProbe.cpp
    src/onsyuri/script/LUAHandler.cpp
    src/onsyuri/archive/NsaReader.cpp
    src/onsyuri/engine/ONScripter.cpp
    src/onsyuri/engine/ONScripter_animation.cpp
    src/onsyuri/engine/ONScripter_command.cpp
    src/onsyuri/engine/ONScripter_effect.cpp
    src/onsyuri/engine/ONScripter_effect_breakup.cpp
    src/onsyuri/engine/ONScripter_event.cpp
    src/onsyuri/engine/ONScripter_file.cpp
    src/onsyuri/engine/ONScripter_file2.cpp
    src/onsyuri/engine/ONScripter_image.cpp
    src/onsyuri/engine/ONScripter_lut.cpp
    src/onsyuri/onscripter_main.cpp
    src/onsyuri/engine/ONScripter_rmenu.cpp
    src/onsyuri/engine/ONScripter_sound.cpp
    src/onsyuri/engine/ONScripter_text.cpp
    src/onsyuri/Parallel.cpp
    src/onsyuri/graphics/resize_image.cpp
    src/onsyuri/archive/SarReader.cpp
    src/onsyuri/script/ScriptHandler.cpp
    src/onsyuri/script/ScriptParser.cpp
    src/onsyuri/script/ScriptParser_command.cpp
    src/onsyuri/text/sjis2utf16.cpp
    src/onsyuri/renderer/gles_renderer.cpp
    src/onsyuri/engine/builtin_dll/layer_oldmovie.cpp
    src/onsyuri/engine/builtin_dll/layer_snow.cpp
    src/onsyuri/engine/builtin_dll/ONScripter_effect_cascade.cpp
    src/onsyuri/engine/builtin_dll/ONScripter_effect_trig.cpp
)
set(ONSYURI_DEFINES
    USE_LUA
    USE_BUILTIN_LAYER_EFFECTS
    ENABLE_1BYTE_CHAR
)

set(YOGHOURT_SPATIAL_PRESENTER_DIR "" CACHE PATH
    "Path to Yoghourt's shared SpatialPresenter sources")
if(NOT YOGHOURT_SPATIAL_PRESENTER_DIR OR
   NOT EXISTS "${YOGHOURT_SPATIAL_PRESENTER_DIR}/YoghourtSpatialPresenter.mm")
    message(FATAL_ERROR
        "Set YOGHOURT_SPATIAL_PRESENTER_DIR to RuntimeSupport/SpatialPresenter")
endif()
include("${YOGHOURT_SPATIAL_PRESENTER_DIR}/Sources.cmake")
set(ONSYURI_MACOS_CODE
    src/onsyuri/macos/VideoPlayerMac.mm
    src/onsyuri/macos/YoghourtPresentation.mm
    src/onsyuri/macos/metalfx/MetalFXPresenter.mm
    "${YOGHOURT_SPATIAL_PRESENTER_DIR}/YoghourtDockIcon.mm"
    "${YOGHOURT_SPATIAL_PRESENTER_DIR}/YoghourtWindowPresentation.mm"
    ${YOGHOURT_SPATIAL_PRESENTER_SOURCES})
set_source_files_properties(${ONSYURI_MACOS_CODE} PROPERTIES COMPILE_FLAGS "-fobjc-arc")
add_executable(${PROJECT_NAME} ${ONSYURI_CODE} ${ONSYURI_MACOS_CODE})
target_compile_definitions(${PROJECT_NAME} PRIVATE
    ${ONSYURI_DEFINES}
    MACOSX
    USE_PARALLEL
    USE_GLES
    USE_FILELOG
)
target_compile_options(${PROJECT_NAME} PRIVATE
    -Wno-deprecated-declarations
    -Wno-invalid-source-encoding
)

if(CMAKE_BUILD_TYPE MATCHES "MinSizeRel")
    target_compile_options(${PROJECT_NAME} PRIVATE "-flto")
    target_link_options(${PROJECT_NAME} PRIVATE "-flto")
endif()

find_package(SDL2 CONFIG REQUIRED)
find_package(SDL2_ttf CONFIG REQUIRED)
find_package(SDL2_image CONFIG REQUIRED)
find_package(SDL2_mixer CONFIG REQUIRED)
find_package(Lua REQUIRED)
find_package(BZip2 REQUIRED)

# Use -iquote, not -I. With -I, src/onsyuri/simd/simd.h hides the system <simd/simd.h>.
foreach(DIR . archive engine graphics macos script text)
    target_compile_options(${PROJECT_NAME} PRIVATE
        "-iquote${PROJECT_SOURCE_DIR}/src/onsyuri/${DIR}")
endforeach()

target_include_directories(${PROJECT_NAME} PRIVATE
    ${LUA_INCLUDE_DIR}
    "${YOGHOURT_SPATIAL_PRESENTER_DIR}"
)
target_link_libraries(${PROJECT_NAME} PRIVATE
    BZip2::BZip2
    ${LUA_LIBRARIES}
    $<TARGET_NAME_IF_EXISTS:SDL2::SDL2main>
    $<IF:$<TARGET_EXISTS:SDL2::SDL2>,SDL2::SDL2,SDL2::SDL2-static>
    $<IF:$<TARGET_EXISTS:SDL2_ttf::SDL2_ttf>,SDL2_ttf::SDL2_ttf,SDL2_ttf::SDL2_ttf-static>
    $<IF:$<TARGET_EXISTS:SDL2_image::SDL2_image>,SDL2_image::SDL2_image,SDL2_image::SDL2_image-static>
    $<IF:$<TARGET_EXISTS:SDL2_mixer::SDL2_mixer>,SDL2_mixer::SDL2_mixer,SDL2_mixer::SDL2_mixer-static>
)
# MetalFX Spatial presenter
target_link_libraries(${PROJECT_NAME} PRIVATE
    "-framework Metal"
    "-framework MetalFX"
    "-framework QuartzCore"
    "-framework ImageIO"
    "-framework AVFoundation"
    "-framework CoreMedia"
    "-framework AppKit"
)
