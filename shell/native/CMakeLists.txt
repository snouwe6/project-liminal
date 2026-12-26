# The few things QML can't ask for itself: sleep and lid, network, caps lock, battery,
# swipes on the touchpad, and dragging a screenshot out of the sidebar. Becomes the module Liminal.System.
cmake_minimum_required(VERSION 3.21)
project(liminal-system LANGUAGES CXX)
find_package(Qt6 6.11 REQUIRED COMPONENTS Quick DBus)
find_package(PkgConfig REQUIRED)
pkg_check_modules(input REQUIRED IMPORTED_TARGET libinput libudev)
find_package(KF6NetworkManagerQt REQUIRED)
qt_standard_project_setup(REQUIRES 6.7)
qt_add_qml_module(liminal_system
    URI Liminal.System
    VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/Liminal/System"
    SOURCES NetworkStatus.h Logind.h CapsLock.h Battery.h Fingers.h ScreenshotDrag.h
)
target_include_directories(liminal_system PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(liminal_system PRIVATE KF6::NetworkManagerQt Qt6::DBus Qt6::Quick wayland-client PkgConfig::input)
# The module has two halves, the plugin and the library it loads. Both are installed side by side.
set_target_properties(liminal_system PROPERTIES LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/Liminal/System")
set_target_properties(liminal_system liminal_systemplugin PROPERTIES INSTALL_RPATH "$ORIGIN" INSTALL_RPATH_USE_LINK_PATH ON)
install(TARGETS liminal_system liminal_systemplugin LIBRARY DESTINATION lib/qt6/qml/Liminal/System)
install(DIRECTORY "${CMAKE_BINARY_DIR}/Liminal/System" DESTINATION lib/qt6/qml/Liminal
    FILES_MATCHING PATTERN "qmldir" PATTERN "*.qmltypes")
