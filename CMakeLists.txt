cmake_minimum_required(VERSION 3.30)
project(Tideflow VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

find_package(Qt6 6.5 REQUIRED COMPONENTS
        Core Gui Qml Quick QuickControls2 Network Bluetooth Multimedia
)

qt_standard_project_setup()
qt_policy(SET QTP0001 NEW)
add_subdirectory(utils)
add_subdirectory(launch)
add_subdirectory(highdock)
